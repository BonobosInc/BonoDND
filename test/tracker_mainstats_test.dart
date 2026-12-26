import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/character/mainstats_view.dart';
import 'package:dnd/views/character/tracker_widgets.dart';
import 'package:dnd/widgets/dnd_stepper_button.dart';

class _FakeParser extends WikiParser {
  @override
  Future<List<ItemData>> get items async => [];
}

class _TrackerManager extends ProfileManager {
  final List<Map<String, dynamic>> trackerRows;
  final Map<String, dynamic> stats = {
    Defines.statSTR: 16,
    Defines.statDEX: 14,
    Defines.statCON: 14,
    Defines.statINT: 18,
    Defines.statWIS: 12,
    Defines.statCHA: 10,
    Defines.statProficiencyBonus: 3,
    Defines.statLevel: 5,
    Defines.statXP: 6500,
    Defines.statCurrentHP: 42,
    Defines.statMaxHP: 50,
    Defines.statTempHP: 0,
    Defines.statArmor: 16,
    Defines.statInspiration: 0,
    Defines.statInitiative: 2,
    Defines.statInitiativeBonus: 0,
    Defines.statMovement: 30,
    Defines.statCurrentHitDice: 5,
    Defines.statMaxHitDice: 5,
    Defines.statHitDiceFactor: 'd8',
  };

  _TrackerManager(this.trackerRows);

  int _nextId = 100;

  @override
  Future<List<Map<String, dynamic>>> getStats() async => [Map.of(stats)];

  @override
  Future<void> updateStats({
    required String field,
    required dynamic value,
  }) async {
    stats[field] = value;
  }

  @override
  Future<List<Map<String, dynamic>>> getTracker() async =>
      trackerRows.map(Map<String, dynamic>.of).toList();

  @override
  Future<List<Map<String, dynamic>>> getConditions() async => [];

  @override
  Future<List<Creature>> getCreatures() async => [];

  @override
  Future<void> addTracker({
    required String tracker,
    int? value,
    int? max,
    String? type,
  }) async {
    trackerRows.add({
      'ID': _nextId++,
      'trackername': tracker,
      'value': value ?? 0,
      'max': max ?? 0,
      'type': type ?? 'never',
    });
  }

  @override
  Future<void> updateTracker({
    required dynamic uuid,
    String? tracker,
    int? value,
    int? max,
    String? type,
  }) async {
    final row = trackerRows.firstWhere((item) => item['ID'] == uuid);
    if (tracker != null) row['trackername'] = tracker;
    if (value != null) row['value'] = value;
    if (max != null) row['max'] = max;
    if (type != null) row['type'] = type;
  }

  @override
  Future<void> removeTracker(int uuid) async {
    trackerRows.removeWhere((item) => item['ID'] == uuid);
  }
}

class _RemovableManager extends _TrackerManager {
  _RemovableManager() : super([]);
  final List<Map<String, dynamic>> conditions = [
    {'ID': 7, 'condition': 'Prone'},
  ];
  final List<Creature> creatures = [
    Creature(name: 'Wolf', type: 'beast', maxHP: 11, currentHP: 11, uuid: 42),
  ];
  bool conditionRemoved = false;
  bool creatureRemoved = false;

  @override
  Future<List<Map<String, dynamic>>> getConditions() async =>
      conditions.map(Map<String, dynamic>.of).toList();

  @override
  Future<void> removeCondition(int uuid) async {
    conditionRemoved = uuid == 7;
    conditions.removeWhere((row) => row['ID'] == uuid);
  }

  @override
  Future<List<Creature>> getCreatures() async => List.of(creatures);

  @override
  Future<void> removeCreature(int uuid) async {
    creatureRemoved = uuid == 42;
    creatures.removeWhere((c) => c.uuid == uuid);
  }
}

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: DndTheme.dark(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('de'), Locale('en')],
    home: home,
  );
}

Finder _cardFor(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(TrackerCard));

Finder _stepInCard(String name, IconData icon) => find.descendant(
  of: _cardFor(name),
  matching: find.byWidgetPredicate(
    (widget) => widget is DndStepButton && widget.icon == icon,
  ),
);

