import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_hp_bar.dart';

void main() {
  group('HP bar zones', () {
    test('uses green at and above 60 percent', () {
      expect(hpZoneColor(1.0, DndPalette.dark), DndPalette.dark.health);
      expect(hpZoneColor(0.6, DndPalette.dark), DndPalette.dark.health);
      expect(hpZoneColor(0.6, DndPalette.light), DndPalette.light.health);
    });

    test('uses warning below 60 percent down to 30 percent', () {
      expect(hpZoneColor(0.599, DndPalette.dark), DndPalette.dark.warning);
      expect(hpZoneColor(0.3, DndPalette.dark), DndPalette.dark.warning);
      expect(hpZoneColor(0.3, DndPalette.light), DndPalette.light.warning);
    });

    test('uses damage below 30 percent', () {
      expect(hpZoneColor(0.299, DndPalette.dark), DndPalette.dark.damage);
      expect(hpZoneColor(0.0, DndPalette.dark), DndPalette.dark.damage);
      expect(hpZoneColor(0.1, DndPalette.light), DndPalette.light.damage);
    });
  });

  group('DndHpBar', () {
    Widget harness({
      required int current,
      required int max,
      int tempHp = 0,
      bool reduceMotion = false,
      double barHeight = 14,
      double borderRadius = 7,
    }) {
      return MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Scaffold(
          body: Center(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: SizedBox(
                width: 200,
                child: DndHpBar(
                  current: current,
                  max: max,
                  height: barHeight,
                  borderRadius: borderRadius,
                  tempHp: tempHp,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('keeps bar height and draws temp HP as bottom sliver', (
      tester,
    ) async {
      await tester.pumpWidget(harness(current: 30, max: 100, tempHp: 20));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(DndHpBar)), const Size(200, 14));

      final temp = tester.widget<Positioned>(find.byKey(DndHpBar.tempKey));
      expect(temp.left, 0);
      expect(temp.bottom, 0);
      expect(temp.top, isNull);
      expect(temp.height, 4);
      expect(temp.width, 40);

      final tempBox = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byKey(DndHpBar.tempKey),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(tempBox.color, DndPalette.dark.tempHealth);
      expect(tempBox.color.a, 1.0);

      final fill = tester.widget<Positioned>(
        find.byKey(DndHpBar.fillPositionedKey),
      );
      expect(fill.width, 60);

      final container = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.fillKey),
      );
      final gradient =
          (container.decoration as BoxDecoration).gradient as LinearGradient;
      expect(gradient.colors.first, DndPalette.dark.warning);
      expect(
        gradient.colors.last,
        Color.lerp(DndPalette.dark.warning, DndPalette.dark.gold, 0.22),
      );
    });

    testWidgets('animates only color on threshold crossing', (tester) async {
      final current = ValueNotifier<int>(80);
      addTearDown(current.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                child: ValueListenableBuilder<int>(
                  valueListenable: current,
                  builder: (_, value, _) => DndHpBar(
                    current: value,
                    max: 100,
                    height: 14,
                    borderRadius: 7,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final before = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.fillKey),
      );
      expect(before.duration, const Duration(milliseconds: 300));
      expect(before.curve, Curves.easeOutCubic);

      current.value = 20;
      await tester.pump();

      // Width changes immediately while the color transition is in progress.
      expect(
        tester.widget<Positioned>(find.byKey(DndHpBar.fillPositionedKey)).width,
        40,
      );
      await tester.pump(const Duration(milliseconds: 90));
      final midGradient =
          (tester
                          .widget<DecoratedBox>(
                            find.descendant(
                              of: find.byKey(DndHpBar.fillKey),
                              matching: find.byType(DecoratedBox),
                            ),
                          )
                          .decoration
                      as BoxDecoration)
                  .gradient
              as LinearGradient;
      expect(midGradient.colors.first, isNot(DndPalette.dark.health));
      expect(midGradient.colors.first, isNot(DndPalette.dark.damage));

      await tester.pump(const Duration(milliseconds: 90));
      await tester.pumpAndSettle();
      final endGradient =
          (tester
                          .widget<DecoratedBox>(
                            find.descendant(
                              of: find.byKey(DndHpBar.fillKey),
                              matching: find.byType(DecoratedBox),
                            ),
                          )
                          .decoration
                      as BoxDecoration)
                  .gradient
              as LinearGradient;
      expect(endGradient.colors.first, DndPalette.dark.damage);
    });

    testWidgets('respects reduced motion and clamps invalid max HP', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(current: 5, max: 0, tempHp: 10, reduceMotion: true),
      );
      await tester.pumpAndSettle();

      final container = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.fillKey),
      );
      expect(container.duration, Duration.zero);
      expect(
        tester.widget<Positioned>(find.byKey(DndHpBar.fillPositionedKey)).width,
        0,
      );
      expect(tester.widget<Positioned>(find.byKey(DndHpBar.tempKey)).width, 0);
    });

    testWidgets('omits temp sliver when temp HP is zero', (tester) async {
      await tester.pumpWidget(harness(current: 50, max: 100));
      await tester.pumpAndSettle();
      expect(find.byKey(DndHpBar.tempKey), findsNothing);
    });
  });
}
