import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/main.dart' show isDarkMode;
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/character/stats_view.dart';
import 'package:dnd/views/appstatus.dart';
import 'package:dnd/views/character_view.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/spell_view.dart';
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
      ];

  @override
  Future<List<Map<String, dynamic>>> getSpellSlots() async => [
        {'spellslot': Defines.slotOne, 'total': 4, 'spent': 1},
      ];

  @override
  Future<void> updateStats({required String field, required dynamic value}) async {}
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
}

Widget _testApp(
  Widget home, {
  bool dark = true,
  double textScale = 1.0,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    locale: locale,
    builder: textScale == 1.0
        ? null
        : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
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

void main() {
  tearDown(() {
    isDarkMode.value = true;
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
        Colors.transparent,
        reason: 'The app-level backdrop paints the page gradient',
      );
      expect(dark.splashFactory, NoSplash.splashFactory);
      expect(light.splashFactory, NoSplash.splashFactory);
    });

    testWidgets('primary button scales down while pressed and rests after',
        (tester) async {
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
      final gesture = await tester.startGesture(tester.getCenter(find.text('Press me')));
      await tester.pump(const Duration(milliseconds: 150));
      expect(currentScale(), closeTo(0.97, 0.001));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 150));
      expect(currentScale(), 1.0);
    });

    testWidgets('shared fantasy components render without exceptions',
        (tester) async {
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
                    const DndBadge(
                      label: 'Level 5',
                      iconAsset: DndIcons.star,
                    ),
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
          ProfileHomeScreen(
            wikiParser: WikiParser(),
            profileManager: manager,
          ),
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

    testWidgets('stays overflow-free in a 400x700 compact window',
        (tester) async {
      final manager = _FakeProfileManager([
        Character(id: 1, name: 'Aragorn'),
        Character(id: 2, name: 'Boromir'),
      ]);
      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          ProfileHomeScreen(
            wikiParser: WikiParser(),
            profileManager: manager,
          ),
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
    testWidgets('renders abilities, saving throws and skills from data',
        (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          Scaffold(
            body: StatsPage(profileManager: _FakeProfileManager()),
          ),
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
    testWidgets('confirm dialog returns true on confirm and false on cancel',
        (tester) async {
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

    testWidgets('settings screen toggles the persisted dark mode flag',
        (tester) async {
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
        _testApp(
          Scaffold(body: DndAutoSaveIndicator(controller: controller)),
        ),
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

      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter an item name'), findsOneWidget);
      expect(manager.addedItems, isEmpty);

      await tester.enterText(find.byType(TextFormField).first, 'Rope');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(manager.addedItems, ['Rope']);
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('home compact layout stays overflow-free at increased text scale', (
      tester,
    ) async {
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
    });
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

      final manager = _FakeSpellManager([
        Character(id: 1, name: 'Aragorn'),
      ]);
      await tester.pumpWidget(_testApp(characterView(manager)));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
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
        moreOrLessEquals(tester.getCenter(find.byType(NavigationBar)).dx, epsilon: 1),
      );
      expect(
        tester.getSize(find.byType(NavigationBar)).width,
        lessThanOrEqualTo(360),
      );

      await tester.tap(navLabel('Spells'));
      await tester.pumpAndSettle();
      expect(find.text('Fireball'), findsOneWidget);

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      expect(find.text('Notes'), findsOneWidget);
      expect(find.text('Wiki'), findsOneWidget);
      expect(find.text('Session'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('More opens settings with app status inside the tab shell', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          characterView(
            _FakeSpellManager([Character(id: 1, name: 'Aragorn')]),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(navLabel('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('App Status'), findsOneWidget);

      await tester.tap(find.text('App Status'));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusDialog), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(AppStatusDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses short German labels without overflowing', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          characterView(
            _FakeSpellManager([Character(id: 1, name: 'Aragorn')]),
          ),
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

      final manager = _FakeSpellManager([
        Character(id: 1, name: 'Aragorn'),
      ]);
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => characterView(manager),
                    ),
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
      expect(find.text('Fireball'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit Spells'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Spells'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Edit Spells'), findsNothing);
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
  });
}