Future<void> _pumpStats(WidgetTester tester, _TrackerManager manager) async {
  await tester.pumpWidget(
    _app(
      Scaffold(
        body: MainStatsPage(profileManager: manager, wikiParser: _FakeParser()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Bardic Inspiration'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tracker controls, editing and deletion persist through page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manager = _TrackerManager([
      {
        'ID': 1,
        'trackername': 'Bardic Inspiration',
        'value': 3,
        'max': 5,
        'type': 'long',
      },
    ]);

    await _pumpStats(tester, manager);

    await tester.tap(_stepInCard('Bardic Inspiration', Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(manager.trackerRows.single['value'], 4);
    expect(
      find.descendant(
        of: _cardFor('Bardic Inspiration'),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: _cardFor('Bardic Inspiration'),
        matching: find.text('Bardic Inspiration'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit Tracker'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('tracker-name-field')),
      'Heroic Inspiration',
    );
    await tester.tap(find.byKey(const ValueKey('tracker-reset-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Short Rest').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tracker-save-button')));
    await tester.pumpAndSettle();

    expect(manager.trackerRows.single['trackername'], 'Heroic Inspiration');
    expect(manager.trackerRows.single['type'], 'short');
    expect(manager.trackerRows.single['value'], 4);
    await tester.ensureVisible(find.text('Heroic Inspiration'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: _cardFor('Heroic Inspiration'),
        matching: find.text('Heroic Inspiration'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tracker-delete-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(manager.trackerRows, isEmpty);
    expect(find.byType(TrackerCard), findsNothing);
    expect(find.text('Heroic Inspiration'), findsNothing);
  });

  testWidgets('creates a tracker from the section add button', (tester) async {
    tester.view.physicalSize = const Size(800, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manager = _TrackerManager([]);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MainStatsPage(
            profileManager: manager,
            wikiParser: _FakeParser(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Add New Tracker'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add New Tracker'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Tracker'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('tracker-name-field')),
      'Ki Points',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tracker-save-button')));
    await tester.pumpAndSettle();

    expect(manager.trackerRows, hasLength(1));
    expect(manager.trackerRows.single['trackername'], 'Ki Points');
    expect(manager.trackerRows.single['value'], 0);
    expect(manager.trackerRows.single['max'], 0);
    expect(manager.trackerRows.single['type'], 'never');
    expect(find.byType(TrackerCard), findsOneWidget);
    expect(find.text('Ki Points'), findsOneWidget);
  });

  testWidgets('HP dialog validates input instead of crashing or falling back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final manager = _TrackerManager([]);
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MainStatsPage(
            profileManager: manager,
            wikiParser: _FakeParser(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit hit points'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a maximum HP of 0 or greater.'), findsOneWidget);
    expect(manager.stats[Defines.statMaxHP], 50);
    expect(tester.takeException(), isNull);

    await tester.enterText(fields.at(0), '60');
    await tester.enterText(fields.at(1), '70');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a value between 0 and maximum HP.'),
      findsOneWidget,
    );
    expect(manager.stats[Defines.statCurrentHP], 42);
    expect(tester.takeException(), isNull);

    await tester.enterText(fields.at(1), '55');
    await tester.enterText(fields.at(2), '5');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
    expect(manager.stats[Defines.statMaxHP], 60);
    expect(manager.stats[Defines.statCurrentHP], 55);
    expect(manager.stats[Defines.statTempHP], 5);
  });

  testWidgets('conditions and companions expose visible delete actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manager = _RemovableManager();
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MainStatsPage(
            profileManager: manager,
            wikiParser: _FakeParser(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final conditionDelete = find.byKey(const ValueKey('condition-delete-7'));
    await tester.ensureVisible(conditionDelete);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Delete Status Effect'), findsOneWidget);
    await tester.tap(conditionDelete);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(manager.conditionRemoved, isTrue);

    final companionMenu = find.byKey(const ValueKey('companion-menu-42'));
    await tester.ensureVisible(companionMenu);
    await tester.pumpAndSettle();
    await tester.tap(companionMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(manager.creatureRemoved, isTrue);
    expect(tester.takeException(), isNull);
  });
}
