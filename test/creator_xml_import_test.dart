import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/wiki_database_manager.dart';
import 'package:dnd/classes/wiki_parser.dart';

const _fixture = '''<?xml version="1.0"?>
<compendium xmlns:exsl="http://exslt.org/common" version="5" auto_indent="NO">
  <class source="PHB" sourceName="Player's Handbook (2014)" edition="2014">
    <name>Wizard</name>
    <hd>6</hd>
    <proficiency>Intelligence, Wisdom, Arcana, History</proficiency>
    <spellAbility>Intelligence</spellAbility>
    <numSkills>2</numSkills>
    <autolevel level="1"><slots>3, 2</slots></autolevel>
    <creator>{"schema":1,"hitDie":6,"spellcasting":{"ability":"INT","mode":"prepared","rulesMissing":false,"levels":{"1":{"cantrips":3,"prepared":{"value":2}}}}}</creator>
  </class>
  <race source="PHB" sourceName="Player's Handbook (2014)" edition="2014">
    <name>Dragonborn</name>
    <size>M</size>
    <speed>30</speed>
    <ability>Str 2, Cha 1</ability>
    <proficiency/>
    <spellAbility/>
    <creator>{"schema":1,"ability":{"fixed":{"STR":2,"CHA":1},"choices":[]}}</creator>
  </race>
  <background source="XPHB" sourceName="Player's Handbook (2024)" edition="2024">
    <name>Broken Background</name>
    <proficiency>Insight, Religion</proficiency>
    <creator>{this is not valid json</creator>
  </background>
  <feat source="PHB" sourceName="Player's Handbook (2014)" edition="2014">
    <name>Alert</name>
    <text>Narrative benefit.</text>
  </feat>
</compendium>
''';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('structured, missing and malformed creator payloads import safely', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_creator_xml_');
    addTearDown(() async {
      try {
        await databaseFactory.deleteDatabase(p.join(dir.path, 'wiki.db'));
      } catch (_) {}
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final parser = WikiParser(
      dbManager: WikiDatabaseManager(databasePath: p.join(dir.path, 'wiki.db')),
    );
    await parser.importXmlData(_fixture);

    final classes = await parser.classes;
    final races = await parser.races;
    final backgrounds = await parser.backgrounds;
    final feats = await parser.feats;
    expect(classes, hasLength(1));
    expect(races, hasLength(1));
    expect(backgrounds, hasLength(1));
    expect(feats, hasLength(1));

    final wizard = classes.single;
    expect(wizard.creatorJson, isNotNull);
    final wizardMech = CreatorMechanics.forClass(wizard);
    expect(wizardMech.hitDie, 6);
    expect(wizardMech.spellcasting!.ability, 'INT');
    expect(wizardMech.spellcasting!.levels[1]!.cantrips, 3);
    expect(wizardMech.spellcasting!.levels[1]!.value, 2);

    final raceMech = CreatorMechanics.forRace(races.single);
    expect(raceMech.ability!.fixed, {'STR': 2, 'CHA': 1});

    final broken = backgrounds.single;
    expect(broken.creatorJson, contains('not valid json'));
    final brokenMech = CreatorMechanics.forBackground(broken);
    expect(brokenMech.ability, isNull);
    expect(brokenMech.proficiencyGrants, isEmpty);

    final alert = feats.single;
    expect(alert.creatorJson, isNull);
    expect(CreatorMechanics.forFeat(alert).manual, isFalse);
  });
}
