import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki/background_view.dart'
    show BackgroundDetailPage, FeatureDetailPage;
import 'package:dnd/views/wiki/classes_view.dart' show ClassDetailPage;
import 'package:dnd/views/wiki/creatures_view.dart';
import 'package:dnd/views/wiki/feat_view.dart';
import 'package:dnd/views/wiki/items_view.dart';
import 'package:dnd/views/wiki/races_view.dart';
import 'package:dnd/views/wiki/spellwiki_view.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_data.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

const _meta = WikiEntryMeta(
  source: 'XPHB',
  sourceName: "Player's Handbook (2024)",
  edition: '2024',
  page: '178',
  origin: 'imported',
);

Widget _host(
  WikiCategory category,
  dynamic entry,
  Widget child, {
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    theme: DndTheme.dark(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: WikiDetailScope(
      category: category,
      entry: entry,
      catalog: null,
      userState: null,
      onOpenEntry: (_, _) {},
      onSwitchEntry: (_) {},
      child: child,
    ),
  );
}

void main() {
  group('description formatter', () {
    test('splits headings, labelled bullets, tables and strips source line', () {
      const raw = '''
You gain the following benefits.
Aberrant Fortitude
When you fail a save, roll 1d4.
• Skill Proficiencies: Insight, Religion
• Tool Proficiency: Calligrapher's Supplies

d8 | Personality Trait
1 | I quote sacred texts.

Source: Player's Handbook (2024) p. 178
''';
      final blocks = parseWikiDescription(raw);
      expect(blocks.any((b) => b.kind == WikiDescriptionBlockKind.heading), isTrue);
      expect(blocks.any((b) => b.kind == WikiDescriptionBlockKind.bullets), isTrue);
      expect(blocks.any((b) => b.kind == WikiDescriptionBlockKind.table), isTrue);
      expect(blocks.any((b) => b.kind == WikiDescriptionBlockKind.source), isFalse);
      final bullets =
          blocks.firstWhere((b) => b.kind == WikiDescriptionBlockKind.bullets).bullets;
      expect(bullets.first.label, 'Skill Proficiencies');
      expect(bullets.first.text, 'Insight, Religion');
      final table =
          blocks.firstWhere((b) => b.kind == WikiDescriptionBlockKind.table).tableRows;
      expect(table.first, ['d8', 'Personality Trait']);
      expect(table[1], ['1', 'I quote sacred texts.']);
    });

    test('keeps source block when requested', () {
      final blocks = parseWikiDescription(
        'Short text.\n\nSource: Book p. 1',
        stripTrailingSource: false,
      );
      expect(
        blocks.any((b) => b.kind == WikiDescriptionBlockKind.source),
        isTrue,
      );
    });

    test('handles higher-level spell headings', () {
      final blocks = parseWikiDescription(
        'The spell burns brightly.\n\nAt Higher Levels. The damage increases by 1d6.',
      );
      expect(blocks[1].kind, WikiDescriptionBlockKind.heading);
      expect(blocks[1].text, 'At Higher Levels');
      expect(blocks[2].kind, WikiDescriptionBlockKind.paragraph);
    });

    test('humanizes legacy map-like creature lists', () {
      expect(
        humanizeWikiLegacyList(
          "cold, fire, {'resist': ['bludgeoning', 'piercing'], 'note': 'from nonmagical attacks', 'cond': True}",
        ),
        'cold, fire, bludgeoning, piercing (from nonmagical attacks)',
      );
      expect(
        humanizeWikiLegacyList(
          "{'conditionImmune': ['charmed'], 'note': '(with Mind Blank)', 'cond': True}",
        ),
        'charmed (with Mind Blank)',
      );
    });
  });

  testWidgets('all wiki detail categories render on wide and compact layouts', (
    tester,
  ) async {
    final cls = ClassData(
      name: 'Very Long Fighter Archetype Name For Wrapping',
      hd: '10',
      proficiency: 'Strength, Constitution, Acrobatics, Athletics, Perception',
      spellAbility: 'Charisma',
      numSkills: '2',
      armor: 'light, medium, heavy, shield',
      weapons: 'simple, martial',
      tools: "smith's tools",
      wealth: '5d4x10',
      autolevels: [
        Autolevel(
          level: '1',
          features: [
            FeatureData(name: 'Second Wind', description: 'Recover hit points.'),
            FeatureData(name: 'Spellcasting', description: 'Cast spells.'),
          ],
          slots: Slots(slots: const [0, 2, 0, 0, 0, 0, 0, 0, 0, 0]),
        ),
        Autolevel(
          level: '2',
          features: [
            FeatureData(name: 'Action Surge', description: 'Take an extra action.'),
          ],
          slots: Slots(slots: const [0, 4, 2, 0, 0, 0, 0, 0, 0, 0]),
        ),
      ],
      id: 1,
      meta: _meta,
      creatorJson: jsonEncode({
        'schema': 1,
        'hitDie': 10,
        'proficiencyGrants': [
          {
            'kind': 'skill',
            'fixed': <String>[],
            'choices': [
              {
                'choose': 2,
                'from': ['skill:athletics', 'skill:perception'],
              },
            ],
          },
        ],
        'equipmentGroups': [
          {
            'id': 'equipment-0',
            'options': [
              {
                'key': 'a',
                'label': 'A',
                'items': [
                  {
                    'name': 'Longsword',
                    'key': 'longsword|xphb',
                    'source': 'XPHB',
                    'quantity': 1,
                  },
                ],
              },
              {
                'key': 'b',
                'label': 'B',
                'items': <dynamic>[],
                'currency': {'gp': 150, 'sp': 0, 'cp': 0},
              },
            ],
          },
        ],
      }),
    );
    final race = RaceData(
      name: 'Dragonborn of Bahamut',
      size: 'M',
      speed: 30,
      ability: 'Str 2, Cha 1',
      proficiency: 'Perception',
      spellAbility: '',
      traits: [
        FeatureData(
          name: 'Breath Weapon',
          description: 'Exhale destructive energy.\n\nSource: PHB p. 34',
        ),
      ],
      id: 2,
      meta: _meta,
    );
    final background = BackgroundData(
      name: 'Acolyte of the Ancient Faith',
      proficiency: 'Insight, Religion',
      traits: [
        FeatureData(
          name: 'Description',
          description:
              '• Ability Scores: Intelligence, Wisdom, Charisma\n\n'
              '• Feat: Magic Initiate (Cleric)\n\n'
              '• Skill Proficiencies: Insight, Religion\n\n'
              'Source: Player\'s Handbook (2024) p. 178',
        ),
        FeatureData(
          name: 'Shelter of the Faithful',
          description: 'Temples offer you shelter.',
        ),
      ],
      id: 3,
      meta: _meta,
      creatorJson: jsonEncode({
        'schema': 1,
        'ability': {
          'fixed': <String, int>{},
          'choices': [
            {
              'from': ['INT', 'WIS', 'CHA'],
              'amounts': [2, 1],
            },
          ],
        },
        'proficiencyGrants': [
          {
            'kind': 'skill',
            'fixed': ['skill:insight', 'skill:religion'],
            'choices': <dynamic>[],
          },
        ],
        'originFeats': [
          {
            'name': 'Magic Initiate',
            'displayName': 'Magic Initiate (Cleric)',
            'source': 'XPHB',
          },
        ],
        'equipmentGroups': [
          {
            'id': 'equipment-0',
            'options': [
              {
                'key': 'a',
                'label': 'A',
                'items': [
                  {
                    'name': 'Book (prayers)',
                    'key': 'book|xphb',
                    'source': 'XPHB',
                    'quantity': 1,
                  },
                ],
                'currency': {'gp': 8, 'sp': 0, 'cp': 0},
              },
            ],
          },
        ],
      }),
    );
    final feat = FeatData(
      name: 'Alert',
      prerequisite: 'Level 4',
      modifier: 'Initiative +5',
      text:
          'Always on the lookout.\nYou gain a +5 bonus to initiative.\n\n'
          'Source: Player\'s Handbook (2014) p. 165',
      modifiers: const [
        FeatModifier(text: 'Initiative +5', category: 'benefit'),
      ],
      id: 4,
      meta: _meta,
    );
    final spell = SpellData(
      name: 'Fireball of the Nine Hells',
      classes: const ['Wizard', 'Sorcerer'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text:
          'A bright streak flashes from your pointing finger.\n\n'
          'At Higher Levels. The damage increases by 1d6.\n\n'
          'Source: Player\'s Handbook (2024) p. 274',
      id: 5,
      meta: _meta,
    );
    final item = ItemData(
      name: 'Battleaxe of the Long Winter',
      type: 'M',
      weight: '4',
      value: '10',
      text: 'A versatile battleaxe.\n\nSource: Player\'s Handbook (2014) p. 149',
      dmg1: '1d8',
      dmg2: '1d10',
      dmgType: 'S',
      property: 'M,V',
      id: 6,
      meta: _meta,
    );
    final creature = Creature(
      name: 'Ancient Red Dragon of the Northern Peaks',
      size: 'H',
      type: 'dragon',
      alignment: 'chaotic evil',
      ac: 22,
      maxHP: 546,
      speed: '40 ft., climb 40 ft., fly 80 ft.',
      str: 30,
      dex: 10,
      con: 29,
      intScore: 18,
      wis: 15,
      cha: 27,
      saves: 'Dex +7, Con +16',
      skills: 'Perception +14, Stealth +7',
      immunities: 'fire',
      senses: 'blindsight 60 ft., darkvision 120 ft.',
      languages: 'Common, Draconic',
      cr: '24',
      traits: [Trait(name: 'Legendary Resistance', description: 'Succeed on a failed save.')],
      actions: [
        CAction(
          name: 'Multiattack',
          description: 'The dragon makes three attacks.',
          attack: 'Multiattack|17|2d10+10',
        ),
      ],
      legendaryActions: [
        Legendary(name: 'Wing Attack', description: 'The dragon beats its wings.'),
      ],
      id: 7,
      meta: _meta,
    );

    final cases = <({
      WikiCategory category,
      dynamic entry,
      Widget page,
      List<String> expected,
    })>[
      (
        category: WikiCategory.classes,
        entry: cls,
        page: ClassDetailPage(classData: cls),
        expected: ['Class Features', 'Starting Equipment'],
      ),
      (
        category: WikiCategory.races,
        entry: race,
        page: RaceDetailPage(raceData: race),
        expected: ['Traits', 'Breath Weapon'],
      ),
      (
        category: WikiCategory.backgrounds,
        entry: background,
        page: BackgroundDetailPage(backgroundData: background),
        expected: ['Description', 'Features', 'Shelter of the Faithful'],
      ),
      (
        category: WikiCategory.feats,
        entry: feat,
        page: FeatDetailPage(featData: feat),
        expected: ['Description', 'Benefits', 'Alert'],
      ),
      (
        category: WikiCategory.spells,
        entry: spell,
        page: SpellDetailPage(spellData: spell),
        expected: ['Description', 'Fireball of the Nine Hells', 'At Higher Levels'],
      ),
      (
        category: WikiCategory.items,
        entry: item,
        page: ItemDetailPage(item: item),
        expected: ['Description', 'Properties', 'Battleaxe of the Long Winter'],
      ),
      (
        category: WikiCategory.creatures,
        entry: creature,
        page: CreatureDetailPage(creature: creature),
        expected: ['Statistics', 'Traits', 'Actions', 'Legendary Actions'],
      ),
    ];

    for (final size in const [Size(1280, 900), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final entry in cases) {
        await tester.pumpWidget(_host(entry.category, entry.entry, entry.page));
        await tester.pumpAndSettle();
        for (final text in entry.expected) {
          expect(
            find.textContaining(text),
            findsWidgets,
            reason: 'Expected "$text" on ${entry.category.name} at $size',
          );
        }
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow or layout error on ${entry.category.name} at $size',
        );
      }
    }
  });

  testWidgets('nested trait page shows parent context', (tester) async {
    final background = BackgroundData(
      name: 'Acolyte',
      proficiency: 'Insight, Religion',
      traits: const [],
      id: 3,
      meta: _meta,
    );
    final trait = FeatureData(
      name: 'Shelter of the Faithful',
      description: 'Temples offer you shelter.',
    );
    await tester.pumpWidget(
      _host(
        WikiCategory.backgrounds,
        background,
        FeatureDetailPage(featureData: trait),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ACOLYTE'), findsOneWidget);
    expect(find.text('Shelter of the Faithful'), findsWidgets);
    expect(find.text('Temples offer you shelter.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
