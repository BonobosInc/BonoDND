import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/creator/character_draft.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/character_creator/character_creator.dart';

class _WizardParser extends WikiParser {
  @override
  Future<List<RaceData>> get races async => [
    RaceData(
      name: 'Dragonborn',
      size: 'M',
      speed: 30,
      ability: 'Str 2, Cha 1',
      proficiency: '',
      spellAbility: '',
      traits: const [],
    ),
  ];

  @override
  Future<List<ClassData>> get classes async => [
    ClassData(
      name: 'Fighter',
      hd: '10',
      proficiency: 'Strength, Constitution, Athletics, Perception',
      spellAbility: '',
      numSkills: '2',
      autolevels: [Autolevel(level: '1')],
    ),
  ];

  @override
  Future<List<BackgroundData>> get backgrounds async => [
    BackgroundData(
      name: 'Soldier',
      proficiency: 'Athletics, Intimidation',
      traits: const [],
    ),
  ];

  @override
  Future<List<FeatData>> get feats async => [
    FeatData(name: 'Alert', text: 'Narrative benefit.'),
  ];

  @override
  Future<List<SpellData>> get spells async => const [];

  @override
  Future<List<ItemData>> get items async => [
    ItemData(
      name: 'Longsword',
      type: 'M',
      weight: '3',
      value: '15',
      text: 'Sword',
    ),
  ];
}

class _WizardManager extends ProfileManager {
  @override
  Future<int> createCharacterFromRequest(
    CharacterCreationRequest request,
  ) async {
    return 42;
  }
}

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: locale,
    builder: textScale == 1.0
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child ?? const SizedBox.shrink(),
          ),
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: ThemeMode.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

void main() {
  testWidgets('wizard starts clean, validates names and advances to origin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final manager = _WizardManager();
    manager.profiles.add(Character(id: 1, name: 'Existing Hero'));
    await tester.pumpWidget(
      _app(
        CharacterCreatorPage(
          wikiParser: _WizardParser(),
          profileManager: manager,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Identity'), findsOneWidget);
    expect(find.text('Step 1 of 8'), findsOneWidget);
    expect(find.text('Please enter a character name'), findsNothing);

    // Empty name is rejected.
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a character name'), findsWidgets);
    expect(find.text('Origin'), findsNothing);

    // Duplicate name is rejected case-insensitively.
    await tester.enterText(
      find.byKey(const ValueKey('creator-name-field')),
      '  existing HERO ',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();
    expect(
      find.text('A character with this name already exists.'),
      findsWidgets,
    );
    expect(find.text('Origin'), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('creator-name-field')),
      'Widget Hero',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Origin'), findsOneWidget);
    expect(find.text('Step 2 of 8'), findsOneWidget);
    expect(find.text('Choose Species'), findsWidgets);
  });

  testWidgets(
    'standard array dropdown swaps scores instead of disabling used values',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          CharacterCreatorPage(
            wikiParser: _WizardParser(),
            profileManager: _WizardManager(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('creator-name-field')),
        'Swap Hero',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('creator-continue')));
      await tester.pumpAndSettle();

      Future<void> pickOrigin(String cardKey, String entryName) async {
        await tester.tap(find.byKey(ValueKey(cardKey)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(entryName).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select').last);
        await tester.pumpAndSettle();
      }

      await pickOrigin('creator-race-card', 'Dragonborn');
      await pickOrigin('creator-class-card', 'Fighter');
      await pickOrigin('creator-background-card', 'Soldier');

      await tester.tap(find.byKey(const ValueKey('creator-continue')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('creator-continue')));
      await tester.pumpAndSettle();
      expect(find.text('Ability Scores'), findsOneWidget);

      // All six standard values are in use; choosing 13 for CHA must swap CON.
      await tester.tap(find.byKey(const ValueKey('ability-standard-CHA-8')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('13').hitTestable().last);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('ability-standard-CHA-13')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('ability-standard-DEX-8')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('ability-standard-DEX-13')),
        findsNothing,
      );
      expect(find.text('CHA set to 13. DEX now has 8.'), findsOneWidget);
    },
  );

  testWidgets(
    'level selector follows class and origin validation is specific',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          CharacterCreatorPage(
            wikiParser: _WizardParser(),
            profileManager: _WizardManager(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('creator-level-dropdown-1')),
        findsNothing,
      );
      await tester.enterText(
        find.byKey(const ValueKey('creator-name-field')),
        'Origin Hero',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('creator-continue')));
      await tester.pumpAndSettle();

      expect(
        find.text('Choose a class first to set your level.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('creator-continue')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a species.'), findsWidgets);

      Future<void> pickOrigin(String cardKey, String entryName) async {
        await tester.tap(find.byKey(ValueKey(cardKey)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(entryName).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select').last);
        await tester.pumpAndSettle();
      }

      await pickOrigin('creator-class-card', 'Fighter');
      expect(
        find.byKey(const ValueKey('creator-level-dropdown-1')),
        findsOneWidget,
      );
      expect(
        find.text('Some 2014 source books call species "race".'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('exit control confirms discard at later steps', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CharacterCreatorPage(
                      wikiParser: _WizardParser(),
                      profileManager: _WizardManager(),
                    ),
                  ),
                ),
                child: const Text('Open Creator'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Creator'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('creator-name-field')),
      'Exit Hero',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('creator-exit')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('creator-exit')));
    await tester.pumpAndSettle();
    expect(find.text('Exit Character Creator'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('creator-exit-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Open Creator'), findsOneWidget);
    expect(find.byType(CharacterCreatorPage), findsNothing);
  });

  testWidgets('manual checklist exposes checkbox semantics', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        CharacterCreatorPage(
          wikiParser: _WizardParser(),
          profileManager: _WizardManager(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('creator-name-field')),
      'Checklist Hero',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();

    Future<void> pickOrigin(String cardKey, String entryName) async {
      await tester.tap(find.byKey(ValueKey(cardKey)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entryName).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select').last);
      await tester.pumpAndSettle();
    }

    await pickOrigin('creator-race-card', 'Dragonborn');
    await pickOrigin('creator-class-card', 'Fighter');
    await pickOrigin('creator-background-card', 'Soldier');
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('creator-pick-feat')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alert').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select').last);
    await tester.pumpAndSettle();

    final check = find.byKey(const ValueKey('manual-check-feat:Alert:'));
    await tester.ensureVisible(check);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(check),
      isSemantics(isChecked: false, label: 'Alert'),
    );
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(check),
      isSemantics(isChecked: true, label: 'Alert'),
    );
  });

  testWidgets('wizard fits compact screens without overflow', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        CharacterCreatorPage(
          wikiParser: _WizardParser(),
          profileManager: _WizardManager(),
        ),
        locale: const Locale('de'),
        textScale: 1.3,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Identität'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('German ability method dropdown fits compact width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        CharacterCreatorPage(
          wikiParser: _WizardParser(),
          profileManager: _WizardManager(),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('creator-name-field')),
      'Komfort Held',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();

    Future<void> pickOrigin(String cardKey, String entryName) async {
      await tester.tap(find.byKey(ValueKey(cardKey)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entryName).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Auswählen').last);
      await tester.pumpAndSettle();
    }

    await pickOrigin('creator-race-card', 'Dragonborn');
    await pickOrigin('creator-class-card', 'Fighter');
    await pickOrigin('creator-background-card', 'Soldier');
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('creator-continue')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('ability-method-standard')),
      findsOneWidget,
    );
    expect(find.text('Standardwerte'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('ability-method-standard')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4d6 würfeln, niedrigsten verwerfen').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ability-method-rolled')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
