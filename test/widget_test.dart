import 'dart:async';

import 'package:animations/animations.dart' show SharedAxisTransition;
import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3ELoadingIndicator;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/main.dart' show isDarkMode;
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/character/stats_view.dart';
import 'package:dnd/views/character/mainstats_view.dart';
import 'package:dnd/views/appstatus.dart';
import 'package:dnd/views/character_profile_view.dart';
import 'package:dnd/views/character_notes_view.dart';
import 'package:dnd/views/character_view.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/spell_view.dart';
import 'package:dnd/backup/restore/restore_service.dart';
import 'package:dnd/views/profile_home_screen.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

class _FakeProfileManager extends ProfileManager {
  _FakeProfileManager([List<Character>? profiles])
    : _profiles = profiles ?? <Character>[];

  final List<Character> _profiles;

  @override
  bool get isReadOnly => false;

  @override
  Future<void> initialize() async {}

  @override
  bool hasProfiles() => _profiles.isNotEmpty;

  @override
  List<Character> getProfiles() => _profiles;

  @override
  Future<void> selectProfile(Character profile) async {
    selectedProfile = profile.name;
    selectedID = profile.id;
  }

  @override
  Future<List<Map<String, dynamic>>> getStats() async => [
    {
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statCON: 12,
      Defines.statINT: 18,
      Defines.statWIS: 15,
      Defines.statCHA: 12,
      Defines.statProficiencyBonus: 2,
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
      Defines.statHitDiceFactor: '10',
      Defines.statSpellAttackBonus: 7,
      Defines.statSpellSaveDC: 15,
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getSavingThrows() async => [
    {
      Defines.saveStr: 1,
      Defines.saveDex: 0,
      Defines.saveCon: 0,
      Defines.saveInt: 0,
      Defines.saveWis: 1,
      Defines.saveCha: 0,
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getSkills() async => [];

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [];

  @override
  Future<List<Map<String, dynamic>>> getProficiencies() async => [];

  @override
  Future<List<Map<String, dynamic>>> getBagItems() async => [];

  @override
  Future<List<Map<String, dynamic>>> getItems() async => [];

  @override
  Future<List<Map<String, dynamic>>> getItemTypes() async => [
    {'ID': 1, 'type_name': 'Sonstige', 'is_default': 1},
  ];

  @override
  Future<List<Map<String, dynamic>>> getAllSpells() async => [
    {
      'ID': 1,
      'spellname': 'Fireball',
      'description': 'A bright streak flashes from your pointing finger.',
      'status': Defines.spellPrep,
      'level': 3,
      'reach': '150 feet',
      'duration': 'Instantaneous',
    },
    {
      'ID': 2,
      'spellname': 'Magic Missile',
      'description': 'You create three glowing darts of magical force.',
      'status': Defines.spellPrep,
      'level': 1,
      'reach': '120 feet',
      'duration': 'Instantaneous',
    },
    {
      'ID': 3,
      'spellname': 'Alarm',
      'description': 'You set an alarm against unwanted intrusion.',
      'status': Defines.spellPrep,
      'level': 1,
      'reach': '30 feet',
      'duration': '8 hours',
    },
    {
      'ID': 4,
      'spellname': 'Shield',
      'description': 'An invisible barrier of magical force appears.',
      'status': Defines.spellPrep,
      'level': 1,
      'reach': 'Self',
      'duration': '1 round',
    },
    {
      'ID': 5,
      'spellname': 'Detect Magic',
      'description': 'You sense the presence of magic within 30 feet.',
      'status': Defines.spellPrep,
      'level': 1,
      'reach': 'Self',
      'duration': 'Up to 10 minutes',
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getSpellSlots() async => [
    {'spellslot': Defines.slotOne, 'total': 4, 'spent': 1},
  ];

  @override
  Future<void> updateStats({
    required String field,
    required dynamic value,
  }) async {}
}

class _FakeBagManager extends _FakeProfileManager {
  final List<String> addedItems = [];

  @override
  Future<void> addItem({
    required String itemname,
    String? description,
    String? type,
    int? amount,
    int? attunement,
    String? weight,
    String? value,
  }) async {
    addedItems.add(itemname);
  }
}

class _FakeSpellManager extends _FakeProfileManager {
  _FakeSpellManager([super.profiles]);

  @override
  bool get listAllSpells => true;

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [
    {
      Defines.infoName: 'Aragorn',
      Defines.infoSpellcastingClass: 'Wizard',
      Defines.infoSpellcastingAbility: 'INT',
    },
  ];
}

class _CountingProfileManager extends _FakeProfileManager {
  _CountingProfileManager(super.profiles);

  int getStatsCalls = 0;

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [
    {
      Defines.infoName: 'Aragorn',
      Defines.infoSpellcastingClass: 'Wizard',
      Defines.infoSpellcastingAbility: 'INT',
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getStats() {
    getStatsCalls++;
    return super.getStats();
  }
}

class _FakeWikiParser extends WikiParser {
  @override
  Future<List<SpellData>> get spells async => [];

  @override
  Future<List<FeatData>> get feats async => [];

  @override
  Future<List<RaceData>> get races async => [];

  @override
  Future<List<ClassData>> get classes async => [];

  @override
  Future<List<BackgroundData>> get backgrounds async => [];

  @override
  Future<List<ItemData>> get items async => [];

  @override
  Future<List<Creature>> get creatures async => [];

  @override
  Future<Map<String, int>> getEntityCounts() async => {
    'classes': 0,
    'races': 0,
    'backgrounds': 0,
    'feats': 0,
    'spells': 0,
    'creatures': 0,
    'items': 0,
  };
}

class _NotesProfileManager extends _FakeProfileManager {
  _NotesProfileManager([super.profiles]);

  final Map<String, dynamic> info = {
    Defines.infoName: 'Aragorn',
    Defines.infoRace: 'Human',
    Defines.infoClass: 'Ranger',
    Defines.infoBackground: 'Folk Hero',
    Defines.infoOrigin: 'North',
    Defines.infoAge: '32',
    Defines.infoSex: 'Male',
    Defines.infoAlignment: 'Neutral Good',
    Defines.infoHeight: '6 ft',
    Defines.infoWeight: '180 lb',
    Defines.infoSize: 'Medium',
    Defines.infoEyeColour: 'Grey',
    Defines.infoHairColour: 'Dark',
    Defines.infoSkinColour: 'Tan',
    Defines.infoGod: 'Eru',
    Defines.infoAppearance: 'Weathered',
    Defines.infoPersonalityTraits: 'Stoic',
    Defines.infoIdeals: 'Freedom',
    Defines.infoBonds: 'Friends',
    Defines.infoFlaws: 'Stubborn',
    Defines.infoBackstory: 'Raised in the wilds',
  };

  final Map<String, dynamic> profs = {
    Defines.profArmor: 'Light Armor',
    Defines.profWeaponList: 'Simple Weapons',
    Defines.profTools: 'Herbalism Kit',
    Defines.profLanguages: 'Common, Elvish',
  };

  final List<CharacterNote> notes = [];
  final List<Map<String, dynamic>> feats = [];
  int _nextId = 1;

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [info];

  @override
  Future<List<Map<String, dynamic>>> getProficiencies() async => [profs];

  @override
  Future<void> updateProfileInfo({
    required String field,
    required dynamic value,
  }) async {
    info[field] = value;
  }

  @override
  Future<void> updateProficiencies({
    required String field,
    required dynamic value,
  }) async {
    profs[field] = value;
  }

  @override
  Future<List<Map<String, dynamic>>> getFeats() async => feats;

  @override
  Future<List<CharacterNote>> getNotes() async => List.of(notes);

  @override
  Future<CharacterNote?> getNote(int id) async {
    for (final note in notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  @override
  Future<int> addNote({
    required String title,
    required String content,
    String? category,
    bool pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) async {
    final now = DateTime.now().toUtc();
    final id = _nextId++;
    notes.add(
      CharacterNote(
        id: id,
        charId: 1,
        title: title,
        content: content,
        category: category,
        pinned: pinned,
        createdAt: (createdAt ?? now).toUtc(),
        updatedAt: (updatedAt ?? now).toUtc(),
      ),
    );
    return id;
  }

  @override
  Future<void> updateNote({
    required int id,
    required String title,
    required String content,
    String? category,
    DateTime? updatedAt,
  }) async {
    final index = notes.indexWhere((n) => n.id == id);
    if (index == -1) return;
    notes[index] = notes[index].copyWith(
      title: title,
      content: content,
      category: category,
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  @override
  Future<void> setNotePinned({required int id, required bool pinned}) async {
    final index = notes.indexWhere((n) => n.id == id);
    if (index == -1) return;
    notes[index] = notes[index].copyWith(pinned: pinned);
  }

  @override
  Future<void> deleteNote(int id) async {
    notes.removeWhere((n) => n.id == id);
  }
}

class _GuardedProbe extends StatefulWidget {
  final Future<void> Function() onGuard;

  const _GuardedProbe({required this.onGuard});

  @override
  State<_GuardedProbe> createState() => _GuardedProbeState();
}

class _GuardedProbeState extends State<_GuardedProbe> {
  bool _leaving = false;

  Future<void> _handleBack() async {
    if (_leaving) return;
    _leaving = true;
    await widget.onGuard();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack());
      },
      child: const Scaffold(body: Center(child: Text('Guarded probe'))),
    );
  }
}

class _ConditionProfileManager extends _FakeProfileManager {
  _ConditionProfileManager(super.profiles);

  final List<String> addedConditions = [];
  final List<String> updatedConditions = [];

  @override
  Future<List<Map<String, dynamic>>> getConditions() async => [];

  @override
  Future<void> addCondition({required String condition}) async {
    addedConditions.add(condition);
  }

  @override
  Future<void> updateCondition({
    required dynamic uuid,
    String? condition,
  }) async {
    updatedConditions.add(condition ?? '');
  }

  @override
  Future<void> removeCondition(int uuid) async {}
}

Widget _testApp(
  Widget home, {
  bool dark = true,
  double textScale = 1.0,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    navigatorObservers: [homeRouteObserver],
    builder: textScale == 1.0
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child ?? const SizedBox.shrink(),
          ),
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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

Future<void> _expandSpellLevels(WidgetTester tester) async {
  for (final level in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) {
    final header = find.byKey(ValueKey('spell-level-header-$level'));
    if (header.evaluate().isEmpty) continue;
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    await tester.tap(header);
    await tester.pumpAndSettle();
  }
  final pageScroll = find.byType(SingleChildScrollView);
  if (pageScroll.evaluate().isNotEmpty) {
    await tester.drag(pageScroll.first, const Offset(0, 2000));
    await tester.pumpAndSettle();
  }
}

void main() {
  tearDown(() {
    isDarkMode.value = true;
    appUnits.value = UnitSystem.imperial;
  });

  group('Design system', () {
    test('dark and light palettes expose the D&D token values', () {
      expect(DndPalette.dark.background, const Color(0xFF151719));
      expect(DndPalette.dark.surface, const Color(0xFF202429));
      expect(DndPalette.dark.card, const Color(0xFF292D32));
      expect(DndPalette.dark.gold, const Color(0xFFC5A45B));
      expect(DndPalette.dark.bronze, const Color(0xFF987442));
      expect(DndPalette.dark.textPrimary, const Color(0xFFF0E8D8));
      expect(DndPalette.dark.textSecondary, const Color(0xFFB6AD9D));

      expect(DndPalette.light.isDark, isFalse);
      expect(DndPalette.light.background, const Color(0xFFF4EEE2));
      expect(DndPalette.light.textPrimary, const Color(0xFF2A2420));
      expect(DndPalette.dark, isNot(equals(DndPalette.light)));
    });

    test('themes use Cinzel for headings and Inter for UI text', () {
      final dark = DndTheme.dark();
      final light = DndTheme.light();

      expect(dark.brightness, Brightness.dark);
      expect(light.brightness, Brightness.light);
      expect(dark.textTheme.headlineMedium?.fontFamily, 'Cinzel');
      expect(dark.textTheme.titleLarge?.fontFamily, 'Cinzel');
      expect(dark.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(light.textTheme.headlineMedium?.fontFamily, 'Cinzel');
      expect(light.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(dark.textTheme.bodyMedium?.color, DndPalette.dark.textPrimary);
      expect(
        dark.scaffoldBackgroundColor,
        DndPalette.dark.background,
        reason: 'Routes paint an opaque themed surface during transitions',
      );
      expect(
        dark.pageTransitionsTheme.builders[TargetPlatform.windows],
        isNotNull,
      );
      expect(
        light.pageTransitionsTheme.builders[TargetPlatform.android],
        isNotNull,
      );
      expect(dark.pageTransitionsTheme.builders[TargetPlatform.iOS], isNotNull);
      expect(dark.splashFactory, NoSplash.splashFactory);
      expect(light.splashFactory, NoSplash.splashFactory);
    });

    testWidgets(
      'page transitions use Material 3 shared axis horizontal motion',
      (tester) async {
        final navigatorKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigatorKey,
            theme: DndTheme.dark(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const Scaffold(
                            body: Center(child: Text('Second page')),
                          ),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(find.byType(SharedAxisTransition), findsWidgets);
        expect(find.byType(FadeTransition), findsWidgets);
        expect(find.byType(SlideTransition), findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('Second page'), findsOneWidget);

        navigatorKey.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 90));
        expect(find.byType(SharedAxisTransition), findsWidgets);
        expect(find.byType(FadeTransition), findsWidgets);
        await tester.pumpAndSettle();
        expect(find.text('Second page'), findsNothing);
        expect(find.text('Open'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('primary button scales down while pressed and rests after', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          Scaffold(
            body: Center(
              child: DndPrimaryButton(label: 'Press me', onPressed: () {}),
            ),
          ),
        ),
      );

      double currentScale() {
        final scale = tester.widget<AnimatedScale>(
          find
              .ancestor(
                of: find.text('Press me'),
                matching: find.byType(AnimatedScale),
              )
              .first,
        );
        return scale.scale;
      }

      expect(currentScale(), 1.0);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Press me')),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(currentScale(), closeTo(0.97, 0.001));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 150));
      expect(currentScale(), 1.0);
    });

    testWidgets('shared circular loading indicator uses M3 expressive shape', (
      tester,
    ) async {
      final saveCompleter = Completer<void>();
      final saveController = DndSaveController();
      addTearDown(saveController.dispose);
      unawaited(saveController.save(() => saveCompleter.future));

      await tester.pumpWidget(
        _testApp(
          Scaffold(
            body: Column(
              children: [
                const DndCircularProgressIndicator(
                  size: DndSpinnerSize.compact,
                ),
                const DndCircularProgressIndicator(
                  size: DndSpinnerSize.medium,
                  color: Color(0xFF112233),
                ),
                const DndCircularProgressIndicator(size: DndSpinnerSize.large),
                DndPrimaryButton(
                  label: 'Busy',
                  isLoading: true,
                  onPressed: () {},
                ),
                DndAutoSaveIndicator(controller: saveController),
                const DndCircularProgressIndicator(color: Color(0xFF445566)),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final indicators = tester
          .widgetList<M3ELoadingIndicator>(find.byType(M3ELoadingIndicator))
          .toList();
      expect(indicators, hasLength(6));
      expect(indicators[0].size, 24);
      expect(indicators[0].color, DndPalette.dark.gold);
      expect(indicators[1].size, 32);
      expect(indicators[1].color, const Color(0xFF112233));
      expect(indicators[2].size, 48);
      expect(indicators[2].color, DndPalette.dark.gold);
      expect(indicators[3].size, 24);
      expect(indicators[3].color, DndPalette.dark.onGold);
      expect(indicators[4].size, 24);
      expect(indicators[4].color, DndPalette.dark.textSecondary);
      expect(indicators[5].size, 32);
      expect(indicators[5].color, const Color(0xFF445566));

      saveCompleter.complete();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('shared fantasy components render without exceptions', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DndSectionHeader(
                      title: 'Section',
                      subtitle: 'Subtitle',
                      iconAsset: DndIcons.book,
                    ),
                    const SizedBox(height: 12),
                    DndCard(
                      onTap: () {},
                      child: Row(
                        children: const [
                          DndIcon(DndIcons.d20, size: 24),
                          SizedBox(width: 8),
                          Text('Card content'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const DndBadge(label: 'Level 5', iconAsset: DndIcons.star),
                    const SizedBox(height: 12),
                    DndPrimaryButton(label: 'Primary', onPressed: () {}),
                    const SizedBox(height: 8),
                    DndSecondaryButton(label: 'Secondary', onPressed: () {}),
                    const SizedBox(height: 12),
                    const DndOrnament(),
                    const SizedBox(height: 12),
                    const DndEmptyState(
                      iconAsset: DndIcons.adventureBook,
                      title: 'Empty',
                      message: 'Nothing here yet.',
                    ),
                    const DndLoadingState(message: 'Loading...'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Section'), findsOneWidget);
      expect(find.text('Card content'), findsOneWidget);
      expect(find.text('Level 5'), findsOneWidget);
      expect(find.text('Primary'), findsOneWidget);
      expect(find.text('Secondary'), findsOneWidget);
      expect(find.text('Empty'), findsOneWidget);
      expect(find.text('Loading...'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Home screen', () {
    testWidgets('restore feedback banner persists until dismissed', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: _FakeWikiParser(),
            profileManager: _FakeProfileManager(),
            restoreFeedback: RestoreFeedback(
              status: RestoreFeedbackStatus.success,
              atUtc: DateTime.utc(2026, 12, 28),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('restore-feedback-banner')),
        findsOneWidget,
      );
      expect(find.text('Backup restored'), findsOneWidget);

      await tester.pump(const Duration(seconds: 8));
      expect(
        find.byKey(const ValueKey('restore-feedback-banner')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('restore-feedback-dismiss')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('restore-feedback-banner')),
        findsNothing,
      );
    });

    testWidgets('restore failure banner offers opening Backups', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: _FakeWikiParser(),
            profileManager: _FakeProfileManager(),
            restoreFeedback: RestoreFeedback(
              status: RestoreFeedbackStatus.failure,
              atUtc: DateTime.utc(2026, 12, 28),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Restore failed. Your current data is unchanged.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('restore-feedback-open-backups')),
        findsOneWidget,
      );
    });

    testWidgets('renders the empty state and primary actions', (tester) async {
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: WikiParser(),
            profileManager: _FakeProfileManager(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BonoDND'), findsOneWidget);
      expect(find.text('Hall of Heroes'), findsOneWidget);
      expect(find.text('No character found'), findsOneWidget);
      expect(find.text('Create New Character'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty compendium keeps creator visible with import path', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: _FakeWikiParser(),
            profileManager: _FakeProfileManager(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Create New Character'));
      await tester.pumpAndSettle();

      expect(find.text('Character Creator'), findsOneWidget);
      expect(
        find.text(
          'Guided creation needs classes, species and backgrounds in the Compendium. Import a compendium to enable it.',
        ),
        findsOneWidget,
      );
      expect(find.text('Import Wiki'), findsOneWidget);
      expect(find.text('Blank Character'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-card-1')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('lists characters and filters them via search', (tester) async {
      final manager = _FakeProfileManager([
        Character(id: 1, name: 'Aragorn'),
        Character(id: 2, name: 'Boromir'),
        Character(id: 3, name: 'Celeborn'),
        Character(id: 4, name: 'Denethor'),
      ]);
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(wikiParser: WikiParser(), profileManager: manager),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aragorn'), findsOneWidget);
      expect(find.text('Denethor'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Characters')).dy,
        lessThan(tester.getTopLeft(find.text('Quick Actions')).dy),
        reason: 'Characters should be the primary content below the hero',
      );

      await tester.enterText(find.byType(TextField), 'boro');
      await tester.pump();

      expect(find.text('Boromir'), findsOneWidget);
      expect(find.text('Aragorn'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('search empty state offers a working clear action', (
      tester,
    ) async {
      final manager = _FakeProfileManager([
        Character(id: 1, name: 'Aragorn'),
        Character(id: 2, name: 'Boromir'),
        Character(id: 3, name: 'Celeborn'),
        Character(id: 4, name: 'Denethor'),
      ]);
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(wikiParser: WikiParser(), profileManager: manager),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No character found'), findsOneWidget);
      expect(find.text('Try a different search term.'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);

      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Aragorn'), findsOneWidget);
      expect(find.text('Denethor'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('overflow menu keeps only App Status and Clear Database', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: WikiParser(),
            profileManager: _FakeProfileManager([
              Character(id: 1, name: 'Aragorn'),
            ]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byTooltip('More actions'),
        ),
      );
      await tester.pumpAndSettle();

      final menuItems = find.byType(PopupMenuItem<String>);
      expect(menuItems, findsNWidgets(2));
      expect(
        find.descendant(of: menuItems, matching: find.text('App Status')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: menuItems, matching: find.text('Clear Database')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: menuItems,
          matching: find.text('Import Character from File'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: menuItems, matching: find.text('Settings')),
        findsNothing,
      );
      expect(
        find.descendant(of: menuItems, matching: find.text('Session')),
        findsNothing,
      );
      expect(
        find.descendant(of: menuItems, matching: find.text('BonoDND')),
        findsNothing,
      );

      await tester.tap(
        find.descendant(of: menuItems, matching: find.text('App Status')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusDialog), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Android double-back shows hint and exits on second press', (
      tester,
    ) async {
      var exits = 0;
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: _FakeWikiParser(),
            profileManager: _FakeProfileManager(),
            isAndroid: true,
            onExitApp: () => exits++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Press back again to exit'), findsOneWidget);
      expect(exits, 0);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(exits, 1);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Android double-back resets after the two-second window', (
      tester,
    ) async {
      var exits = 0;
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: _FakeWikiParser(),
            profileManager: _FakeProfileManager(),
            isAndroid: true,
            onExitApp: () => exits++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Press back again to exit'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(exits, 0);
      expect(find.text('Press back again to exit'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });

    testWidgets('Android double-back resets after visiting another route', (
      tester,
    ) async {
      var exits = 0;
      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: _FakeWikiParser(),
            profileManager: _FakeProfileManager([
              Character(id: 1, name: 'Aragorn'),
            ]),
            isAndroid: true,
            onExitApp: () => exits++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Press back again to exit'), findsOneWidget);

      await tester.ensureVisible(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(exits, 0);
      expect(find.text('Press back again to exit'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    });

    test('findProfileForClient guards empty profiles and matches by name', () {
      expect(findProfileForClient([], 'Aragorn'), isNull);
      final profiles = [
        Character(id: 1, name: 'Aragorn'),
        Character(id: 2, name: 'Boromir'),
      ];
      expect(findProfileForClient(profiles, 'Boromir')?.id, 2);
      expect(findProfileForClient(profiles, 'Unknown')?.id, 1);
    });

    testWidgets('stays overflow-free in a 400x700 compact window', (
      tester,
    ) async {
      final manager = _FakeProfileManager([
        Character(id: 1, name: 'Aragorn'),
        Character(id: 2, name: 'Boromir'),
      ]);
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(wikiParser: WikiParser(), profileManager: manager),
          dark: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hall of Heroes'), findsOneWidget);
      expect(find.text('Aragorn'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Character stats screen', () {
    testWidgets('renders abilities, saving throws and skills from data', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          Scaffold(body: StatsPage(profileManager: _FakeProfileManager())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Statistic'), findsOneWidget);
      expect(find.text('Strength'), findsWidgets);
      expect(find.text('Dexterity'), findsWidgets);
      expect(find.text('Saving Throws'), findsOneWidget);
      expect(find.text('Skills'), findsOneWidget);
      expect(find.text('16'), findsWidgets);
      expect(find.text('+3'), findsWidgets);
      expect(find.text('+5'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('Dialogs and settings', () {
    testWidgets('confirm dialog returns true on confirm and false on cancel', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        _testApp(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: DndPrimaryButton(
                  label: 'Open',
                  onPressed: () async {
                    result = await showDndConfirmDialog(
                      context,
                      title: 'Delete Character',
                      message: 'Are you sure?',
                      confirmLabel: 'Delete',
                      cancelLabel: 'Cancel',
                      destructive: true,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Character'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings screen toggles the persisted dark mode flag', (
      tester,
    ) async {
      await tester.pumpWidget(_testApp(const SettingsPage()));
      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Credits & Licenses'), findsOneWidget);
      expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);

      final switchFinder = find.byType(Switch);
      expect(tester.widget<Switch>(switchFinder).value, isTrue);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(isDarkMode.value, isFalse);
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      expect(tester.takeException(), isNull);
    });
  });

  group('UX improvements', () {
    testWidgets('last-played character is pinned first with a badge', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'last_profile_id': 2});
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: WikiParser(),
            profileManager: _FakeProfileManager([
              Character(id: 1, name: 'Aragorn'),
              Character(id: 2, name: 'Boromir'),
            ]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Last played'), findsOneWidget);
      final boromirX = tester.getTopLeft(find.text('Boromir')).dx;
      final aragornX = tester.getTopLeft(find.text('Aragorn')).dx;
      expect(boromirX, lessThan(aragornX));
      expect(tester.takeException(), isNull);
    });

    testWidgets('auto-save indicator shows saving, saved and error states', (
      tester,
    ) async {
      final controller = DndSaveController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _testApp(Scaffold(body: DndAutoSaveIndicator(controller: controller))),
      );

      final completer = Completer<void>();
      unawaited(controller.save(() => completer.future));
      await tester.pump();
      expect(find.text('Saving...'), findsOneWidget);

      completer.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Saved'), findsOneWidget);

      await controller.save(() async => throw Exception('db failed'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Could not save'), findsOneWidget);
    });

    testWidgets('spellbook search filters spells and shows clear control', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(
            profileManager: _FakeSpellManager(),
            wikiParser: WikiParser(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _expandSpellLevels(tester);

      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Magic Missile'), findsOneWidget);
      expect(find.textContaining('Used'), findsWidgets);

      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search spells...',
      );
      expect(searchField, findsOneWidget);
      await tester.enterText(searchField, 'fire');
      await tester.pump();

      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Magic Missile'), findsNothing);

      await tester.enterText(searchField, 'zzz');
      await tester.pump();
      expect(find.text('No results found'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bag item dialog validates required name and saves once', (
      tester,
    ) async {
      final manager = _FakeBagManager();
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_testApp(BagPage(profileManager: manager)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Item'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter an item name'), findsOneWidget);
      expect(manager.addedItems, isEmpty);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('item-name-field')),
          matching: find.byType(TextField),
        ),
        'Rope',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(manager.addedItems, ['Rope']);
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'home compact layout stays overflow-free at increased text scale',
      (tester) async {
        tester.view.physicalSize = const Size(400, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _testApp(
            ProfileHomeScreen(
              wikiParser: WikiParser(),
              profileManager: _FakeProfileManager([
                Character(id: 1, name: 'Aragorn'),
                Character(id: 2, name: 'Boromir'),
              ]),
            ),
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hall of Heroes'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Character bottom navigation', () {
    CharacterView characterView(_FakeProfileManager manager) => CharacterView(
      profileManager: manager,
      wikiParser: _FakeWikiParser(),
      profile: Character(id: 1, name: 'Aragorn'),
    );

    Finder navLabel(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    testWidgets('shows five destinations on compact phones and switches tabs', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeSpellManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .animationDuration,
        const Duration(milliseconds: 220),
      );
      expect(find.byType(Drawer), findsNothing);
      expect(find.byIcon(Icons.menu_rounded), findsNothing);
      const labels = ['Spells', 'Weapons', 'Character', 'Equipment', 'More'];
      for (final label in labels) {
        expect(navLabel(label), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('nav-character-medallion')),
        findsOneWidget,
      );
      final centers = labels
          .map((label) => tester.getCenter(navLabel(label)).dx)
          .toList();
      for (var i = 1; i < centers.length; i++) {
        expect(centers[i], greaterThan(centers[i - 1]));
      }
      expect(
        centers[2],
        moreOrLessEquals(
          tester.getCenter(find.byType(NavigationBar)).dx,
          epsilon: 1,
        ),
      );
      expect(
        tester.getSize(find.byType(NavigationBar)).width,
        lessThanOrEqualTo(360),
      );

      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      await _expandSpellLevels(tester);
      expect(find.text('Fireball'), findsOneWidget);

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('Character Profile'), findsOneWidget);
      expect(find.text('Compendium'), findsOneWidget);
      expect(find.text('Session'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('shows separate long and short rest app bar buttons', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeSpellManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      await tester.tap(navLabel('Character'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Rest'), findsNothing);
      expect(find.byTooltip('Long Rest'), findsOneWidget);
      expect(find.byTooltip('Short Rest'), findsOneWidget);
      expect(
        tester.getCenter(find.byTooltip('Long Rest')).dx,
        lessThan(tester.getCenter(find.byTooltip('Short Rest')).dx),
      );

      await tester.tap(find.byTooltip('Long Rest'));
      await tester.pumpAndSettle();
      expect(
        find.text('Are you sure you want to take a long rest?'),
        findsOneWidget,
      );
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Short Rest'));
      await tester.pumpAndSettle();
      expect(
        find.text('Are you sure you want to take a short rest?'),
        findsOneWidget,
      );
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('home button returns from character shell to home', (
      tester,
    ) async {
      final manager = _FakeSpellManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => characterView(manager)),
                  ),
                  child: const Text('Open Character'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Character'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('Open Character'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text('Open Character'));
      await tester.pumpAndSettle();
      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back to Home'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to Home'));
      await tester.pumpAndSettle();
      expect(find.text('Open Character'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('More opens settings with About card inside the tab shell', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          characterView(_FakeSpellManager([Character(id: 1, name: 'Aragorn')])),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('App Status'), findsNothing);
      expect(find.text('Share BonoDND'), findsOneWidget);
      expect(find.text('v4.16.1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses short German labels without overflowing', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          characterView(_FakeSpellManager([Character(id: 1, name: 'Aragorn')])),
          locale: const Locale('de'),
        ),
      );
      await tester.pumpAndSettle();

      for (final label in [
        'Charakter',
        'Zauber',
        'Waffen',
        'Ausrüstung',
        'Mehr',
      ]) {
        expect(navLabel(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('preserves tab state and refreshes Character on return', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _CountingProfileManager([
        Character(id: 1, name: 'Aragorn'),
      ]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byType(NavigationBar)).width,
        lessThanOrEqualTo(720),
      );

      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      final searchField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search spells...',
      );
      await tester.enterText(searchField, 'fire');
      await tester.pump();

      await tester.tap(navLabel('Equipment'));
      await tester.pumpAndSettle();
      expect(find.text('Currency'), findsOneWidget);

      final callsBeforeReturn = manager.getStatsCalls;
      await tester.tap(navLabel('Character'));
      await tester.pumpAndSettle();
      expect(manager.getStatsCalls, greaterThan(callsBeforeReturn));

      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      final TextField restored = tester.widget(searchField);
      expect(restored.controller?.text, 'fire');

      expect(tester.takeException(), isNull);
    });

    testWidgets('back pops tab stack, then returns to Character and Home', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeSpellManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => characterView(manager)),
                  ),
                  child: const Text('Open Character'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Character'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      await _expandSpellLevels(tester);

      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import Spells from Wiki'));
      await tester.pumpAndSettle();
      expect(find.text('Import spells'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Import spells'), findsNothing);
      expect(find.text('Spellbook'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Combat'), findsWidgets);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Open Character'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switching tabs returns each tab to its root screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeSpellManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      // Open the spell import picker on the Spells tab.
      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      await _expandSpellLevels(tester);
      expect(find.text('Fireball'), findsOneWidget);
      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import Spells from Wiki'));
      await tester.pumpAndSettle();
      expect(find.text('Import spells'), findsOneWidget);

      // Switching away resets the Spells tab to its root.
      await tester.tap(navLabel('Weapons'));
      await tester.pumpAndSettle();
      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      expect(find.text('Spellbook'), findsOneWidget);
      expect(find.text('Import spells'), findsNothing);

      // Tapping the active tab also resets its nested stack.
      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import Spells from Wiki'));
      await tester.pumpAndSettle();
      expect(find.text('Import spells'), findsOneWidget);
      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      expect(find.text('Spellbook'), findsOneWidget);
      expect(find.text('Import spells'), findsNothing);

      // Weapon import picker resets when switching tabs.
      await tester.tap(navLabel('Weapons'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Weapon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import Weapons from Wiki'));
      await tester.pumpAndSettle();
      expect(find.text('Import weapons'), findsOneWidget);
      await tester.tap(navLabel('Equipment'));
      await tester.pumpAndSettle();
      await tester.tap(navLabel('Weapons'));
      await tester.pumpAndSettle();
      expect(find.text('Import weapons'), findsNothing);
      expect(
        find.text('No weapons yet. Add a weapon to your arsenal.'),
        findsOneWidget,
      );

      // More-tab subpages also reset to the More root.
      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('Character Profile'), findsOneWidget);
      expect(find.text('Appearance'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switching tabs lets a guarded route finish saving', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeSpellManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();

      final navigator = Navigator.of(
        tester.element(find.text('Character Profile')),
      );
      final saveStarted = Completer<void>();
      final allowSave = Completer<void>();
      var saved = false;
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => _GuardedProbe(
              onGuard: () async {
                if (!saveStarted.isCompleted) saveStarted.complete();
                await allowSave.future;
                saved = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Guarded probe'), findsOneWidget);

      await tester.tap(navLabel('Spells'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await saveStarted.future;
      expect(saved, isFalse);

      allowSave.complete();
      await tester.pumpAndSettle();
      expect(saved, isTrue);

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('Character Profile'), findsOneWidget);
      expect(find.text('Guarded probe'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('More lists Notes after Character Profile and opens it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _NotesProfileManager([Character(id: 1, name: 'Aragorn')]);
      manager.notes.add(
        CharacterNote(
          id: 1,
          charId: 1,
          title: 'Session Notes',
          content: 'Met the ranger at the crossroads.',
          category: NoteCategories.general,
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
      );
      manager._nextId = 2;
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('Notes'), findsOneWidget);
      final profileTop = tester.getTopLeft(find.text('Character Profile'));
      final notesTop = tester.getTopLeft(find.text('Notes'));
      final diceTop = tester.getTopLeft(find.text('Dice & Roll History'));
      expect(profileTop.dy, lessThan(notesTop.dy));
      expect(notesTop.dy, lessThan(diceTop.dy));

      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      expect(find.byType(CharacterNotesPage), findsOneWidget);
      expect(find.text('Session Notes'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Character Profile'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Character profile and notes', () {
    Finder profileTab(String label) =>
        find.descendant(of: find.byType(TabBar), matching: find.text(label));

    Finder fieldByLabel(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );

    testWidgets('shows four tabs and saves profile fields', (tester) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _NotesProfileManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(
        _testApp(
          CharacterProfilePage(
            profileManager: manager,
            wikiParser: _FakeWikiParser(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Character Profile'), findsOneWidget);
      for (final label in [
        'Details',
        'Appearance',
        'Personality',
        'Biography',
      ]) {
        expect(profileTab(label), findsOneWidget);
      }
      expect(profileTab('Notes'), findsNothing);

      await tester.enterText(fieldByLabel('Origin'), 'South');
      await tester.pumpAndSettle();
      expect(manager.info[Defines.infoOrigin], 'South');

      await tester.tap(profileTab('Appearance'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldByLabel('Height'), '6 ft 2 in');
      await tester.pumpAndSettle();
      expect(manager.info[Defines.infoHeight], '6 ft 2 in');
      expect(find.textContaining('Describe your character'), findsOneWidget);

      await tester.tap(profileTab('Personality'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('What does your character stand for'),
        findsOneWidget,
      );

      await tester.tap(profileTab('Biography'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldByLabel('Biography'), 'New backstory');
      await tester.pumpAndSettle();
      expect(manager.info[Defines.infoBackstory], 'New backstory');

      expect(tester.takeException(), isNull);
    });

    testWidgets('creates, autosaves, pins and deletes a note', (tester) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _NotesProfileManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(
        _testApp(CharacterNotesPage(profileManager: manager)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No notes yet'), findsOneWidget);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('note-title-field')),
        'Session One',
      );
      await tester.enterText(
        find.byKey(const ValueKey('note-content-field')),
        'We met the innkeeper.',
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(manager.notes, hasLength(1));
      expect(manager.notes.first.title, 'Session One');
      expect(manager.notes.first.category, NoteCategories.general);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Session One'), findsOneWidget);
      expect(find.textContaining('We met the innkeeper.'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pin'));
      await tester.pumpAndSettle();
      expect(manager.notes.first.pinned, isTrue);

      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(manager.notes, isEmpty);
      expect(find.textContaining('No notes yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filters, searches, sorts and keeps untitled fallback', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _NotesProfileManager([Character(id: 1, name: 'Aragorn')]);
      manager.notes.addAll([
        CharacterNote(
          id: 1,
          charId: 1,
          title: 'Old Note',
          content: 'Old content',
          category: NoteCategories.general,
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
        CharacterNote(
          id: 2,
          charId: 1,
          title: 'Dragon Quest',
          content: 'Find the dragon',
          category: NoteCategories.quest,
          createdAt: DateTime.utc(2026, 1, 3),
          updatedAt: DateTime.utc(2026, 1, 3),
        ),
        CharacterNote(
          id: 3,
          charId: 1,
          title: 'Pinned Reminder',
          content: 'Remember the key',
          category: null,
          pinned: true,
          createdAt: DateTime.utc(2026, 1, 2),
          updatedAt: DateTime.utc(2026, 1, 2),
        ),
      ]);
      manager._nextId = 4;

      await tester.pumpWidget(
        _testApp(CharacterNotesPage(profileManager: manager)),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.text('Pinned Reminder')).dy,
        lessThan(tester.getTopLeft(find.text('Dragon Quest')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Dragon Quest')).dy,
        lessThan(tester.getTopLeft(find.text('Old Note')).dy),
      );

      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Search notes...',
        ),
        'dragon',
      );
      await tester.pumpAndSettle();
      expect(find.text('Dragon Quest'), findsOneWidget);
      expect(find.text('Old Note'), findsNothing);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilterChip, 'Quest'));
      await tester.pumpAndSettle();
      expect(find.text('Dragon Quest'), findsOneWidget);
      expect(find.text('Pinned Reminder'), findsNothing);
      final chipScroll = find
          .ancestor(
            of: find.widgetWithText(FilterChip, 'Quest'),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      await tester.drag(chipScroll, const Offset(-900, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'No category'));
      await tester.pumpAndSettle();
      expect(find.text('Pinned Reminder'), findsOneWidget);
      expect(find.text('Dragon Quest'), findsNothing);
      await tester.drag(chipScroll, const Offset(900, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'All'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.sort_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modified: oldest first'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Old Note')).dy,
        lessThan(tester.getTopLeft(find.text('Dragon Quest')).dy),
      );

      // Empty draft does not create anything and content-only note gets the fallback title.
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(manager.notes, hasLength(3));

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('note-content-field')),
        'Content without a title',
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(manager.notes, hasLength(4));
      expect(manager.notes.last.title, isEmpty);
      expect(find.text('Untitled Note'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Condition picker', () {
    testWidgets('uses an icon grid and saves the selected condition', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _ConditionProfileManager([
        Character(id: 1, name: 'Aragorn'),
      ]);
      await tester.pumpWidget(
        _testApp(
          MainStatsPage(profileManager: manager, wikiParser: _FakeWikiParser()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Add Condition'));
      await tester.pumpAndSettle();

      expect(find.byType(DndDropdownButtonFormField<String>), findsNothing);
      expect(find.text('Blinded'), findsOneWidget);
      expect(find.text('Sleep'), findsOneWidget);

      await tester.tap(find.text('Silenced'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(manager.addedConditions, ['Silenced']);
      expect(tester.takeException(), isNull);
    });
  });

  group('Wave 2 sheet polish', () {
    CharacterView characterView(_FakeProfileManager manager) => CharacterView(
      profileManager: manager,
      wikiParser: _FakeWikiParser(),
      profile: Character(id: 1, name: 'Aragorn'),
    );

    testWidgets('header avatar and editable values have clear edit cues', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeProfileManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      final avatar = find.byKey(const ValueKey('profile-avatar-edit'));
      expect(avatar, findsOneWidget);
      expect(tester.getSize(avatar), const Size(50, 50));
      expect(find.byTooltip('Edit profile image'), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsWidgets);
      expect(find.byTooltip('Edit Level'), findsOneWidget);
      expect(find.byTooltip('Edit XP'), findsOneWidget);
    });

    testWidgets('profile height and weight convert in metric', (tester) async {
      appUnits.value = UnitSystem.metric;
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _NotesProfileManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(
        _testApp(
          CharacterProfilePage(
            profileManager: manager,
            wikiParser: _FakeWikiParser(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('Appearance'),
        ),
      );
      await tester.pumpAndSettle();

      Finder fieldByLabel(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      expect(
        tester.widget<TextField>(fieldByLabel('Height')).controller?.text,
        '182.9 cm',
      );
      expect(
        tester.widget<TextField>(fieldByLabel('Weight')).controller?.text,
        '81.6 kg',
      );
      await tester.enterText(fieldByLabel('Weight'), '80');
      await tester.pumpAndSettle();
      expect(manager.info[Defines.infoWeight], '176.37');
      await tester.enterText(fieldByLabel('Height'), '180');
      await tester.pumpAndSettle();
      expect(manager.info[Defines.infoHeight], '180 cm');
    });

    testWidgets('level and XP dialogs warn about derived changes', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeProfileManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();
      // ignore: avoid_print

      await tester.tap(find.byTooltip('Edit Level'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Changing level resets XP to the minimum for that level (14000).',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Level 6 \u00b7 XP 14000'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Edit XP'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '100000');
      await tester.pumpAndSettle();
      expect(
        find.text('This XP total changes your level from 6 to 12.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('XP updated to 100000 (level 12)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('long and short rest show a completion summary', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _FakeProfileManager([Character(id: 1, name: 'Aragorn')]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Long Rest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Rest complete'), findsOneWidget);
      expect(
        find.text(
          'Hit points restored to 50. Hit dice: 5/5. Spell slots and 0 trackers restored.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Short Rest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('0 short-rest trackers restored.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
