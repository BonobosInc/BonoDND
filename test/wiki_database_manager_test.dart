import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_database_manager.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_xml_codec.dart';

String _spellXml(
  String name, {
  required String source,
  required String sourceName,
  required String edition,
  String text = 'Text',
}) {
  return '''
<spell source="$source" sourceName="$sourceName" edition="$edition" page="1">
  <name>$name</name>
  <level>3</level>
  <school>V</school>
  <ritual>NO</ritual>
  <time>1 action</time>
  <range>150 feet</range>
  <components>V, S</components>
  <duration>Instantaneous</duration>
  <classes>Wizard</classes>
  <text>$text</text>
</spell>''';
}

String _document(String body) =>
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<compendium version="5" auto_indent="NO">\n$body\n</compendium>';

Future<WikiImportResult> _import(
  WikiDatabaseManager manager,
  String xml, {
  required bool replaceAll,
}) async {
  final parsed = parseCompendiumXml(xml);
  final existing = await manager.loadAllEntryMap();
  final plan = buildWikiImportPlan(
    incoming: parsed.entries,
    existing: existing,
    parseWarnings: parsed.warnings,
  );
  return manager.applyImportPlan(
    plan,
    replaceAll: replaceAll,
    fileName: 'test.xml',
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;
  late String dbPath;
  late WikiDatabaseManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('dnd_wiki_manager_test');
    dbPath = p.join(tempDir.path, 'wiki.db');
    manager = WikiDatabaseManager(
      databasePath: dbPath,
      backupDir: tempDir.path,
    );
  });

  tearDown(() async {
    await manager.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('same name from two sources coexist with distinct ids and provenance',
      () async {
    final xml = _document(
      '${_spellXml("Fireball", source: "PHB", sourceName: "Player's Handbook (2014)", edition: "2014", text: "old fireball")}'
      '${_spellXml("Fireball", source: "XPHB", sourceName: "Player's Handbook (2024)", edition: "2024", text: "new fireball")}',
    );
    final result = await _import(manager, xml, replaceAll: true);
    expect(result.counts.added, 2);
    expect(result.importId, isNotNull);

    final spells = await manager.getAllSpells();
    expect(spells, hasLength(2));
    expect(spells.map((s) => s.id).toSet(), hasLength(2));
    expect(spells.map((s) => s.meta?.source).toSet(), {'PHB', 'XPHB'});
    final phb = spells.firstWhere((s) => s.meta?.source == 'PHB');
    final xphb = spells.firstWhere((s) => s.meta?.source == 'XPHB');
    expect(phb.text, 'old fireball');
    expect(xphb.text, 'new fireball');
    expect(phb.meta?.origin, 'imported');
    expect(phb.meta?.modified, isFalse);
    expect(phb.meta?.identityKey, "spells|fireball|phb");
    expect(xphb.meta?.edition, '2024');
  });

  test('merge updates unmodified imported entries, skips unchanged and protects edits',
      () async {
    final base = _document(
      _spellXml(
        'Fireball',
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        text: 'v1',
      ),
    );
    await _import(manager, base, replaceAll: true);
    final initial = (await manager.getAllSpells()).single;

    final updated = _document(
      _spellXml(
        'Fireball',
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        text: 'v2',
      ),
    );
    final updateResult = await _import(manager, updated, replaceAll: false);
    expect(updateResult.counts.updated, 1);
    expect(updateResult.counts.added, 0);
    expect(updateResult.counts.unchanged, 0);
    expect(updateResult.backupPath, isNull);
    final afterUpdate = (await manager.getAllSpells()).single;
    expect(afterUpdate.text, 'v2');
    expect(afterUpdate.id, isNot(initial.id));
    expect(afterUpdate.meta?.modified, isFalse);

    final unchangedResult = await _import(manager, updated, replaceAll: false);
    expect(unchangedResult.counts.unchanged, 1);
    expect(unchangedResult.counts.updated, 0);

    final edited = await manager.updateEntryById(
      'spells',
      afterUpdate.id!,
      SpellData(
        name: afterUpdate.name,
        classes: afterUpdate.classes,
        level: afterUpdate.level,
        school: afterUpdate.school,
        ritual: afterUpdate.ritual,
        time: afterUpdate.time,
        range: afterUpdate.range,
        components: afterUpdate.components,
        duration: afterUpdate.duration,
        text: 'user edit',
      ),
    );
    expect(edited, isNot(afterUpdate.id));
    final editedEntry = (await manager.getAllSpells()).single;
    expect(editedEntry.text, 'user edit');
    expect(editedEntry.meta?.modified, isTrue);
    expect(editedEntry.meta?.origin, 'imported');
    expect(editedEntry.meta?.source, 'PHB');

    final v3 = _document(
      _spellXml(
        'Fireball',
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        text: 'v3',
      ),
    );
    final protectedResult = await _import(manager, v3, replaceAll: false);
    expect(protectedResult.counts.conflicts, 1);
    expect(protectedResult.counts.updated, 0);
    final stillEdited = (await manager.getAllSpells()).single;
    expect(stillEdited.text, 'user edit');

    final userId = await manager.insertSpell(
      SpellData(
        name: 'Custom Spell',
        classes: const ['Wizard'],
        level: '1',
        school: 'A',
        ritual: 'NO',
        time: '1 action',
        range: 'Self',
        components: 'V',
        duration: '1 minute',
        text: 'custom',
      ),
    );
    final userSpell = (await manager.getAllSpells())
        .firstWhere((spell) => spell.id == userId);
    expect(userSpell.meta?.origin, 'user');
    final customConflict = await _import(
      manager,
      _document(
        _spellXml(
          'Custom Spell',
          source: 'PHB',
          sourceName: "Player's Handbook (2014)",
          edition: '2014',
          text: 'imported version',
        ),
      ),
      replaceAll: false,
    );
    expect(customConflict.counts.conflicts, 1);
    final customAfter = (await manager.getAllSpells())
        .firstWhere((spell) => spell.id == userId);
    expect(customAfter.text, 'custom');
  });

  test('delete and update by id leave duplicate entries intact', () async {
    final xml = _document(
      '${_spellXml("Fireball", source: "PHB", sourceName: "Player's Handbook (2014)", edition: "2014", text: "old")}'
      '${_spellXml("Fireball", source: "XPHB", sourceName: "Player's Handbook (2024)", edition: "2024", text: "new")}',
    );
    await _import(manager, xml, replaceAll: true);
    var spells = await manager.getAllSpells();
    final phb = spells.firstWhere((s) => s.meta?.source == 'PHB');

    await manager.updateEntryById(
      'spells',
      phb.id!,
      SpellData(
        name: 'Fireball',
        classes: phb.classes,
        level: phb.level,
        school: phb.school,
        ritual: phb.ritual,
        time: phb.time,
        range: phb.range,
        components: phb.components,
        duration: phb.duration,
        text: 'edited old',
      ),
    );
    spells = await manager.getAllSpells();
    expect(spells, hasLength(2));
    final editedPhb = spells.firstWhere((s) => s.meta?.source == 'PHB');
    final untouchedXphb = spells.firstWhere((s) => s.meta?.source == 'XPHB');
    expect(editedPhb.text, 'edited old');
    expect(editedPhb.meta?.modified, isTrue);
    expect(untouchedXphb.text, 'new');
    expect(untouchedXphb.meta?.modified, isFalse);

    await manager.deleteEntryById('spells', untouchedXphb.id!);
    spells = await manager.getAllSpells();
    expect(spells, hasLength(1));
    expect(spells.single.meta?.source, 'PHB');
    await manager.deleteEntryById('spells', editedPhb.id!);
    expect(await manager.getAllSpells(), isEmpty);
  });

  test('replace all creates timestamped backup and keeps five newest', () async {
    await _import(
      manager,
      _document(
        _spellXml(
          'Fireball',
          source: 'PHB',
          sourceName: "Player's Handbook (2014)",
          edition: '2014',
        ),
      ),
      replaceAll: true,
    );
    final replaceResult = await _import(
      manager,
      _document(
        _spellXml(
          'Magic Missile',
          source: 'PHB',
          sourceName: "Player's Handbook (2014)",
          edition: '2014',
        ),
      ),
      replaceAll: true,
    );
    expect(replaceResult.backupPath, isNotNull);
    final backup = File(replaceResult.backupPath!);
    expect(await backup.exists(), isTrue);
    expect(await backup.length(), greaterThan(0));
    expect(
      p.basename(backup.path),
      matches(RegExp(r'^wiki\.db\.backup-\d{8}-\d{6}(-\d+)?$')),
    );
    final remaining = await manager.getAllSpells();
    expect(remaining.single.name, 'Magic Missile');

    final db = await manager.database;
    final imports = await db.query('wiki_imports', orderBy: 'id ASC');
    expect(imports, hasLength(2));
    expect(imports.last['mode'], 'replace');
    expect(imports.last['fileName'], 'test.xml');
    final counts = jsonDecode(imports.last['counts'] as String) as Map;
    expect(counts['added'], 1);

    for (var i = 0; i < 7; i++) {
      await manager.createBackup();
    }
    final backups = tempDir
        .listSync()
        .whereType<File>()
        .where((f) => p.basename(f.path).contains('.backup-'))
        .toList();
    expect(backups, hasLength(5));
  });

  test('class slot vectors with ten values survive the database round-trip',
      () async {
    final classId = await manager.insertClass(
      ClassData(
        name: 'Test Mage',
        hd: '6',
        proficiency: 'Intelligence',
        spellAbility: 'Intelligence',
        numSkills: '2',
        armor: 'none',
        weapons: 'dagger',
        tools: 'none',
        wealth: '4d4x10',
        autolevels: [
          Autolevel(
            level: '20',
            features: [
              FeatureData(name: 'Mastery', description: 'Mastered.'),
            ],
            slots: Slots(slots: [4, 4, 3, 3, 3, 3, 2, 2, 1, 1]),
          ),
        ],
      ),
    );
    final loaded = (await manager.getAllClasses()).single;
    expect(loaded.id, classId);
    expect(loaded.armor, 'none');
    expect(loaded.weapons, 'dagger');
    expect(loaded.wealth, '4d4x10');
    expect(loaded.meta?.origin, 'user');
    expect(
      loaded.autolevels.single.slots?.slots,
      [4, 4, 3, 3, 3, 3, 2, 2, 1, 1],
    );
  });

  test('migrates a version 3 database and marks existing rows as legacy',
      () async {
    final legacyDir = await Directory.systemTemp.createTemp('dnd_wiki_legacy');
    final legacyPath = p.join(legacyDir.path, 'wiki.db');
    final legacyDb = await openDatabase(
      legacyPath,
      version: 3,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE wiki_spells (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            level TEXT,
            school TEXT,
            ritual TEXT,
            time TEXT,
            range TEXT,
            components TEXT,
            duration TEXT,
            text TEXT
          )
        ''');
        await db.insert('wiki_spells', {
          'name': 'Legacy Spell',
          'level': '0',
          'school': 'EV',
          'ritual': 'NO',
          'time': '1 action',
          'range': 'Touch',
          'components': 'V',
          'duration': '1 minute',
          'text': 'Legacy text',
        });
      },
    );
    await legacyDb.close();

    final legacyManager = WikiDatabaseManager(
      databasePath: legacyPath,
      backupDir: legacyDir.path,
    );
    final spells = await legacyManager.getAllSpells();
    expect(spells, hasLength(1));
    expect(spells.single.id, isNotNull);
    expect(spells.single.meta?.origin, 'legacy');
    expect(spells.single.rolls, isEmpty);

    final db = await legacyManager.database;
    final spellColumns = (await db.rawQuery('PRAGMA table_info(wiki_spells)'))
        .map((row) => row['name'])
        .toSet();
    expect(spellColumns, contains('rolls'));
    final tables = (await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    ))
        .map((row) => row['name'])
        .toSet();
    expect(tables, containsAll(['wiki_entry_meta', 'wiki_imports']));
    await legacyManager.close();
    await legacyDir.delete(recursive: true);
  });
}
