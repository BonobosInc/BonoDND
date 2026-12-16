import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/classes/wiki_xml_codec.dart';

const _sampleXml = '''<?xml version="1.0" encoding="UTF-8"?>
<compendium version="5" auto_indent="NO">
  <spell source="XPHB" sourceName="Player's Handbook (2024)" edition="2024" page="239" otherSources="[{&quot;source&quot;:&quot;RMR&quot;,&quot;sourceName&quot;:&quot;Rick and Morty&quot;,&quot;edition&quot;:&quot;2014&quot;,&quot;page&quot;:&quot;53&quot;}]">
    <name>Fireball</name>
    <level>3</level>
    <school>V</school>
    <ritual>NO</ritual>
    <time>1 action</time>
    <range>150 feet</range>
    <components>V, S, M</components>
    <duration>Instantaneous</duration>
    <classes>Wizard, Sorcerer</classes>
    <text>Paragraph one.</text>
    <text/>
    <text>Paragraph two.</text>
    <roll>8d6</roll>
  </spell>
  <spell>
    <name>Legacy Light</name>
    <level>0</level>
    <school>EV</school>
    <ritual>NO</ritual>
    <time>1 action</time>
    <range>Touch</range>
    <components>V, M</components>
    <duration>1 hour</duration>
    <classes>Cleric</classes>
    <text>Make light.</text>
    <text/>
    <text>Source: Player's Handbook p. 255</text>
  </spell>
  <feat source="PHB" sourceName="Player's Handbook (2014)" edition="2014" page="165">
    <name>Actor</name>
    <prerequisite>Level 4</prerequisite>
    <text>First paragraph.</text>
    <text>Second paragraph.</text>
    <modifier category="ability score">cha +1</modifier>
    <modifier category="bonus">advantage</modifier>
    <proficiency>Deception</proficiency>
  </feat>
  <monster source="MM" sourceName="Monster Manual (2014)" edition="2014" page="166">
    <name>Goblin</name>
    <size>S</size>
    <type>humanoid</type>
    <alignment>neutral evil</alignment>
    <ac>15 (leather armor, shield)</ac>
    <hp>7 (2d6)</hp>
    <speed>30 ft.</speed>
    <str>8</str>
    <dex>14</dex>
    <con>10</con>
    <int>10</int>
    <wis>8</wis>
    <cha>8</cha>
    <save/>
    <skill>Stealth +6</skill>
    <resist>fire</resist>
    <vulnerable>cold</vulnerable>
    <immune>poison</immune>
    <conditionImmune>poisoned</conditionImmune>
    <senses>darkvision 60 ft.</senses>
    <passive>9</passive>
    <languages>Common, Goblin</languages>
    <cr>1/4</cr>
    <trait><name>Nimble</name><text>Line A.</text><text>Line B.</text></trait>
    <action><name>Scimitar</name><text>Hit one.</text><text>Hit two.</text><attack>Scimitar|4|1d6+2</attack></action>
    <legendary><name>Move</name><text>Move away.</text></legendary>
    <spells>light, mage hand</spells>
    <slots>3</slots>
    <environment>forest</environment>
  </monster>
  <item source="PHB" sourceName="Player's Handbook (2014)" edition="2014" page="149">
    <name>Battleaxe</name>
    <type>M</type>
    <weight>4</weight>
    <value>10</value>
    <text>Versatile weapon.</text>
    <dmg1>1d8</dmg1>
    <dmg2>1d10</dmg2>
    <dmgType>S</dmgType>
    <property>V</property>
    <range/>
  </item>
  <item source="PHB" sourceName="Player's Handbook (2014)" edition="2014" page="145">
    <name>Chain Mail</name>
    <type>HA</type>
    <weight>55</weight>
    <value>75</value>
    <text>Heavy armor.</text>
    <ac>16</ac>
    <strength>13</strength>
    <stealth>disadvantage</stealth>
  </item>
  <class source="XPHB" sourceName="Player's Handbook (2024)" edition="2024" page="174">
    <name>Wizard</name>
    <hd>6</hd>
    <proficiency>Intelligence</proficiency>
    <spellAbility>Intelligence</spellAbility>
    <numSkills>2</numSkills>
    <armor>none</armor>
    <weapons>simple</weapons>
    <tools>none</tools>
    <wealth>4d4x10</wealth>
    <autolevel level="1">
      <feature><name>Spellcasting</name><text>Cast spells.</text><text>More text.</text></feature>
      <slots>3, 2</slots>
    </autolevel>
  </class>
  <race source="PHB" sourceName="Player's Handbook (2014)" edition="2014" page="23">
    <name>Elf</name>
    <size>M</size>
    <speed>30</speed>
    <ability>Dex 2</ability>
    <proficiency>Perception</proficiency>
    <spellAbility/>
    <trait><name>Darkvision</name><text>See dark.</text><text>Further.</text></trait>
  </race>
  <background source="PHB" sourceName="Player's Handbook (2014)" edition="2014" page="127">
    <name>Acolyte</name>
    <proficiency>Insight, Religion</proficiency>
    <trait><name>Shelter</name><text>Temple shelter.</text><text>More.</text></trait>
  </background>
  <feat>
    <prerequisite>Missing name</prerequisite>
    <text>This entry is invalid and should be skipped.</text>
  </feat>
</compendium>''';

