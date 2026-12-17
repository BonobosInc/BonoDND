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
      Duration widthDuration = const Duration(milliseconds: 300),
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
                  widthDuration: widthDuration,
                ),
              ),
            ),
          ),
        ),
      );
    }

    DecoratedBox fillDecoration(
      WidgetTester tester, {
      DecorationPosition position = DecorationPosition.background,
    }) {
      final boxes = tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byKey(DndHpBar.fillKey),
          matching: find.byType(DecoratedBox),
        ),
      );
      return boxes.firstWhere((box) => box.position == position);
    }

    double renderedFillWidth(WidgetTester tester) {
      final decorated = find.descendant(
        of: find.byKey(DndHpBar.fillKey),
        matching: find.byType(DecoratedBox),
      );
      return tester.getSize(decorated.first).width;
    }

    testWidgets('keeps bar height and draws temp HP as bottom sliver', (
      tester,
    ) async {
      await tester.pumpWidget(harness(current: 30, max: 100, tempHp: 20));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(DndHpBar)), const Size(200, 14));

      final temp = tester.widget<Positioned>(find.byKey(DndHpBar.tempKey));
      expect(temp.left, 2);
      expect(temp.bottom, 2);
      expect(temp.top, isNull);
      expect(temp.height, 6);
      expect(temp.width, closeTo(39.2, 0.001));

      final tempBox = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byKey(DndHpBar.tempKey),
          matching: find.byType(ColoredBox),
        ),
      );
      expect(
        tempBox.color,
        Color.lerp(DndPalette.dark.tempHealth, Colors.white, 0.22),
      );
      expect(tempBox.color.a, 1.0);
      final tempDecorated = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byKey(DndHpBar.tempKey),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final tempDecoration = tempDecorated.decoration as BoxDecoration;
      expect(tempDecoration.borderRadius, BorderRadius.circular(3));
      expect(tempDecoration.boxShadow, isNotEmpty);
      expect(
        find.descendant(
          of: find.byKey(DndHpBar.tempKey),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      expect(find.byKey(DndHpBar.fillGlintKey), findsOneWidget);

      final fill = tester.widget<AnimatedPositioned>(
        find.byKey(DndHpBar.fillPositionedKey),
      );
      expect(fill.width, 60);
      expect(fill.duration, const Duration(milliseconds: 300));
      expect(fill.curve, Curves.easeOutCubic);
      expect(renderedFillWidth(tester), 60);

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
      expect(fillDecoration(tester).decoration, container.decoration);
      final sheen =
          fillDecoration(
                tester,
                position: DecorationPosition.foreground,
              ).decoration
              as BoxDecoration;
      expect(sheen.gradient, isA<LinearGradient>());
    });

    testWidgets('adds outline plus critical glow only below 30 percent', (
      tester,
    ) async {
      await tester.pumpWidget(harness(current: 50, max: 100));
      await tester.pumpAndSettle();

      final healthyOuter = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.glowKey),
      );
      expect((healthyOuter.decoration as BoxDecoration).boxShadow, isNull);
      final healthyOutline =
          healthyOuter.foregroundDecoration as BoxDecoration;
      expect(healthyOutline.border, isNotNull);
      expect(
        tester.widget<DecoratedBox>(find.byKey(DndHpBar.trackKey)).decoration,
        isA<BoxDecoration>(),
      );

      await tester.pumpWidget(harness(current: 20, max: 100));
      await tester.pumpAndSettle();

      final criticalOuter = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.glowKey),
      );
      final criticalDecoration = criticalOuter.decoration as BoxDecoration;
      expect(criticalDecoration.boxShadow, isNotEmpty);
      final glow = criticalDecoration.boxShadow!.single;
      expect(glow.color.r, DndPalette.dark.damage.r);
      expect(glow.color.g, DndPalette.dark.damage.g);
      expect(glow.color.b, DndPalette.dark.damage.b);
      expect(glow.color.a, closeTo(0.34, 0.001));
      final criticalBorder =
          (criticalOuter.foregroundDecoration as BoxDecoration).border
              as Border;
      expect(
        criticalBorder.top.color,
        DndPalette.dark.damage.withValues(alpha: 0.62),
      );
    });

    testWidgets('animates fill width and color on threshold crossing', (
      tester,
    ) async {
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
      expect(renderedFillWidth(tester), 160);

      final before = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.fillKey),
      );
      expect(before.duration, const Duration(milliseconds: 300));
      expect(before.curve, Curves.easeOutCubic);

      current.value = 20;
      await tester.pump();

      // Target updates immediately; the rendered width starts from the old value.
      expect(
        tester
            .widget<AnimatedPositioned>(find.byKey(DndHpBar.fillPositionedKey))
            .width,
        40,
      );
      expect(renderedFillWidth(tester), moreOrLessEquals(160, epsilon: 0.5));

      await tester.pump(const Duration(milliseconds: 150));
      final midWidth = renderedFillWidth(tester);
      expect(midWidth, lessThan(160));
      expect(midWidth, greaterThan(40));
      final midGradient =
          (fillDecoration(tester).decoration as BoxDecoration).gradient
              as LinearGradient;
      expect(midGradient.colors.first, isNot(DndPalette.dark.health));
      expect(midGradient.colors.first, isNot(DndPalette.dark.damage));

      await tester.pumpAndSettle();
      expect(renderedFillWidth(tester), 40);
      final endGradient =
          (fillDecoration(tester).decoration as BoxDecoration).gradient
              as LinearGradient;
      expect(endGradient.colors.first, DndPalette.dark.damage);
    });

    testWidgets('shows a slower damage trail on HP loss and hides it on heal', (
      tester,
    ) async {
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

      expect(
        tester.widget<Opacity>(find.byKey(DndHpBar.trailKey)).opacity,
        0,
      );
      expect(
        tester.getSize(find.byKey(DndHpBar.trailKey)).width,
        closeTo(160, 0.5),
      );

      current.value = 30;
      await tester.pump();

      final trail = tester.widget<AnimatedPositioned>(
        find.byKey(DndHpBar.trailPositionedKey),
      );
      expect(trail.width, 60);
      expect(trail.duration, const Duration(milliseconds: 680));
      expect(trail.curve, isA<Interval>());
      expect(
        tester.widget<Opacity>(find.byKey(DndHpBar.trailKey)).opacity,
        1,
      );

      await tester.pump(const Duration(milliseconds: 300));
      expect(renderedFillWidth(tester), closeTo(60, 0.5));
      expect(
        tester.getSize(find.byKey(DndHpBar.trailKey)).width,
        greaterThan(renderedFillWidth(tester)),
      );

      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(DndHpBar.trailKey)).width,
        closeTo(60, 0.5),
      );

      current.value = 80;
      await tester.pump();
      expect(
        tester.widget<Opacity>(find.byKey(DndHpBar.trailKey)).opacity,
        0,
      );
      expect(
        tester
            .widget<AnimatedPositioned>(
              find.byKey(DndHpBar.trailPositionedKey),
            )
            .duration,
        Duration.zero,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('pulses green on heal and respects reduced motion', (
      tester,
    ) async {
      final current = ValueNotifier<int>(20);
      addTearDown(current.dispose);

      Widget build({required bool reduceMotion}) {
        return MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: Scaffold(
            body: Center(
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: reduceMotion),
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
      }

      await tester.pumpWidget(build(reduceMotion: false));
      await tester.pumpAndSettle();
      current.value = 80;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 275));

      final pulsingOuter = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.glowKey),
      );
      final pulsingShadows =
          (pulsingOuter.decoration as BoxDecoration).boxShadow;
      expect(pulsingShadows, isNotNull);
      expect(
        pulsingShadows!.any(
          (shadow) =>
              shadow.color.r == DndPalette.dark.health.r &&
              shadow.color.g == DndPalette.dark.health.g &&
              shadow.color.b == DndPalette.dark.health.b &&
              shadow.color.a > 0.1,
        ),
        isTrue,
      );

      await tester.pumpAndSettle();
      final idleOuter = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.glowKey),
      );
      expect((idleOuter.decoration as BoxDecoration).boxShadow, isNull);

      current.value = 20;
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(reduceMotion: true));
      await tester.pumpAndSettle();
      current.value = 80;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 275));

      final reducedOuter = tester.widget<AnimatedContainer>(
        find.byKey(DndHpBar.glowKey),
      );
      expect((reducedOuter.decoration as BoxDecoration).boxShadow, isNull);
    });

    testWidgets('uses configured fast width duration for hold-repeat', (
      tester,
    ) async {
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
                    widthDuration: const Duration(milliseconds: 100),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<AnimatedPositioned>(find.byKey(DndHpBar.fillPositionedKey))
            .duration,
        const Duration(milliseconds: 100),
      );

      current.value = 20;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final midWidth = renderedFillWidth(tester);
      expect(midWidth, lessThan(160));
      expect(midWidth, greaterThan(40));

      await tester.pumpAndSettle();
      expect(renderedFillWidth(tester), 40);
    });

    testWidgets('zero width duration snaps fill width without animating', (
      tester,
    ) async {
      final current = ValueNotifier<int>(0);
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
                    widthDuration: Duration.zero,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(renderedFillWidth(tester), 0);
      expect(find.byKey(DndHpBar.fillGlintKey), findsNothing);

      current.value = 60;
      await tester.pump();
      expect(renderedFillWidth(tester), 120);
      expect(find.byKey(DndHpBar.fillGlintKey), findsOneWidget);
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
      final fill = tester.widget<AnimatedPositioned>(
        find.byKey(DndHpBar.fillPositionedKey),
      );
      expect(fill.duration, Duration.zero);
      expect(fill.width, 0);
      expect(tester.widget<Positioned>(find.byKey(DndHpBar.tempKey)).width, 0);
    });

    testWidgets('omits temp sliver when temp HP is zero', (tester) async {
      await tester.pumpWidget(harness(current: 50, max: 100));
      await tester.pumpAndSettle();
      expect(find.byKey(DndHpBar.tempKey), findsNothing);
    });
  });
}
