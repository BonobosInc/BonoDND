import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki_view.dart';

class _WikiTestParser extends WikiParser {
  @override
  Future<List<ClassData>> get classes async => [
    ClassData(
      name: 'Wizard',
      hd: '6',
      proficiency: 'Intelligence, Wisdom',
      spellAbility: 'Intelligence',
      numSkills: '2',
      autolevels: [
        Autolevel(
          level: '1',
          features: [
            FeatureData(
              name: 'Spellcasting',
              description: 'You can cast spells.',
            ),
          ],
        ),
      ],
    ),
  ];

  @override
  Future<List<RaceData>> get races async => [
    RaceData(
      name: 'Elf',
      size: 'M',
      speed: 30,
      ability: 'Dex +2',
      proficiency: 'Perception',
      spellAbility: '',
      traits: [
        FeatureData(name: 'Darkvision', description: 'See in the dark.'),
      ],
    ),
  ];

  @override
  Future<List<BackgroundData>> get backgrounds async => [
    BackgroundData(
      name: 'Acolyte',
      proficiency: 'Insight, Religion',
      traits: [
        FeatureData(
          name: 'Shelter of the Faithful',
          description: 'Temples offer you shelter.',
        ),
      ],
    ),
  ];

  @override
  Future<List<FeatData>> get feats async => [
    FeatData(
      name: 'Actor',
      prerequisite: '',
      text: 'Skilled at mimicry and dramatics.',
    ),
  ];

  @override
  Future<List<SpellData>> get spells async => [
    SpellData(
      name: 'Fireball',
      classes: const ['Sorcerer', 'Wizard'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'A bright streak flashes to a point and explodes in a fire explosion.',
    ),
    SpellData(
      name: 'Magic Missile',
      classes: const ['Sorcerer', 'Wizard'],
      level: '1',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '120 feet',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'You create three glowing darts of magical force.',
    ),
    SpellData(
      name: 'Light',
      classes: const ['Cleric', 'Wizard'],
      level: '0',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: 'Touch',
      components: 'V, M',
      duration: '1 hour',
      text: 'You touch one object and make it glow.',
    ),
  ];

  @override
  Future<List<Creature>> get creatures async => [
    Creature(
      name: 'Goblin',
      size: 'S',
      type: 'humanoid',
      alignment: 'neutral evil',
      ac: 15,
      maxHP: 7,
      cr: '1/4',
      traits: [Trait(name: 'Nimble Escape', description: 'Can disengage.')],
    ),
    Creature(
      name: 'Red Dragon',
      size: 'H',
      type: 'dragon',
      alignment: 'chaotic evil',
      ac: 19,
      maxHP: 256,
      cr: '10',
    ),
  ];

  @override
  Future<List<ItemData>> get items async => [
    ItemData(
      name: 'Longsword',
      type: 'M',
      weight: '3',
      value: '15',
      text: 'A martial melee weapon.',
    ),
    ItemData(
      name: 'Potion of Healing',
      type: 'P',
      weight: '0.5',
      value: '50',
      text: 'A red potion that restores hit points.',
    ),
  ];

  @override
  Future<Map<String, int>> getEntityCounts() async => {
    'classes': 1,
    'races': 1,
    'backgrounds': 1,
    'feats': 1,
    'spells': 3,
    'creatures': 2,
    'items': 2,
  };
}

Widget _testApp(WikiParser parser, {bool importFeat = false}) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: ThemeMode.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: WikiPage(wikiParser: parser, importFeat: importFeat),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Compendium hub shows category counts and navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testApp(_WikiTestParser()));
    await tester.pumpAndSettle();

    expect(find.text('Compendium'), findsOneWidget);
    expect(find.text('Browse Categories'), findsOneWidget);
    expect(find.text('Spells'), findsOneWidget);
    expect(find.text('3 entries'), findsOneWidget);

    await tester.tap(find.text('Spells'));
    await tester.pumpAndSettle();

    expect(find.text('Fireball'), findsOneWidget);
    expect(find.text('3 of 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('spell category filters by level and toggles favorites', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testApp(_WikiTestParser()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spells'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Level'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Level 3'));
    await tester.pumpAndSettle();

    expect(find.text('Fireball'), findsOneWidget);
    expect(find.text('Magic Missile'), findsNothing);
    expect(find.text('1 of 3'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Add to favorites').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Fireball'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening an entry records recent and returns to hub', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testApp(_WikiTestParser()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spells'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fireball'));
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsWidgets);
    expect(find.textContaining('150 feet'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Continue Reading'), findsOneWidget);
    expect(find.text('Fireball'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('import mode limits categories to character features', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testApp(_WikiTestParser(), importFeat: true));
    await tester.pumpAndSettle();

    expect(find.text('Monsters'), findsOneWidget);
    expect(find.text('Spells'), findsNothing);
    expect(find.text('Items'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('global search finds names and description matches', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_testApp(_WikiTestParser()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    expect(find.text('Search the compendium...'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'fire');
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();

    expect(find.text('Name matches'), findsOneWidget);
    expect(find.text('Fireball'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'explosion');
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();

    expect(find.text('Fireball'), findsOneWidget);
    expect(find.textContaining('explodes in a fire explosion'), findsOneWidget);

    // Multi-token queries match across text and show the matching snippet.
    await tester.enterText(find.byType(TextField).first, 'bright fire');
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsOneWidget);
    expect(find.textContaining('bright streak'), findsOneWidget);

    // Creature description matches show the matched ability text.
    await tester.enterText(find.byType(TextField).first, 'disengage');
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();
    expect(find.text('Goblin'), findsOneWidget);
    expect(find.textContaining('Can disengage.'), findsOneWidget);

    // Updating a query with existing results does not flash a loading state.
    await tester.enterText(find.byType(TextField).first, 'fire');
    await tester.pump(const Duration(milliseconds: 220));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'fireb');
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.byKey(const ValueKey('wiki-search-list')), findsOneWidget);
    expect(find.byKey(const ValueKey('wiki-search-loading')), findsNothing);
    // A new query does not show a misleading empty state while pending.
    await tester.enterText(find.byType(TextField).first, 'zzz');
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.byKey(const ValueKey('wiki-search-empty')), findsNothing);
    await tester.pump(const Duration(milliseconds: 240));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wiki-search-empty')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('catalog search supports diacritics and token matching', () async {
    final catalog = WikiCatalog(_AccentParser());
    addTearDown(catalog.dispose);
    final hits = await catalog.search('ubercharge');
    expect(hits.map((h) => h.name), contains('Übercharge'));
    final multi = await catalog.search('bright explosion');
    expect(multi.map((h) => h.name), contains('Fireball'));
    expect(multi.single.snippet.toLowerCase(), contains('explosion'));
  });
}

class _AccentParser extends WikiParser {
  @override
  Future<List<ClassData>> get classes async => const [];
  @override
  Future<List<RaceData>> get races async => const [];
  @override
  Future<List<BackgroundData>> get backgrounds async => const [];
  @override
  Future<List<FeatData>> get feats async => [
    FeatData(name: '\u00dcbercharge', text: 'A powerful surge.'),
    FeatData(
      name: 'Fireball',
      text: 'A bright streak flashes and creates an explosion.',
    ),
  ];
  @override
  Future<List<SpellData>> get spells async => const [];
  @override
  Future<List<Creature>> get creatures async => const [];
  @override
  Future<List<ItemData>> get items async => const [];
}
