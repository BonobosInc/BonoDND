import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki_view.dart';

class _MixedEditionParser extends WikiParser {
  @override
  Future<List<SpellData>> get spells async => [
    SpellData(
      name: 'Fireball',
      classes: const ['Wizard'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'old fireball text',
      id: 1,
      meta: const WikiEntryMeta(
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        page: '241',
        origin: 'imported',
      ),
    ),
    SpellData(
      name: 'Fireball',
      classes: const ['Wizard'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'new fireball text',
      id: 2,
      meta: const WikiEntryMeta(
        source: 'XPHB',
        sourceName: "Player's Handbook (2024)",
        edition: '2024',
        page: '274',
        origin: 'imported',
      ),
    ),
  ];

  @override
  Future<List<ClassData>> get classes async => [
    ClassData(
      name: 'Wizard',
      hd: '6',
      proficiency: 'Intelligence',
      spellAbility: 'Intelligence',
      numSkills: '2',
      autolevels: const [],
      id: 10,
      meta: const WikiEntryMeta(
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        page: '112',
        origin: 'imported',
      ),
    ),
    ClassData(
      name: 'Wizard',
      hd: '6',
      proficiency: 'Intelligence',
      spellAbility: 'Intelligence',
      numSkills: '2',
      autolevels: const [],
      id: 11,
      meta: const WikiEntryMeta(
        source: 'XPHB',
        sourceName: "Player's Handbook (2024)",
        edition: '2024',
        page: '174',
        origin: 'imported',
      ),
    ),
  ];

  @override
  Future<List<RaceData>> get races async => [];

  @override
  Future<List<BackgroundData>> get backgrounds async => [];

  @override
  Future<List<FeatData>> get feats async => [];

  @override
  Future<List<Creature>> get creatures async => [
    Creature(
      name: 'Goblin',
      size: 'S',
      type: 'humanoid',
      ac: 15,
      maxHP: 7,
      cr: '1/4',
      traits: [Trait(name: 'Armed', description: 'Longsword')],
      id: 30,
      meta: const WikiEntryMeta(
        source: 'MM',
        sourceName: 'Monster Manual (2014)',
        edition: '2014',
        page: '166',
        origin: 'imported',
      ),
    ),
  ];

  @override
  Future<List<ItemData>> get items async => [
    ItemData(
      name: 'Longsword',
      type: 'M',
      weight: '3',
      value: '15',
      text: 'A martial weapon.',
      id: 40,
      meta: const WikiEntryMeta(
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        page: '149',
        origin: 'imported',
      ),
    ),
  ];

  @override
  Future<Map<String, int>> getEntityCounts() async => {
    'classes': 2,
    'races': 0,
    'backgrounds': 0,
    'feats': 0,
    'spells': 2,
    'creatures': 1,
    'items': 1,
  };
}

Widget _app(WikiParser parser) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: ThemeMode.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: WikiPage(wikiParser: parser),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('mixed editions show badges, filters and version switching', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_MixedEditionParser()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Spells'));
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsOneWidget);
    expect(find.text("Player's Handbook (2024)"), findsOneWidget);
    expect(find.text('2 versions'), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);

    // Filter by 2024 edition.
    await tester.tap(find.text('Edition'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2024').last);
    await tester.pumpAndSettle();
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('Fireball'), findsOneWidget);

    // Clear the filter and open the 2024 entry.
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsOneWidget);
    await tester.tap(find.text("Player's Handbook (2024)"));
    await tester.pumpAndSettle();
    expect(find.text('new fireball text'), findsOneWidget);
    expect(find.text('Related'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Wizard'), findsOneWidget);

    // The source tag is an explicit version-switch affordance.
    final sourceMeta = find.byKey(const ValueKey('wiki-meta-source'));
    expect(sourceMeta, findsOneWidget);
    expect(
      find.descendant(
        of: sourceMeta,
        matching: find.text("Player's Handbook (2024)"),
      ),
      findsOneWidget,
    );
    final versionTrigger = find.byKey(
      const ValueKey('wiki-source-version-trigger'),
    );
    expect(versionTrigger, findsOneWidget);
    expect(
      find.descendant(of: versionTrigger, matching: find.byType(InkWell)),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('wiki-meta-edition')), findsOneWidget);

    // The explicit Other versions control remains available.
    expect(find.text('Other versions'), findsOneWidget);
    expect(find.byKey(const ValueKey('wiki-version-2')), findsNothing);
    final otherVersion = find.byKey(const ValueKey('wiki-version-1'));
    expect(otherVersion, findsOneWidget);
    expect(
      find.descendant(of: otherVersion, matching: find.byType(InkWell)),
      findsOneWidget,
    );

    // Source tag opens the chooser; selecting a version swaps in place.
    await tester.tap(versionTrigger);
    await tester.pumpAndSettle();
    expect(find.text('Versions'), findsOneWidget);
    expect(find.byKey(const ValueKey('wiki-version-choice-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('wiki-version-choice-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('wiki-version-choice-1')));
    await tester.pumpAndSettle();
    expect(find.text('old fireball text'), findsOneWidget);
    expect(
      find.descendant(
        of: sourceMeta,
        matching: find.text("Player's Handbook (2014)"),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('wiki-version-1')), findsNothing);
    final otherVersion2024 = find.byKey(const ValueKey('wiki-version-2'));
    expect(otherVersion2024, findsOneWidget);

    // Explicit Other versions chip switches back to 2024 as well.
    await tester.tap(otherVersion2024);
    await tester.pumpAndSettle();
    expect(find.text('new fireball text'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('wiki-version-1')));
    await tester.pumpAndSettle();
    expect(find.text('old fireball text'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Navigate back to the hub and follow an inline auto-link.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monsters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goblin'));
    await tester.pumpAndSettle();
    final linked = find.byWidgetPredicate(
      (widget) =>
          widget is RichText && widget.text.toPlainText().contains('Longsword'),
    );
    expect(linked, findsOneWidget);
    await tester.tap(linked);
    await tester.pumpAndSettle();
    expect(find.text('A martial weapon.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved entry cards with provenance do not overflow', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'wiki_favorite_entries': jsonEncode([
        {
          'category': 'spells',
          'name': 'Fireball',
          'timestamp': 1,
          'sourceKey': 'xphb',
        },
      ]),
      'wiki_recent_entries': jsonEncode([
        {
          'category': 'creatures',
          'name': 'Goblin',
          'timestamp': 2,
          'sourceKey': 'mm',
        },
      ]),
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_MixedEditionParser()));
    await tester.pumpAndSettle();

    expect(find.text('Continue Reading'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Goblin'), findsOneWidget);
    expect(find.text('Fireball'), findsOneWidget);
    expect(find.textContaining("Player's Handbook (2024)"), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
