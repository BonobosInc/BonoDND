import 'package:animations/animations.dart'
    show FadeThroughTransition, OpenContainer, SharedAxisTransition;
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';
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
      final menuStyle = DndMotion.menuAnimationStyle(normalContext);
      expect(menuStyle.duration, DndMotion.medium);
      expect(menuStyle.reverseDuration, DndMotion.short);
      final sheetStyle = DndMotion.sheetAnimationStyle(normalContext);
      expect(sheetStyle.duration, DndMotion.standard);
      expect(sheetStyle.reverseDuration, DndMotion.medium);
      expect(
        DndMotion.menuAnimationStyle(reducedContext),
        AnimationStyle.noAnimation,
      );
      expect(
        DndMotion.sheetAnimationStyle(reducedContext),
        AnimationStyle.noAnimation,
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

  group('DndDropdownButton', () {
    testWidgets('opens anchored menu, selects and updates value', (
      tester,
    ) async {
      int? selected = 1;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) => DndDropdownButton<int>(
                  key: const ValueKey('motion-dropdown'),
                  value: selected,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('One')),
                    DropdownMenuItem(value: 2, child: Text('Two')),
                    DropdownMenuItem(value: 3, child: Text('Three')),
                  ],
                  onChanged: (value) => setState(() => selected = value),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Two'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('motion-dropdown')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.text('Two'), findsOneWidget);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(selected, 2);
      expect(find.text('Two'), findsOneWidget);
      expect(find.text('One'), findsNothing);
    });

    testWidgets('opens instantly under reduced motion', (tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Center(
              child: DndDropdownButton<int>(
                key: const ValueKey('motion-dropdown'),
                value: 1,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('One')),
                  DropdownMenuItem(value: 2, child: Text('Two')),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('motion-dropdown')));
      await tester.pump();
      expect(find.text('Two'), findsOneWidget);
    });
  });

  group('Dnd overlays', () {
    testWidgets('dialog uses Material 3 Fade Through motion', (tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDndDialog<void>(
                    context: context,
                    builder: (_) => const DndDialog(
                      title: 'Dialog title',
                      content: Text('Dialog body'),
                    ),
                  );
                },
                child: const Text('Open dialog'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open dialog'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(FadeThroughTransition), findsOneWidget);
      expect(find.byType(DndEntrance), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Dialog title'), findsOneWidget);
      expect(find.text('Dialog body'), findsOneWidget);

      Navigator.of(tester.element(find.text('Dialog body'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(FadeThroughTransition), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Dialog body'), findsNothing);
    });

    testWidgets('dialog transition is instant under reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDndDialog<void>(
                    context: context,
                    builder: (_) => const AlertDialog(
                      title: Text('Reduced dialog'),
                      content: Text('Reduced body'),
                    ),
                  );
                },
                child: const Text('Open reduced'),
              ),
            ),
          ),
          reduceMotion: true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open reduced'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Reduced body'), findsOneWidget);
      expect(find.byType(FadeThroughTransition), findsNothing);
    });

    testWidgets('showDndSheet opens a bottom sheet on compact widths', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? result;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showDndSheet<String>(
                    context,
                    builder: (sheetContext, isWide) => DndSheetFrame(
                      isWide: isWide,
                      title: 'Choose',
                      body: TextButton(
                        onPressed: () =>
                            Navigator.of(sheetContext).pop('compact'),
                        child: const Text('Pick'),
                      ),
                    ),
                  );
                },
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      expect(result, 'compact');
    });

    testWidgets('showDndSheet opens a Fade Through dialog on wide widths', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? result;
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await showDndSheet<String>(
                    context,
                    builder: (sheetContext, isWide) => DndSheetFrame(
                      isWide: isWide,
                      title: 'Choose',
                      body: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop('wide'),
                        child: const Text('Pick'),
                      ),
                    ),
                  );
                },
                child: const Text('Open sheet'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(FadeThroughTransition), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();
      expect(result, 'wide');
    });

    testWidgets('showDndAddOptionsSheet is responsive and returns choices', (
      tester,
    ) async {
      var newCount = 0;
      Widget buildApp() => _app(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showDndAddOptionsSheet(
                  context,
                  title: 'Add',
                  newLabel: 'New',
                  importLabel: 'Import',
                  onNew: () => newCount++,
                  onImport: () {},
                );
              },
              child: const Text('Open options'),
            ),
          ),
        ),
      );

      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open options'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      expect(newCount, 1);

      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open options'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(FadeThroughTransition), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(DndSheetFrame), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Import'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
    });

    testWidgets('compact showDndSheet lifts above keyboard insets', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(400, 800);
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showDndSheet<void>(
                    context,
                    builder: (sheetContext, isWide) => DndSheetFrame(
                      isWide: isWide,
                      title: 'Form',
                      body: const Text('Fields'),
                    ),
                  );
                },
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Padding &&
              widget.padding == const EdgeInsets.only(bottom: 240),
        ),
        findsOneWidget,
      );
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
