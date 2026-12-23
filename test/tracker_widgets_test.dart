import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/gestures.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/character/tracker_widgets.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_stepper_button.dart';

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

Finder _cardPlus() => find.descendant(
  of: find.byType(TrackerCard),
  matching: find.byWidgetPredicate(
    (widget) => widget is DndStepButton && widget.icon == Icons.add_rounded,
  ),
);

Finder _cardMinus() => find.descendant(
  of: find.byType(TrackerCard),
  matching: find.byWidgetPredicate(
    (widget) => widget is DndStepButton && widget.icon == Icons.remove_rounded,
  ),
);

Finder _rowButton(String rowKey, IconData icon) => find.descendant(
  of: find.byKey(ValueKey(rowKey)),
  matching: find.byWidgetPredicate(
    (widget) => widget is DndStepButton && widget.icon == icon,
  ),
);

void main() {
  group('TrackerCard', () {
    testWidgets('renders rest cue and increments up to max only', (
      tester,
    ) async {
      var value = 1;
      var edited = 0;
      var deleted = 0;

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 190,
                child: StatefulBuilder(
                  builder: (context, setState) => TrackerCard(
                    name: 'Bardic Inspiration',
                    value: value,
                    max: 2,
                    type: 'long',
                    onEdit: () => edited++,
                    onDelete: () => deleted++,
                    onIncrement: () => setState(() => value++),
                    onDecrement: () => setState(() => value--),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bardic Inspiration'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('/ 2'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DndIcon &&
              widget.asset == DndIcons.camp &&
              widget.size == 14,
        ),
        findsOneWidget,
      );

      await tester.tap(_cardPlus());
      await tester.pumpAndSettle();
      expect(value, 2);
      expect(edited, 0);

      final plus = tester.widget<DndStepButton>(_cardPlus());
      expect(plus.onStep, isNull);
      expect(plus.semanticLabel, 'Maximum reached');

      await tester.tap(_cardPlus());
      await tester.pump();
      expect(value, 2);
      expect(edited, 0);

      final gesture = await tester.startGesture(tester.getCenter(_cardPlus()));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 350));
      await gesture.up();
      await tester.pump();
      expect(deleted, 0);
      expect(edited, 0);

      await tester.tap(find.text('Bardic Inspiration'));
      await tester.pump();
      expect(edited, 1);
      expect(deleted, 0);
    });

    testWidgets('minus stops at zero and hold repeats without deleting', (
      tester,
    ) async {
      var value = 1;
      var deleted = 0;

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 190,
                child: StatefulBuilder(
                  builder: (context, setState) => TrackerCard(
                    name: 'Ki',
                    value: value,
                    max: 5,
                    type: 'short',
                    onEdit: () {},
                    onDelete: () => deleted++,
                    onIncrement: () => setState(() => value++),
                    onDecrement: () => setState(() => value--),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DndIcon &&
              widget.asset == DndIcons.rest &&
              widget.size == 14,
        ),
        findsOneWidget,
      );

      final gesture = await tester.startGesture(tester.getCenter(_cardPlus()));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
      expect(value, 2);
      await tester.pump(const Duration(milliseconds: 200));
      expect(value, greaterThan(2));
      await gesture.up();
      await tester.pump();
      expect(deleted, 0);

      value = 1;
      await tester.pump();
      await tester.tap(_cardMinus());
      await tester.pump();
      expect(value, 0);
      expect(tester.widget<DndStepButton>(_cardMinus()).onStep, isNull);

      final minusGesture = await tester.startGesture(
        tester.getCenter(_cardMinus()),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 200));
      await minusGesture.up();
      await tester.pump();
      expect(value, 0);
      expect(deleted, 0);
    });

    testWidgets('unlimited, disabled and legacy over-max states', (
      tester,
    ) async {
      var value = 5;
      var max = 3;
      late StateSetter rebuild;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: 190,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    rebuild = setState;
                    return TrackerCard(
                      name: 'Charges',
                      value: value,
                      max: max,
                      type: 'never',
                      onEdit: () {},
                      onDelete: () {},
                      onIncrement: () => setState(() => value++),
                      onDecrement: () => setState(() => value--),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate((widget) => widget is DndIcon),
        findsNothing,
      );
      expect(find.text('/ 3'), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(tester.widget<DndStepButton>(_cardPlus()).onStep, isNull);

      await tester.tap(_cardMinus());
      await tester.pump();
      expect(value, 4);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

      rebuild(() {
        max = 0;
        value = 4;
      });
      await tester.pump();
      expect(find.text('/ 3'), findsNothing);
      expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);
      expect(tester.widget<DndStepButton>(_cardPlus()).onStep, isNotNull);
    });
  });

  group('Compact width', () {
    testWidgets('tracker tile and editor fit a narrow phone viewport', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 140,
                      child: TrackerCard(
                        name: 'Very Long Tracker Name',
                        value: 999,
                        max: 1000,
                        type: 'short',
                        onEdit: () {},
                        onDelete: () {},
                        onIncrement: () {},
                        onDecrement: () {},
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => showTrackerEditorDialog(
                        context,
                        initialName: 'Very Long Tracker Name',
                        initialValue: 999,
                        initialMax: 1000,
                        initialType: 'long',
                        isEditing: true,
                      ),
                      child: const Text('Open editor'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Tracker'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Tracker editor', () {
    testWidgets('validates, clamps to max and returns a create result', (
      tester,
    ) async {
      TrackerEditorResult? result;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showTrackerEditorDialog(context);
                },
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      expect(find.text('Add New Tracker'), findsOneWidget);
      expect(find.byKey(const ValueKey('tracker-delete-button')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('tracker-save-button')),
            )
            .onPressed,
        isNull,
      );

      final nameField = find.byKey(const ValueKey('tracker-name-field'));
      await tester.enterText(nameField, 'Bardic Inspiration');
      await tester.pump();
      await tester.enterText(nameField, '');
      await tester.pump();
      expect(find.text('Enter Tracker Name'), findsOneWidget);

      await tester.enterText(nameField, 'Bardic Inspiration');
      await tester.pump();

      for (var i = 0; i < 2; i++) {
        await tester.tap(_rowButton('tracker-current-row', Icons.add_rounded));
        await tester.pump();
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('tracker-current-row')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );

      for (var i = 0; i < 3; i++) {
        await tester.tap(_rowButton('tracker-max-row', Icons.add_rounded));
        await tester.pump();
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('tracker-max-row')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<DndStepButton>(
              _rowButton('tracker-current-row', Icons.add_rounded),
            )
            .onStep,
        isNotNull,
      );

      await tester.tap(_rowButton('tracker-current-row', Icons.add_rounded));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('tracker-current-row')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<DndStepButton>(
              _rowButton('tracker-current-row', Icons.add_rounded),
            )
            .onStep,
        isNull,
      );

      await tester.tap(_rowButton('tracker-max-row', Icons.remove_rounded));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('tracker-max-row')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(find.text('Current value exceeds maximum'), findsOneWidget);
      expect(
        tester
            .widget<DndStepButton>(
              _rowButton('tracker-current-row', Icons.add_rounded),
            )
            .onStep,
        isNull,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('tracker-current-row')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('tracker-reset-dropdown')));
      await tester.pumpAndSettle();
      final menuRect = tester.getRect(
        find.byKey(const ValueKey('dnd-dropdown-menu')),
      );
      final dialogBounds = tester.getRect(find.byType(DndDropdownBounds));
      expect(menuRect.left, greaterThanOrEqualTo(dialogBounds.left - 0.5));
      expect(menuRect.right, lessThanOrEqualTo(dialogBounds.right + 0.5));
      expect(menuRect.top, greaterThanOrEqualTo(dialogBounds.top - 0.5));
      expect(menuRect.bottom, lessThanOrEqualTo(dialogBounds.bottom + 0.5));

      await tester.tap(find.text('Long Rest').last);
      await tester.pumpAndSettle();
      expect(find.text('Long Rest'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tracker-save-button')));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.deleted, isFalse);
      expect(result!.name, 'Bardic Inspiration');
      expect(result!.value, 3);
      expect(result!.max, 2);
      expect(result!.type, 'long');
    });

    testWidgets('edits existing tracker and deletes after confirmation', (
      tester,
    ) async {
      TrackerEditorResult? result;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showTrackerEditorDialog(
                    context,
                    initialName: 'Lay on Hands',
                    initialValue: 10,
                    initialMax: 15,
                    initialType: 'long',
                    isEditing: true,
                  );
                },
                child: const Text('Edit tracker'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Edit tracker'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Tracker'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('Long Rest'), findsOneWidget);

      final deleteButton = find.byKey(const ValueKey('tracker-delete-button'));
      expect(deleteButton, findsOneWidget);
      expect(
        find.descendant(
          of: deleteButton,
          matching: find.byIcon(Icons.delete_outline_rounded),
        ),
        findsOneWidget,
      );
      final deleteRect = tester.getRect(deleteButton);
      final nameRect = tester.getRect(
        find.byKey(const ValueKey('tracker-name-field')),
      );
      expect(deleteRect.bottom, lessThan(nameRect.top));
      expect(deleteRect.center.dx, greaterThan(nameRect.center.dx));

      await tester.tap(find.byKey(const ValueKey('tracker-reset-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Short Rest').last);
      await tester.pumpAndSettle();
      expect(find.text('Short Rest'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('tracker-delete-button')));
      await tester.pumpAndSettle();
      expect(find.text('Delete Tracker'), findsOneWidget);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(find.text('Edit Tracker'), findsOneWidget);
      expect(result, isNull);

      await tester.tap(find.byKey(const ValueKey('tracker-delete-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(result, isNotNull);
      expect(result!.deleted, isTrue);
      expect(find.text('Edit Tracker'), findsNothing);
    });
  });
}
