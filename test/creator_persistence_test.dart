import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/creator/character_draft.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_database_manager.dart';
import 'package:dnd/configs/defines.dart';

CharacterCreationRequest _request(
  String name, {
  String itemName = 'Quarterstaff',
  String spellName = 'Magic Missile',
  int level = 1,
  int hp = 8,
}) {
  final race = RaceData(
    name: 'Dragonborn',
    size: 'M',
    speed: 30,
    ability: 'Str 2, Cha 1',
    proficiency: '',
    spellAbility: '',
    traits: [FeatureData(name: 'Breath Weapon', description: 'Breathe energy.')],
  );
  final cls = ClassData(
    name: 'Wizard',
    hd: '6',
    proficiency: 'Intelligence, Wisdom, Arcana, History',
    spellAbility: 'Intelligence',
    numSkills: '2',
    autolevels: [
      Autolevel(
        level: '1',
        features: [FeatureData(name: 'Spellcasting', description: 'Cast spells.')],
        slots: Slots(slots: const [3, 2]),
      ),
      Autolevel(level: '2', slots: Slots(slots: const [3, 3])),
    ],
  );
  final background = BackgroundData(
    name: 'Acolyte',
    proficiency: 'Insight, Religion',
    traits: const [],
  );
  final spell = SpellData(
    name: spellName,
    classes: const ['Wizard'],
    level: '1',
    school: 'EV',
    ritual: 'NO',
    time: '1 action',
    range: '120 feet',
    components: 'V, S',
    duration: 'Instantaneous',
    text: 'Spell description',
  );
  final item = ItemData(
    name: itemName,
    type: 'M',
    weight: '4',
    value: '2',
    text: 'Item description',
  );
  return CharacterCreationRequest(
    name: name,
    level: level,
    race: race,
    classData: cls,
    background: background,
    feat: null,
    grantedFeats: [
      FeatData(name: 'Magic Initiate', text: 'Granted by background.'),
    ],
    abilityScores: const {
      'STR': 10,
      'DEX': 14,
      'CON': 14,
      'INT': 16,
      'WIS': 12,
      'CHA': 8,
    },
    hp: hp,
    skillProficiencies: const {
      'acrobatics': false,
      'animal_handling': false,
      'arcana': true,
      'athletics': false,
      'deception': false,
      'history': true,
      'insight': true,
      'intimidation': false,
      'investigation': false,
      'medicine': false,
      'nature': false,
      'perception': false,
      'performance': false,
      'persuasion': false,
      'religion': true,
      'sleight_of_hand': false,
      'stealth': false,
      'survival': false,
    },
    skillExpertise: const {'arcana': true},
    savingThrows: const {'INT': true, 'WIS': true},
    spells: [spell],
    equipment: [
      EquipmentLine(item: item, quantity: 3),
    ],
    currency: const EquipmentCurrency(gp: 12, sp: 5, cp: 7),
    toolProficiencies: const {"calligrapher's supplies"},
    languageProficiencies: const {'Common', 'Draconic'},
    armorProficiencies: const {'light'},
    weaponProficiencies: const {'simple'},
    manualNotes: const ['[Alert] (open): resolve manually'],
  );
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory dir;
  late ProfileManager manager;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('dnd_creator_persist_');
    manager = ProfileManager(databasePathOverride: p.join(dir.path, 'characters.db'));
  });

  tearDown(() async {
    try {
      await manager.closeDB();
    } catch (_) {}
    try {
      await databaseFactory.deleteDatabase(p.join(dir.path, 'characters.db'));
    } catch (_) {}
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('saves every field atomically and rejects duplicate names', () async {
    await manager.initialize();
    final id = await manager.createCharacterFromRequest(_request('Saved Hero'));
    final db = await databaseFactory.openDatabase(p.join(dir.path, 'characters.db'));
    addTearDown(db.close);

    final info = (await db.query('info', where: 'charId = ?', whereArgs: [id])).single;
    final stats = (await db.query('stats', where: 'charId = ?', whereArgs: [id])).single;
    final saves = (await db.query('savingthrow', where: 'charId = ?', whereArgs: [id])).single;
    final profs = (await db.query('proficiencies', where: 'charId = ?', whereArgs: [id])).single;
    final bag = (await db.query('bag', where: 'charId = ?', whereArgs: [id])).single;
    final items = await db.query('items', where: 'charId = ?', whereArgs: [id]);
    final spells = await db.query('spells', where: 'charId = ?', whereArgs: [id]);
    final skills = await db.query('skills', where: 'charId = ?', whereArgs: [id]);
    final feats = await db.query('feats', where: 'charId = ?', whereArgs: [id]);
    final notes = await db.query('notes', where: 'charId = ?', whereArgs: [id]);

    expect(info['name'], 'Saved Hero');
    expect(info['race'], 'Dragonborn');
    expect(info['class'], 'Wizard');
    expect(info['size'], 'M');
    expect(stats['level'], 1);
    expect(stats['maxhp'], 8);
    expect(stats['currenthp'], 8);
    expect(stats['hitdicefactor'], 'd6');
    expect(stats['armor'], 12);
    expect(stats['INT'], 16);
    expect(stats['proficiencybonus'], 2);
    expect(stats['spell_save_dc'], 13);
    expect(stats['spell_attack_bonus'], 5);
    expect(saves['INT'], 1);
    expect(saves['WIS'], 1);
    expect(saves['STR'], 0);
    expect(profs['language_list'], 'Common, Draconic');
    expect(profs['tools_list'], "calligrapher's supplies");
    expect(profs['armor_light'], '1');
    expect(profs['armor_medium'], '');
    expect(profs['weapon_simple'], '1');
    expect(bag['gold'], 12);
    expect(bag['silver'], 5);
    expect(bag['copper'], 7);
    expect(items, hasLength(1));
    expect(items.single['itemname'], 'Quarterstaff');
    expect(items.single['amount'], 3);
    expect(spells, hasLength(1));
    expect(spells.single['spellname'], 'Magic Missile');
    expect(spells.single['status'], Defines.spellPrep);
    final arcana = skills.firstWhere((s) => s['skill'] == Defines.skillArcana);
    expect(arcana['proficiency'], 1);
    expect(arcana['expertise'], 1);
    expect(feats.map((f) => f['featname']), contains('Magic Initiate'));
    expect(notes.single['content'], contains('Alert'));

    // Duplicate names are case-insensitive and whitespace-insensitive.
    await expectLater(
      manager.createCharacterFromRequest(_request('  saved hero  ')),
      throwsA(isA<StateError>()),
    );
    expect(await db.query('info'), hasLength(1));
  });

  test('rolls back every row when a write fails mid-creation', () async {
    await manager.initialize();
    final db = await databaseFactory.openDatabase(p.join(dir.path, 'characters.db'));
    addTearDown(db.close);
    await db.execute('''
      CREATE TRIGGER fail_test_items BEFORE INSERT ON items
      WHEN NEW.itemname = 'FAIL_ITEM'
      BEGIN SELECT RAISE(ABORT, 'forced failure'); END;
    ''');
    await expectLater(
      manager.createCharacterFromRequest(
        _request('Rollback Hero', itemName: 'FAIL_ITEM'),
      ),
      throwsA(anything),
    );
    expect(await db.query('info'), isEmpty);
    for (final table in ['stats', 'skills', 'savingthrow', 'proficiencies', 'bag', 'spells', 'spellslots', 'items', 'feats', 'notes']) {
      expect(await db.query(table), isEmpty, reason: '$table should be rolled back');
    }
  });

  test('wiki database migrates version 4 file and adds creator columns', () async {
    final wikiPath = p.join(dir.path, 'wiki_old.db');
    final old = await databaseFactory.openDatabase(
      wikiPath,
      options: OpenDatabaseOptions(version: 4),
    );
    await old.execute(
      'CREATE TABLE wiki_version (id INTEGER PRIMARY KEY AUTOINCREMENT, versionNumber TEXT)',
    );
    await old.insert('wiki_version', {'versionNumber': '4.0.0'});
    await old.close();
    final wm = WikiDatabaseManager(databasePath: wikiPath);
    final db = await wm.database;
    addTearDown(db.close);
    for (final table in ['wiki_classes', 'wiki_races', 'wiki_backgrounds', 'wiki_feats']) {
      final columns = await db.rawQuery('PRAGMA table_info($table)');
      expect(
        columns.map((c) => c['name']),
        contains('creator'),
        reason: '$table should gain creator column',
      );
    }
    final version = await db.query('wiki_version');
    expect(version.single['versionNumber'], '5.0.0');
  });
}
