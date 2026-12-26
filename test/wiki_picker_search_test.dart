import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki/wiki_category_view.dart';
import 'package:dnd/views/wiki/wiki_navigation.dart';

class _SearchParser extends WikiParser {
  @override
  Future<List<ClassData>> get classes async => [
    ClassData(
      name: 'Wizard',
      hd: '6',
      proficiency: '',
      spellAbility: 'Intelligence',
      numSkills: '2',
      autolevels: [
        Autolevel(
          level: '1',
          features: [
            FeatureData(name: 'Spellcasting', description: 'Arcane scholar.'),
          ],
        ),
      ],
      id: 1,
    ),
    ClassData(
      name: 'Fighter',
      hd: '10',
      proficiency: '',
      spellAbility: '',
      numSkills: '2',
      autolevels: [
        Autolevel(
          level: '1',
          features: [
            FeatureData(
              name: 'Second Wind',
              description: 'Trained to resist spellcasting.',
            ),
          ],
        ),
      ],
      id: 2,
    ),
  ];

  @override
  Future<List<SpellData>> get spells async => [
    SpellData(
      name: 'Fireball',
      classes: const ['Wizard'],
      level: '3',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'A bright streak flashes from your pointing finger.',
      id: 10,
    ),
    SpellData(
      name: 'Cure Wounds',
      classes: const ['Cleric', 'Druid'],
      level: '1',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: 'Touch',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'A creature you touch regains hit points.',
      id: 11,
    ),
  ];
}

Widget _app(Widget home) => MaterialApp(
  theme: DndTheme.light(),
  darkTheme: DndTheme.dark(),
  themeMode: ThemeMode.dark,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  testWidgets(
    'picker search prioritizes names and metadata, with description fallback',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final parser = _SearchParser();
      final catalog = WikiCatalog(parser);
      final userState = WikiUserState();
      final picker = WikiPickerSession(
        mode: WikiPickerMode.single,
        category: WikiCategory.classes,
      );
      addTearDown(() {
        picker.dispose();
        catalog.dispose();
        userState.dispose();
      });
      await tester.pumpWidget(
        _app(
          WikiCategoryPage(
            category: WikiCategory.classes,
            catalog: catalog,
            userState: userState,
            callbacks: WikiEntryCallbacks(catalog: catalog, picker: picker),
            pickerTitle: 'Choose Class',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Wizard'), findsOneWidget);
      expect(find.text('Fighter'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Wizard');
      await tester.pumpAndSettle();
      // The search field itself also contains the query text.
      expect(find.text('Wizard'), findsWidgets);
      expect(find.text('Fighter'), findsNothing);

      // Prefix/partial name.
      await tester.enterText(find.byType(TextField), 'figh');
      await tester.pumpAndSettle();
      expect(find.text('Fighter'), findsOneWidget);
      expect(find.text('Wizard'), findsNothing);

      // Description-only query falls back with a hint.
      await tester.enterText(find.byType(TextField), 'resist');
      await tester.pumpAndSettle();
      expect(find.text('Fighter'), findsOneWidget);
      expect(find.text('Wizard'), findsNothing);
      expect(
        find.text('No name matches — showing description matches'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(find.text('Wizard'), findsOneWidget);
      expect(find.text('Fighter'), findsOneWidget);
      expect(find.textContaining('No name matches'), findsNothing);
    },
  );

  testWidgets('picker metadata matches class lists for spells', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _SearchParser();
    final catalog = WikiCatalog(parser);
    final userState = WikiUserState();
    final picker = WikiPickerSession(
      mode: WikiPickerMode.multi,
      category: WikiCategory.spells,
    );
    addTearDown(() {
      picker.dispose();
      catalog.dispose();
      userState.dispose();
    });
    await tester.pumpWidget(
      _app(
        WikiCategoryPage(
          category: WikiCategory.spells,
          catalog: catalog,
          userState: userState,
          callbacks: WikiEntryCallbacks(catalog: catalog, picker: picker),
          pickerTitle: 'Choose Spells',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'wizard');
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsOneWidget);
    expect(find.text('Cure Wounds'), findsNothing);
    expect(find.textContaining('No name matches'), findsNothing);

    // Multiple query terms can span name and metadata in any order.
    await tester.enterText(find.byType(TextField), 'fire wiz');
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsOneWidget);
    expect(find.text('Cure Wounds'), findsNothing);

    // Leading/trailing whitespace and mixed case are ignored.
    await tester.enterText(find.byType(TextField), '  WIZARD  ');
    await tester.pumpAndSettle();
    expect(find.text('Fireball'), findsOneWidget);
    expect(find.text('Cure Wounds'), findsNothing);
  });

  testWidgets('general Compendium browsing keeps full-text search', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _SearchParser();
    final catalog = WikiCatalog(parser);
    final userState = WikiUserState();
    addTearDown(() {
      catalog.dispose();
      userState.dispose();
    });
    await tester.pumpWidget(
      _app(
        WikiCategoryPage(
          category: WikiCategory.classes,
          catalog: catalog,
          userState: userState,
          callbacks: WikiEntryCallbacks(catalog: catalog),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'resist');
    await tester.pumpAndSettle();
    expect(find.text('Fighter'), findsOneWidget);
    expect(find.text('Wizard'), findsNothing);
    expect(find.textContaining('showing description matches'), findsNothing);
  });

  testWidgets('picker selection shows a selected badge with a large target', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _SearchParser();
    final catalog = WikiCatalog(parser);
    final userState = WikiUserState();
    final picker = WikiPickerSession(
      mode: WikiPickerMode.multi,
      category: WikiCategory.spells,
    );
    addTearDown(() {
      picker.dispose();
      catalog.dispose();
      userState.dispose();
    });
    await tester.pumpWidget(
      _app(
        WikiCategoryPage(
          category: WikiCategory.spells,
          catalog: catalog,
          userState: userState,
          callbacks: WikiEntryCallbacks(catalog: catalog, picker: picker),
          pickerTitle: 'Choose Spells',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final checkbox = find.byType(Checkbox).first;
    expect(tester.getSize(checkbox).width, greaterThanOrEqualTo(44));
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(find.text('Selected'), findsOneWidget);
    expect(picker.selectedCount, 1);
  });
}