String _document(String body) =>
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<compendium version="5" auto_indent="NO">\n$body\n</compendium>';

void main() {
  test('parses provenance, multi-text, defenses and extra fields', () {
    final parsed = parseCompendiumXml(_sampleXml);
    expect(parsed.warnings, hasLength(1));
    expect(parsed.warnings.first, contains('feats'));

    final spells = parsed.entries['spells'] as List<SpellData>;
    expect(spells, hasLength(2));
    final fireball = spells.first;
    expect(fireball.name, 'Fireball');
    expect(fireball.text, 'Paragraph one.\n\nParagraph two.');
    expect(fireball.rolls, ['8d6']);
    expect(fireball.classes, ['Wizard', 'Sorcerer']);
    expect(fireball.meta?.source, 'XPHB');
    expect(fireball.meta?.edition, '2024');
    expect(fireball.meta?.page, '239');
    expect(fireball.meta?.otherSources.single.sourceName, 'Rick and Morty');

    final legacy = spells.last;
    expect(legacy.meta?.sourceName, "Player's Handbook");
    expect(legacy.meta?.page, '255');
    expect(legacy.meta?.edition, '');

    final feat = (parsed.entries['feats'] as List<FeatData>).single;
    expect(feat.text, 'First paragraph.\nSecond paragraph.');
    expect(feat.modifiers, hasLength(2));
    expect(feat.modifiers.first.category, 'ability score');
    expect(feat.proficiency, 'Deception');

    final monster = (parsed.entries['creatures'] as List<Creature>).single;
    expect(monster.ac, 15);
    expect(monster.acText, '15 (leather armor, shield)');
    expect(monster.maxHP, 7);
    expect(monster.hpText, '7 (2d6)');
    expect(monster.resistances, 'fire');
    expect(monster.vulnerabilities, 'cold');
    expect(monster.immunities, 'poison');
    expect(monster.conditionImmunities, 'poisoned');
    expect(monster.spells, 'light, mage hand');
    expect(monster.slots, '3');
    expect(monster.environment, 'forest');
    expect(monster.traits.single.description, 'Line A.\nLine B.');
    expect(monster.actions.single.description, 'Hit one.\nHit two.');
    expect(monster.actions.single.attack, 'Scimitar|4|1d6+2');

    final items = parsed.entries['items'] as List<ItemData>;
    final axe = items.firstWhere((item) => item.name == 'Battleaxe');
    expect(axe.dmg1, '1d8');
    expect(axe.dmg2, '1d10');
    expect(axe.dmgType, 'S');
    expect(axe.property, 'V');
    final mail = items.firstWhere((item) => item.name == 'Chain Mail');
    expect(mail.isArmorLike, isTrue);
    expect(mail.ac, '16');
    expect(mail.strength, '13');
    expect(mail.stealth, 'disadvantage');

    final cls = (parsed.entries['classes'] as List<ClassData>).single;
    expect(cls.armor, 'none');
    expect(cls.weapons, 'simple');
    expect(cls.tools, 'none');
    expect(cls.wealth, '4d4x10');
    expect(cls.autolevels.single.features?.single.description,
        'Cast spells.\nMore text.');

    final race = (parsed.entries['races'] as List<RaceData>).single;
    expect(race.traits.single.description, 'See dark.\nFurther.');
    final background = (parsed.entries['backgrounds'] as List<BackgroundData>).single;
    expect(background.traits.single.description, 'Temple shelter.\nMore.');
  });

  test('export includes items, provenance and round-trips losslessly', () {
    final parsed = parseCompendiumXml(_sampleXml);
    final xmlOut = buildWikiCompendiumXml(parsed.entries);
    expect(xmlOut, contains('<item '));
    expect(xmlOut, contains('source="XPHB"'));
    expect(xmlOut, contains('otherSources'));

    final reparsed = parseCompendiumXml(xmlOut);
    expect(reparsed.warnings, isEmpty);
    for (final category in wikiImportCategories) {
      final before = parsed.entries[category] as List<dynamic>;
      final after = reparsed.entries[category] as List<dynamic>;
      expect(after.length, before.length, reason: category);
      for (var i = 0; i < before.length; i++) {
        expect(
          wikiEntryFingerprint(after[i]),
          wikiEntryFingerprint(before[i]),
          reason: '$category entry $i',
        );
      }
    }
  });

  test('export writes otherSources and modified flags', () {
    final entry = SpellData(
      name: 'Aid',
      classes: const ['Cleric'],
      level: '2',
      school: 'A',
      ritual: 'NO',
      time: '1 action',
      range: '30 feet',
      components: 'V, S',
      duration: '8 hours',
      text: 'Body.',
      meta: _meta,
    );
    final out = buildWikiCompendiumXml({
      'spells': [entry],
    });
    expect(out, contains('otherSources="'));
    expect(out, contains('modified="YES"'));
    final parsed = parseCompendiumXml(out);
    final spell = (parsed.entries['spells'] as List<SpellData>).single;
    expect(spell.meta?.otherSources, hasLength(1));
    expect(spell.meta?.otherSources.first.sourceName, 'Eberron');
    expect(spell.meta?.modified, isTrue);
    // otherSources was encoded as JSON with the expected fields.
    final match = RegExp(r'otherSources="([^"]+)"').firstMatch(out);
    expect(match, isNotNull);
    final decoded = jsonDecode(match!.group(1)!.replaceAll('&quot;', '"')) as List;
    expect(decoded.single['source'], 'ERLW');
  });

  test('legacy monster Source trait is used as provenance fallback', () {
    final parsed = parseCompendiumXml(_document('''
  <monster>
    <name>Goblin</name>
    <size>S</size>
    <trait><name>Source</name><text>Monster Manual (2014) p. 166</text></trait>
    <trait><name>Nimble Escape</name><text>Disengage.</text></trait>
  </monster>'''));
    final monster = (parsed.entries['creatures'] as List<Creature>).single;
    expect(monster.meta?.sourceName, 'Monster Manual (2014)');
    expect(monster.meta?.page, '166');
    expect(monster.meta?.edition, '2014');
  });

  test('rejects malformed or non-compendium xml', () {
    expect(() => parseCompendiumXml('<compendium'), throwsA(anything));
    expect(
      () => parseCompendiumXml('<root><spell/></root>'),
      throwsA(isA<FormatException>()),
    );
  });
}

const _meta = WikiEntryMeta(
  source: 'PHB',
  sourceName: "Player's Handbook (2014)",
  edition: '2014',
  page: '211',
  otherSources: [
    WikiSourceRef(
      source: 'ERLW',
      sourceName: 'Eberron',
      edition: '2014',
      page: '54',
    )
  ],
  origin: 'imported',
  modified: true,
);
