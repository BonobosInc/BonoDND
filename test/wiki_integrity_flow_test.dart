import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki/classes_view.dart';
import 'package:dnd/views/wiki/items_view.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';
import 'package:dnd/views/wiki/wiki_navigation.dart';

Widget _host(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: DndTheme.light(),
    home: child,
  );
}

ClassData _classWithFeature(String featureName) {
  return ClassData(
    name: 'Magus',
    hd: '6',
    proficiency: 'Int, Wis',
    spellAbility: 'INT',
    numSkills: '2',
    autolevels: [
      Autolevel(
        level: '1',
        features: [FeatureData(name: featureName, description: 'Effect.')],
        slots: Slots(slots: List.filled(10, 0)),
      ),
    ],
  );
}

ItemData _item(String name) {
  return ItemData(
    name: name,
    type: 'M',
    weight: '3',
    value: '15',
    text: 'A blade.',
    dmg1: '1d8',
  );
}

void main() {
  testWidgets('class detail refreshes features when the version changes', (
    tester,
  ) async {
    final v1 = _classWithFeature('Alpha Feature');
    final v2 = _classWithFeature('Beta Feature');

    Widget page(ClassData data) {
      return _host(
        WikiDetailScope(
          category: WikiCategory.classes,
          entry: data,
          catalog: null,
          userState: null,
          onOpenEntry: (_, _) {},
          onSwitchEntry: (_) {},
          child: ClassDetailPage(classData: data),
        ),
      );
    }

    await tester.pumpWidget(page(v1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Alpha Feature'), findsWidgets);
    expect(find.textContaining('Beta Feature'), findsNothing);

    await tester.pumpWidget(page(v2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Beta Feature'), findsWidgets);
    expect(find.textContaining('Alpha Feature'), findsNothing);
  });

  testWidgets('editing keeps the detail page open and applies saved data', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        buildWikiDetailPage(
          _item('Old Sword'),
          category: WikiCategory.items,
          callbacks: WikiEntryCallbacks(
            onEdit: (entry) async => _item('Updated Sword'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Old Sword'), findsWidgets);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.text('Updated Sword'), findsWidgets);
    expect(find.text('Old Sword'), findsNothing);
  });

  testWidgets('cancelling an edit returns to the unchanged detail page', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        buildWikiDetailPage(
          _item('Old Sword'),
          category: WikiCategory.items,
          callbacks: WikiEntryCallbacks(onEdit: (entry) async => null),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();

    expect(find.text('Old Sword'), findsWidgets);
    expect(find.byType(ItemDetailPage), findsOneWidget);
  });

  testWidgets('runWikiEdit applies updates and leaves detail intact on cancel', (
    tester,
  ) async {
    dynamic switched;
    final entry = _item('Base');
    final updated = _item('Changed');
    await tester.pumpWidget(
      _host(
        WikiDetailScope(
          category: WikiCategory.items,
          entry: entry,
          catalog: null,
          userState: null,
          onOpenEntry: (_, _) {},
          onSwitchEntry: (value) => switched = value,
          child: Builder(
            builder: (context) => Column(
              children: [
                TextButton(
                  onPressed: () =>
                      runWikiEdit<ItemData>(context, (_) async => null, entry),
                  child: const Text('cancel'),
                ),
                TextButton(
                  onPressed: () =>
                      runWikiEdit<ItemData>(context, (_) async => updated, entry),
                  child: const Text('save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('cancel'));
    await tester.pumpAndSettle();
    expect(switched, isNull);

    await tester.tap(find.text('save'));
    await tester.pumpAndSettle();
    expect(switched, same(updated));
  });

  testWidgets('runWikiDelete stays on detail when delete fails and pops on success', (
    tester,
  ) async {
    var shouldDelete = false;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      body: Builder(
                        builder: (detailContext) => Center(
                          child: ElevatedButton(
                            onPressed: () => runWikiDelete(
                              detailContext,
                              (_) async => shouldDelete,
                              'Entry',
                            ),
                            child: const Text('delete'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(find.text('delete'), findsOneWidget);

    shouldDelete = true;
    await tester.tap(find.text('delete'));
    await tester.pumpAndSettle();
    expect(find.text('delete'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
}
