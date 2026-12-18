import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/database_migrations.dart';
import 'package:dnd/classes/profile_manager.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('migrates legacy info.notes once per character and keeps all data', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_migration_test');
    final dbPath = p.join(dir.path, 'characters.db');
    final db = await openDatabase(dbPath, version: 1);

    await db.execute('''
      CREATE TABLE version (
        ID INTEGER PRIMARY KEY AUTOINCREMENT,
        versionNumber TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE info (
        charId INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        race TEXT,
        class TEXT,
        origin TEXT,
        background TEXT,
        personality_traits TEXT,
        ideals TEXT,
        bonds TEXT,
        flaws TEXT,
        age TEXT,
        god TEXT,
        size TEXT,
        height TEXT,
        weight TEXT,
        sex TEXT,
        alignment TEXT,
        eye_colour TEXT,
        hair_colour TEXT,
        skin_colour TEXT,
        appearance TEXT,
        backstory TEXT,
        notes TEXT,
        spellcasting_class TEXT,
        spellcasting_ability TEXT
      )
    ''');
    await db.insert('version', {'versionNumber': '3.0.3'});

    const legacyNotes = 'Line one\nLine two\n\n  indented line\n';
    await db.insert('info', {
      'name': 'Midar',
      'race': 'Elf',
      'class': 'Wizard',
      'origin': 'Forest',
      'background': 'Sage',
      'personality_traits': 'Curious',
      'ideals': 'Knowledge',
      'bonds': 'Library',
      'flaws': 'Arrogant',
      'age': '120',
      'god': 'Ioun',
      'size': 'Medium',
      'height': '5 ft',
      'weight': '110 lb',
      'sex': 'Male',
      'alignment': 'Neutral Good',
      'eye_colour': 'Blue',
      'hair_colour': 'White',
      'skin_colour': 'Fair',
      'appearance': 'Tall and thin',
      'backstory': 'A long history',
      'notes': legacyNotes,
      'spellcasting_class': 'Wizard',
      'spellcasting_ability': 'INT',
    });
    await db.insert('info', {'name': 'Yeth', 'notes': null});
    await db.insert('info', {'name': 'Empty', 'notes': ''});

    final beforeInfo = await db.query('info', orderBy: 'charId ASC');

    await DatabaseMigrations.run(db, dbPath: dbPath);

    final afterInfo = await db.query('info', orderBy: 'charId ASC');
    expect(afterInfo, equals(beforeInfo));
    expect(afterInfo.length, 3);

    final notes = await db.query('notes');
    expect(notes.length, 1);
    final note = CharacterNote.fromMap(notes.first);
    expect(note.charId, 1);
    expect(note.title, 'Previous Notes');
    expect(note.content, legacyNotes);
    expect(note.category, NoteCategories.general);
    expect(note.pinned, isFalse);
    expect(note.createdAt.isUtc, isTrue);
    expect(note.updatedAt.isUtc, isTrue);

    final markers = await db.query('migrations');
    expect(markers.length, 1);
    expect(markers.first['name'], DatabaseMigrations.legacyInfoNotesMigration);

    final backupFiles = dir
        .listSync()
        .whereType<File>()
        .where((f) => p.basename(f.path).startsWith('characters.db.pre_notes_migration_'))
        .toList();
    expect(backupFiles, isNotEmpty);
    expect(backupFiles.first.lengthSync(), greaterThan(0));

    // Running again must be idempotent and not duplicate the migrated note.
    await DatabaseMigrations.run(db, dbPath: dbPath);
    final notesAgain = await db.query('notes');
    expect(notesAgain.length, 1);
    final markersAgain = await db.query('migrations');
    expect(markersAgain.length, 1);

    await db.close();
    await dir.delete(recursive: true);
  });

  test('creates schema and migration marker even with no legacy notes', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_migration_empty');
    final dbPath = p.join(dir.path, 'characters.db');
    final db = await openDatabase(dbPath, version: 1);
    await db.execute(
      'CREATE TABLE version (ID INTEGER PRIMARY KEY AUTOINCREMENT, versionNumber TEXT)',
    );
    await db.insert('version', {'versionNumber': '3.0.3'});
    await db.execute(
      'CREATE TABLE info (charId INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, notes TEXT)',
    );
    await db.insert('info', {'name': 'NoNotes', 'notes': null});

    await DatabaseMigrations.run(db, dbPath: dbPath);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    );
    final tableNames = tables.map((e) => e['name']).toSet();
    expect(tableNames, contains('notes'));
    expect(tableNames, contains('migrations'));
    expect(await db.query('notes'), isEmpty);
    expect(await db.query('migrations'), hasLength(1));

    await db.close();
    await dir.delete(recursive: true);
  });

  test(
    'adds weapon and item detail columns to legacy databases without backfill',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'dnd_collection_migration',
      );
      final dbPath = p.join(dir.path, 'characters.db');
      final db = await openDatabase(dbPath, version: 1);
      await db.execute(
        'CREATE TABLE version (ID INTEGER PRIMARY KEY AUTOINCREMENT, versionNumber TEXT)',
      );
      await db.insert('version', {'versionNumber': '4.10.0'});
      await db.execute('''
      CREATE TABLE weapons (
        ID INTEGER PRIMARY KEY AUTOINCREMENT,
        weapon TEXT,
        charId INTEGER,
        attribute TEXT,
        reach TEXT,
        bonus TEXT,
        damage TEXT,
        damagetype TEXT,
        description TEXT,
        attunement INTEGER
      )
    ''');
      await db.insert('weapons', {
        'weapon': 'Old Sword',
        'charId': 1,
        'description': 'Weight: 3 lb · Value: 15 gp',
        'attunement': 0,
      });
      await db.execute('''
      CREATE TABLE items (
        ID INTEGER PRIMARY KEY AUTOINCREMENT,
        itemname TEXT,
        charId INTEGER,
        description TEXT,
        type TEXT,
        amount INTEGER,
        attunement INTEGER
      )
    ''');
      await db.insert('items', {
        'itemname': 'Old Rope',
        'charId': 1,
        'description': 'A coil of rope.',
        'type': 'Sonstige',
        'amount': 1,
        'attunement': 0,
      });

      await DatabaseMigrations.run(db, dbPath: dbPath);

      final weaponColumns = await db.rawQuery('PRAGMA table_info(weapons)');
      final weaponNames = weaponColumns.map((col) => col['name']).toSet();
      expect(weaponNames, containsAll(['weight', 'value', 'properties']));
      final itemColumns = await db.rawQuery('PRAGMA table_info(items)');
      final itemNames = itemColumns.map((col) => col['name']).toSet();
      expect(itemNames, containsAll(['weight', 'value']));

      final weapons = await db.query('weapons');
      expect(weapons, hasLength(1));
      expect(weapons.first['weapon'], 'Old Sword');
      expect(weapons.first['description'], 'Weight: 3 lb · Value: 15 gp');
      expect(weapons.first['weight'], isNull);
      expect(weapons.first['value'], isNull);
      expect(weapons.first['properties'], isNull);

      final items = await db.query('items');
      expect(items, hasLength(1));
      expect(items.first['itemname'], 'Old Rope');
      expect(items.first['weight'], isNull);
      expect(items.first['value'], isNull);

      await db.close();
      await dir.delete(recursive: true);
    },
  );

  test('ProfileManager scopes note CRUD to the selected character', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_notes_crud');
    final dbPath = p.join(dir.path, 'characters.db');
    final db = await openDatabase(dbPath, version: 1);
    await db.execute(
      'CREATE TABLE version (ID INTEGER PRIMARY KEY AUTOINCREMENT, versionNumber TEXT)',
    );
    await db.insert('version', {'versionNumber': '3.0.3'});
    await DatabaseMigrations.run(db, dbPath: dbPath);

    final char1 = await db.insert('info', {'name': 'Aragorn'});
    final char2 = await db.insert('info', {'name': 'Boromir'});

    final manager = ProfileManager();
    manager.currentDb = db;
    manager.selectedID = char1;

    final id = await manager.addNote(
      title: 'Quest log',
      content: 'Find the ring',
      category: NoteCategories.quest,
    );
    expect(id, greaterThan(0));
    var notes = await manager.getNotes();
    expect(notes, hasLength(1));
    expect(notes.first.title, 'Quest log');

    await manager.updateNote(
      id: id,
      title: 'Quest log updated',
      content: 'Find the ring\nTalk to Elrond',
      category: NoteCategories.lore,
    );
    await manager.setNotePinned(id: id, pinned: true);
    notes = await manager.getNotes();
    expect(notes.first.title, 'Quest log updated');
    expect(notes.first.content, 'Find the ring\nTalk to Elrond');
    expect(notes.first.category, NoteCategories.lore);
    expect(notes.first.pinned, isTrue);

    // Notes are not visible or mutable from another character context.
    manager.selectedID = char2;
    expect(await manager.getNotes(), isEmpty);
    expect(await manager.getNote(id), isNull);
    await manager.deleteNote(id);
    expect(await manager.getNote(id), isNull);

    manager.selectedID = char1;
    expect(await manager.getNotes(), hasLength(1));
    await manager.deleteNote(id);
    expect(await manager.getNotes(), isEmpty);

    await db.close();
    await dir.delete(recursive: true);
  });

  test('parseNotes reads exported notes with formatting and metadata', () {
    final manager = ProfileManager();
    const xml = '''
<character>
  <characterNotes>
    <note>
      <title>Session 1</title>
      <content>Line one
Line two</content>
      <category>session</category>
      <pinned>1</pinned>
      <createdAt>2026-01-02T03:04:05.000Z</createdAt>
      <updatedAt>2026-01-02T04:05:06.000Z</updatedAt>
    </note>
  </characterNotes>
</character>
''';
    final notes = manager.parseNotes(xml);
    expect(notes, hasLength(1));
    expect(notes.first.title, 'Session 1');
    expect(notes.first.content, 'Line one\nLine two');
    expect(notes.first.category, NoteCategories.session);
    expect(notes.first.pinned, isTrue);
    expect(notes.first.createdAt.toIso8601String(),
        '2026-01-02T03:04:05.000Z');
    expect(notes.first.updatedAt.toIso8601String(),
        '2026-01-02T04:05:06.000Z');
  });
}
