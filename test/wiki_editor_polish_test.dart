import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki/wiki_editor/background_editor_view.dart'
    hide TraitEditDialog;
import 'package:dnd/views/wiki/wiki_editor/class_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/creature_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/feat_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/item_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/race_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/spell_editor_view.dart';
import 'package:dnd/widgets/dnd_components.dart';

Widget _host(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: DndTheme.light(),
    home: child,
  );
}

SpellData _spell() => SpellData(
  name: 'Test Blast',
  classes: const ['Wizard'],
  level: '3',
  school: 'Evocation',
  ritual: 'NO',
  time: '1 action',
  range: '60 feet',
  components: 'V, S',
  duration: 'Instantaneous',
  text: 'Boom.',
);

void main() {
  testWidgets('spell editor normalizes school and stores canonical ritual', (
    tester,
  ) async {
    SpellData? saved;
    await tester.pumpWidget(
      _host(
        AddSpellPage(
          existingSpell: _spell(),
          onSave: (value) async => saved = value,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Spell'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('wiki-spell-ritual-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.school, 'V');
    expect(saved!.ritual, 'YES');
  });

  testWidgets('spell editor validates name and school before saving', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AddSpellPage(onSave: (_) async {}),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a spell name'), findsOneWidget);
    expect(find.text('Choose a school.'), findsOneWidget);
    expect(find.byType(AddSpellPage), findsOneWidget);
  });

  testWidgets('wiki editors show busy state and surface save failures', (
    tester,
  ) async {
    final completer = Completer<void>();
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AddSpellPage(
                      existingSpell: _spell(),
                      onSave: (_) => completer.future,
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Spell'), findsOneWidget);
    await tester.tap(find.byTooltip('Save'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    completer.completeError(StateError('save failed'));
    await tester.pumpAndSettle();
    expect(find.byType(AddSpellPage), findsOneWidget);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('editors use edit titles and validate required names', (
    tester,
  ) async {
    Future<void> expectTitle(Widget page, String title) async {
      await tester.pumpWidget(_host(page));
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets);
    }

    await expectTitle(
      AddRacePage(
        existingRace: RaceData(
          name: 'Elf',
          size: 'M',
          speed: 30,
          ability: '',
          proficiency: '',
          spellAbility: '',
          traits: const [],
        ),
        onSave: (_) async {},
      ),
      'Edit Species',
    );
    await expectTitle(
      AddBackgroundPage(
        existingBackground: BackgroundData(
          name: 'Sage',
          proficiency: '',
          traits: const [],
        ),
        onSave: (_) async {},
      ),
      'Edit Background',
    );
    await expectTitle(
      AddClassPage(
        existingClass: ClassData(
          name: 'Magus',
          hd: '6',
          proficiency: '',
          spellAbility: '',
          numSkills: '',
          autolevels: const [],
        ),
        onSave: (_) async {},
      ),
      'Edit Class',
    );
    await expectTitle(
      AddCreaturePage(
        existingCreature: Creature(name: 'Goblin'),
        onSave: (_) async {},
      ),
      'Edit Monster/NPC',
    );
    await expectTitle(
      AddFeatPage(
        existingFeat: FeatData(name: 'Alert', text: 'Benefit.'),
        onSave: (_) async {},
      ),
      'Edit Feat',
    );
    await expectTitle(
      AddItemPage(
        existingItem: ItemData(
          name: 'Rope',
          type: 'G',
          weight: '5',
          value: '1',
          text: 'Hemp rope.',
        ),
        onSave: (_) async {},
      ),
      'Edit Item',
    );

    await tester.pumpWidget(
      _host(
        AddItemPage(
          key: UniqueKey(),
          onSave: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter an item name'), findsOneWidget);
    expect(find.byType(AddItemPage), findsOneWidget);
  });

  testWidgets('trait dialog validates fields instead of silently refusing save', (
    tester,
  ) async {
    FeatureData? result;
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await showDndDialog<FeatureData>(
                    context: context,
                    builder: (_) => const TraitEditDialog(),
                  );
                },
                child: const Text('Open Trait'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Trait'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a name.'), findsOneWidget);
    expect(find.text('Please enter a description.'), findsOneWidget);
    expect(find.byType(TraitEditDialog), findsOneWidget);

    final fields = find.descendant(
      of: find.byType(TraitEditDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Darkvision');
    await tester.enterText(fields.at(1), 'See in the dark.');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.name, 'Darkvision');
    expect(result!.description, 'See in the dark.');
  });
}
