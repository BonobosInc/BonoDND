import 'package:animations/animations.dart'
    show OpenContainer, SharedAxisTransition;
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/widgets/dnd_expandable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(
  Widget home, {
  GlobalKey<NavigatorState>? navigatorKey,
  bool reduceMotion = false,
}) {
  return MaterialApp(
    navigatorKey: navigatorKey,
    theme: DndTheme.dark(),
    builder: (context, child) {
      if (!reduceMotion) return child!;
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      );
    },
    home: home,
  );
}

void main() {
  group('DndMotion', () {
    testWidgets('returns zero durations when reduce motion is enabled', (
      tester,
    ) async {
      late BuildContext normalContext;
      late BuildContext reducedContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Builder(
                builder: (context) {
                  normalContext = context;
                  return const SizedBox.shrink();
                },
              ),
              MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Builder(
                  builder: (context) {
                    reducedContext = context;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      );

      expect(DndMotion.reduceMotion(normalContext), isFalse);
      expect(
        DndMotion.durationFor(normalContext, DndMotion.standard),
        DndMotion.standard,
      );
      expect(DndMotion.reduceMotion(reducedContext), isTrue);
      expect(
        DndMotion.durationFor(reducedContext, DndMotion.standard),
        Duration.zero,
      );
      expect(
        DndMotion.curveFor(reducedContext, DndMotion.standardCurve),
        Curves.linear,
      );
    });

    testWidgets('page route uses shared axis transition', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const Scaffold(body: Text('Second page')),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
          navigatorKey: navigatorKey,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(SharedAxisTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Second page'), findsOneWidget);

      navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(SharedAxisTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Second page'), findsNothing);
    });

    testWidgets('page route skips shared axis motion when reduced', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const Scaffold(body: Text('Second page')),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
          navigatorKey: navigatorKey,
          reduceMotion: true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Second page'), findsOneWidget);
      expect(find.byType(SharedAxisTransition), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Second page'), findsOneWidget);
    });
  });

  group('DndOpenContainer', () {
    testWidgets(
      'uses OpenContainer and guards duplicate taps in reduced mode',
      (tester) async {
        await tester.pumpWidget(
          _app(
            Scaffold(
              body: Center(
                child: DndOpenContainer<void>(
                  radius: 12,
                  openBuilder: (_) =>
                      const Scaffold(body: Center(child: Text('Detail'))),
                  closedChild: const SizedBox(
                    width: 160,
                    height: 48,
                    child: Center(child: Text('Closed')),
                  ),
                ),
              ),
            ),
            reduceMotion: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(OpenContainer<void>), findsNothing);

        await tester.tap(find.text('Closed'));
        await tester.tap(find.text('Closed'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.text('Detail'), findsOneWidget);

        Navigator.of(tester.element(find.text('Detail'))).pop();
        await tester.pumpAndSettle();
        expect(find.text('Closed'), findsOneWidget);
        expect(find.text('Detail'), findsNothing);
      },
    );

    testWidgets('builds OpenContainer with normal motion', (tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: DndOpenContainer<void>(
                radius: 12,
                openBuilder: (_) =>
                    const Scaffold(body: Center(child: Text('Detail'))),
                closedChild: const SizedBox(
                  width: 160,
                  height: 48,
                  child: Center(child: Text('Closed')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OpenContainer<void>), findsOneWidget);
    });

    testWidgets('opens, returns route result and closes via onClosed', (
      tester,
    ) async {
      String? closedResult;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: DndOpenContainer<String>(
                radius: 12,
                onClosed: (result) => closedResult = result,
                openBuilder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop('done'),
                      child: const Text('Close detail'),
                    ),
                  ),
                ),
                closedChild: const SizedBox(
                  width: 160,
                  height: 48,
                  child: Center(child: Text('Closed')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Closed'));
      await tester.pumpAndSettle();
      expect(find.text('Close detail'), findsOneWidget);

      await tester.tap(find.text('Close detail'));
      await tester.pumpAndSettle();
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('Close detail'), findsNothing);
      expect(closedResult, 'done');
    });
  });

  group('DndExpansionSection', () {
    testWidgets('omits collapsed children and expands smoothly', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: DndExpansionSection(
              title: const Text('Section'),
              children: const [Text('Expanded body')],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Expanded body'), findsNothing);

      await tester.tap(find.text('Section'));
      await tester.pumpAndSettle();
      expect(find.text('Expanded body'), findsOneWidget);

      await tester.tap(find.text('Section'));
      await tester.pumpAndSettle();
      expect(find.text('Expanded body'), findsNothing);
    });

    testWidgets('toggles instantly when reduce motion is enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: DndExpansionSection(
              title: const Text('Section'),
              children: const [Text('Expanded body')],
            ),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Section'));
      await tester.pump();
      expect(find.text('Expanded body'), findsOneWidget);
      expect(find.byType(AnimatedSize), findsNothing);
    });
  });

  group('DndAnimatedNumber', () {
    testWidgets('tweens value changes and pulses on increase', (tester) async {
      Widget build(int value) => _app(
        Scaffold(
          body: Center(
            child: DndAnimatedNumber(
              value: value,
              pulse: true,
              pulseGlowColor: DndTheme.dark().colorScheme.primary,
            ),
          ),
        ),
      );

      await tester.pumpWidget(build(10));
      await tester.pumpAndSettle();
      expect(find.text('10'), findsOneWidget);

      await tester.pumpWidget(build(20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('20'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('jumps immediately when reduce motion is enabled', (
      tester,
    ) async {
      Widget build(int value) => _app(
        Scaffold(
          body: Center(child: DndAnimatedNumber(value: value)),
        ),
        reduceMotion: true,
      );

      await tester.pumpWidget(build(10));
      await tester.pumpAndSettle();
      await tester.pumpWidget(build(20));
      await tester.pump();
      expect(find.text('20'), findsOneWidget);
    });
  });

  group('DndSharedAxisSwitcher', () {
    testWidgets('switches keyed content through shared axis', (tester) async {
      Widget build(String step) => _app(
        Scaffold(
          body: DndSharedAxisSwitcher(child: Text(step, key: ValueKey(step))),
        ),
      );

      await tester.pumpWidget(build('Step 1'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1'), findsOneWidget);

      await tester.pumpWidget(build('Step 2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(SharedAxisTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Step 2'), findsOneWidget);
      expect(find.text('Step 1'), findsNothing);
    });
  });
}
