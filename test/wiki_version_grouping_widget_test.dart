import 'dart:convert';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';
import 'package:dnd/views/wiki_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _VersionGroupingParser extends WikiParser {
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
      text: 'old fireball',
      id: 1,
      meta: const WikiEntryMeta(
        source: 'PHB',
        sourceName: 'Book 2014',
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
      text: 'new fireball',
      id: 2,
      meta: const WikiEntryMeta(
        source: 'XPHB',
        sourceName: 'Book 2024',
        edition: '2024',
        page: '274',
        origin: 'imported',
      ),
    ),
    SpellData(
      name: 'Magic Missile',
      classes: const ['Wizard'],
      level: '1',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '120 feet',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'three darts',
      id: 3,
      meta: const WikiEntryMeta(
        source: 'OTHER',
        sourceName: 'Other Book',
        edition: '2024',
        page: '1',
        origin: 'imported',
      ),
    ),
  ];

  @override
  Future<List<ItemData>> get items async => [
    ItemData(
      name: 'Item A',
      type: 'M',
      weight: '1',
      value: '1',
      text: 'Item A 2014',
      id: 20,
      meta: const WikiEntryMeta(
        source: 'PHB',
        sourceName: 'Book 2014',
        edition: '2014',
        page: '1',
        origin: 'imported',
      ),
    ),
    ItemData(
      name: 'Item B',
      type: 'M',
      weight: '1',
      value: '1',
      text: 'Item B 2024',
      id: 21,
      meta: const WikiEntryMeta(
        source: 'XPHB',
        sourceName: 'Book 2024',
        edition: '2024',
        page: '2',
        origin: 'imported',
      ),
    ),
    ItemData(
      name: 'Item C',
      type: 'M',
      weight: '1',
      value: '1',
      text: 'Item C 2014',
      id: 22,
      meta: const WikiEntryMeta(
        source: 'PHB',
        sourceName: 'Book 2014',
        edition: '2014',
        page: '3',
        origin: 'imported',
      ),
    ),
    ItemData(
      name: 'Item C',
      type: 'M',
      weight: '1',
      value: '1',
      text: 'Item C 2024',
      id: 23,
      meta: const WikiEntryMeta(
        source: 'XPHB',
        sourceName: 'Book 2024',
        edition: '2024',
        page: '4',
        origin: 'imported',
      ),
    ),
    ItemData(
      name: 'Item C',
      type: 'M',
      weight: '1',
      value: '1',
      text: 'Item C homebrew',
      id: 24,
      meta: const WikiEntryMeta(
        source: '',
        sourceName: '',
        edition: '',
        origin: 'user',
      ),
    ),
  ];

  @override
  Future<List<Creature>> get creatures async => [
    Creature(
      name: 'Catoblepas',
      size: 'L',
      type: 'monstrosity',
      alignment: 'unaligned',
      ac: 16,
      maxHP: 127,
      cr: '5',
      traits: [Trait(name: 'Stench', description: 'Revised catoblepas text.')],
      id: 30,
      meta: const WikiEntryMeta(
        source: 'MPMM',
        sourceName: 'Mordenkainen Presents: Monsters of the Multiverse',
        edition: '2014',
        page: '70',
        origin: 'imported',
        otherSources: [
          WikiSourceRef(
            source: 'VGM',
            sourceName: "Volo's Guide to Monsters",
            edition: '2014',
            page: '129',
          ),
        ],
      ),
    ),
    Creature(
      name: 'Catoblepas',
      size: 'L',
      type: 'monstrosity',
      alignment: 'unaligned',
      ac: 16,
      maxHP: 127,
      cr: '5',
      traits: [Trait(name: 'Stench', description: 'Original catoblepas text.')],
      id: 31,
      meta: const WikiEntryMeta(
        source: 'VGM',
        sourceName: "Volo's Guide to Monsters",
        edition: '2014',
        page: '129',
        origin: 'imported',
      ),
    ),
  ];

  @override
  Future<List<ClassData>> get classes async => [];
  @override
  Future<List<RaceData>> get races async => [];
  @override
  Future<List<BackgroundData>> get backgrounds async => [];
  @override
  Future<List<FeatData>> get feats async => [];

  @override
  Future<Map<String, int>> getEntityCounts() async => const {
    'classes': 0,
    'races': 0,
    'backgrounds': 0,
    'feats': 0,
    'spells': 3,
    'creatures': 2,
    'items': 5,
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

Future<void> _openCategory(WidgetTester tester, String category) async {
  final tile = find.text(category);
  await tester.ensureVisible(tile.first);
  await tester.tap(tile.first);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'Catoblepas groups, swaps via source tag, and respects priority',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(_VersionGroupingParser()));
      await tester.pumpAndSettle();

      await _openCategory(tester, 'Monsters');
      expect(find.text('Catoblepas'), findsOneWidget);
      expect(find.text('2 versions'), findsOneWidget);
      expect(find.textContaining('Multiverse'), findsOneWidget);
      expect(find.textContaining('+1'), findsOneWidget);

      await tester.tap(find.text('Catoblepas'));
      await tester.pumpAndSettle();
      expect(find.text('Revised catoblepas text.'), findsOneWidget);

      final trigger = find.byKey(const ValueKey('wiki-source-version-trigger'));
      expect(trigger, findsOneWidget);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(find.text('Versions'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('wiki-version-choice-30')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('wiki-version-choice-31')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('wiki-version-choice-31')));
      await tester.pumpAndSettle();
      expect(find.text('Original catoblepas text.'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _openCategory(tester, 'Items');
      expect(find.text('4 of 4'), findsOneWidget);
      expect(find.text('Item A'), findsOneWidget);
      expect(find.text('Item B'), findsOneWidget);
      expect(find.text('Item C'), findsNWidgets(2));
      expect(find.text('2 versions'), findsOneWidget);

      final groupedItemC = find.byWidgetPredicate(
        (widget) =>
            widget is WikiEntryRow &&
            wikiEntryName(widget.entry) == 'Item C' &&
            widget.versionCount == 2,
      );
      expect(groupedItemC, findsOneWidget);
      expect(
        find.descendant(of: groupedItemC, matching: find.text('Book 2024')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('wiki-filter-version-preference')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prefer 2014'));
      await tester.pumpAndSettle();
      expect(find.text('Version preference: Prefer 2014'), findsOneWidget);
      final switchedItemC = find.byWidgetPredicate(
        (widget) =>
            widget is WikiEntryRow &&
            wikiEntryName(widget.entry) == 'Item C' &&
            widget.versionCount == 2,
      );
      expect(
        find.descendant(of: switchedItemC, matching: find.text('Book 2014')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('search groups duplicates and uses the filter preference', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_VersionGroupingParser()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Fireball');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();

    expect(find.byType(WikiEntryRow), findsOneWidget);
    expect(find.text('2 versions'), findsOneWidget);
    expect(find.text('Book 2024'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'initial search');

    final sourceFilter = find.text('Source');
    await tester.ensureVisible(sourceFilter);
    await tester.pumpAndSettle();
    await tester.tap(sourceFilter);
    await tester.pumpAndSettle();
    expect(find.text('Version preference'), findsOneWidget);
    await tester.tap(find.text('Prefer 2014'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byType(WikiEntryRow), findsOneWidget);
    expect(find.text('Book 2014'), findsOneWidget);
    expect(find.text('Book 2024'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact grouped cards and source chooser stay overflow-free', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_VersionGroupingParser()));
    await tester.pumpAndSettle();
    await _openCategory(tester, 'Monsters');
    expect(find.text('Catoblepas'), findsOneWidget);
    expect(find.text('2 versions'), findsOneWidget);
    await tester.tap(find.text('Catoblepas'));
    await tester.pumpAndSettle();
    final trigger = find.byKey(const ValueKey('wiki-source-version-trigger'));
    await tester.ensureVisible(trigger);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.text('Versions'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('wiki-version-choice-31')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved cards group by name and follow explicit preference', (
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
          'category': 'spells',
          'name': 'Fireball',
          'timestamp': 2,
          'sourceKey': 'phb',
        },
      ]),
    });
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_VersionGroupingParser()));
    await tester.pumpAndSettle();

    expect(find.text('Continue Reading'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Fireball'), findsNWidgets(2));
    expect(find.text('Book 2024'), findsOneWidget);
    expect(find.text('Book 2014'), findsOneWidget);
    expect(find.text('2 versions'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    // Explicit edition preference overrides saved/last-viewed variants for
    // grouped cards, while both saved sections collapse to one card each.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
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
          'category': 'spells',
          'name': 'Fireball',
          'timestamp': 2,
          'sourceKey': 'phb',
        },
      ]),
      'wiki_duplicate_edition_preference': '2014',
    });
    await tester.pumpWidget(_app(_VersionGroupingParser()));
    await tester.pumpAndSettle();
    expect(find.text('Book 2014'), findsNWidgets(2));
    expect(find.text('Book 2024'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
