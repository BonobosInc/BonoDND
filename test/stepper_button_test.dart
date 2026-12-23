import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_stepper_button.dart';

void main() {
  test('stepCountValue clamps at zero unless negatives are allowed', () {
    expect(stepCountValue(1, -1), 0);
    expect(stepCountValue(0, -1), 0);
    expect(stepCountValue(5, 1), 6);
    expect(stepCountValue(-1, -1, allowNegative: true), -2);
    expect(stepCountValue(0, -1, allowNegative: true), -1);
  });

  testWidgets('DndStepButton steps once on tap', (tester) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DndStepButton(
              icon: Icons.add_rounded,
              color: DndPalette.dark.success,
              onStep: () => setState(() => count++),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(IconButton));
    await tester.pump();
    expect(count, 1);
  });

  testWidgets('DndStepButton repeats while held and stops on release', (
    tester,
  ) async {
    var count = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DndStepButton(
              icon: Icons.remove_rounded,
              color: DndPalette.dark.damage,
              onStep: () => setState(() => count--),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(IconButton)),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
    expect(count, -1);

    await tester.pump(const Duration(milliseconds: 200));
    expect(count, -3);

    await gesture.up();
    await tester.pump();
    final afterRelease = count;
    await tester.pump(const Duration(milliseconds: 300));
    expect(count, afterRelease);
  });

  testWidgets('DndStepButton disabled state ignores taps and long presses', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Scaffold(
          body: DndStepButton(
            icon: Icons.add_rounded,
            color: DndPalette.dark.success,
            semanticLabel: 'Increase value',
            onStep: null,
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Increase value'), findsOneWidget);
    final button = find.byType(IconButton);
    expect(tester.widget<IconButton>(button).onPressed, isNull);

    await tester.tap(button);
    final gesture = await tester.startGesture(tester.getCenter(button));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pump();
    semantics.dispose();
  });
}
