import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/configs/changelog.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/whats_new_page.dart';
import 'package:dnd/widgets/dnd_insets.dart';

Widget _testApp(
  Widget home, {
  EdgeInsets padding = EdgeInsets.zero,
  Size size = const Size(800, 600),
}) {
  return MaterialApp(
    locale: const Locale('en'),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(padding: padding, size: size),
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

ChangelogRelease _release(String version) {
  return ChangelogRelease(
    version: version,
    entries: const [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Aenderung',
        en: 'Change',
      ),
    ],
  );
}

void main() {
  group('DndInsets', () {
    testWidgets('adds unconsumed bottom and side insets to scroll padding', (
      tester,
    ) async {
      late EdgeInsets resolved;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) {
              resolved = DndInsets.resolve(
                context,
                const EdgeInsets.fromLTRB(16, 20, 16, 36),
              );
              return const SizedBox.shrink();
            },
          ),
          padding: const EdgeInsets.fromLTRB(12, 0, 20, 64),
        ),
      );

      expect(resolved, const EdgeInsets.fromLTRB(28, 20, 36, 100));
    });

    testWidgets('does not add a taskbar gap when the keyboard is open', (
      tester,
    ) async {
      late EdgeInsets resolved;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) {
              resolved = DndInsets.resolve(
                context,
                const EdgeInsets.only(bottom: 24),
              );
              return const SizedBox.shrink();
            },
          ),
          padding: EdgeInsets.zero,
        ),
      );

      // Effective padding.bottom is zero while the keyboard covers the
      // system inset, so only the explicit breathing room remains.
      expect(resolved.bottom, 24);
    });

    testWidgets('can omit the bottom inset above a safe footer', (
      tester,
    ) async {
      late EdgeInsets resolved;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) {
              resolved = DndInsets.resolve(
                context,
                const EdgeInsets.fromLTRB(16, 0, 16, 28),
                includeBottom: false,
              );
              return const SizedBox.shrink();
            },
          ),
          padding: const EdgeInsets.only(left: 8, right: 12, bottom: 64),
        ),
      );

      expect(resolved, const EdgeInsets.fromLTRB(24, 0, 28, 28));
    });

    testWidgets('reserves FAB clearance above the system inset', (
      tester,
    ) async {
      late EdgeInsets resolved;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) {
              resolved = DndInsets.resolve(
                context,
                const EdgeInsets.only(bottom: 32),
                clearFloatingActionButton: true,
              );
              return const SizedBox.shrink();
            },
          ),
          padding: const EdgeInsets.only(bottom: 64),
        ),
      );

      expect(
        resolved.bottom,
        64 + DndInsets.floatingActionButtonClearance,
      );
    });

    testWidgets('keeps existing larger FAB padding', (tester) async {
      late EdgeInsets resolved;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) {
              resolved = DndInsets.resolve(
                context,
                const EdgeInsets.only(bottom: 96),
                clearFloatingActionButton: true,
              );
              return const SizedBox.shrink();
            },
          ),
          padding: const EdgeInsets.only(bottom: 64),
        ),
      );

      expect(resolved.bottom, 96 + 64);
    });
  });

  group('DndSafeScrollView', () {
    testWidgets('builds a scroll view with inset-aware padding', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          const DndSafeScrollView(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 36),
            child: SizedBox(height: 2000),
          ),
          padding: const EdgeInsets.fromLTRB(12, 0, 20, 64),
        ),
      );

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(
        scrollView.padding,
        const EdgeInsets.fromLTRB(28, 20, 36, 100),
      );
    });

    testWidgets('honours explicit opt-out from side and bottom insets', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          const DndSafeScrollView(
            padding: EdgeInsets.all(16),
            applyInsets: false,
            child: SizedBox(height: 2000),
          ),
          padding: const EdgeInsets.fromLTRB(12, 0, 20, 64),
        ),
      );

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scrollView.padding, const EdgeInsets.all(16));
    });
  });

  group('DndFooterBar', () {
    testWidgets('keeps its surface full-bleed while lifting controls', (
      tester,
    ) async {
      await tester.pumpWidget(
        _testApp(
          const Scaffold(
            body: Column(
              children: [
                Spacer(),
                DndFooterBar(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    key: ValueKey('footer-child'),
                    height: 40,
                    width: 200,
                  ),
                ),
              ],
            ),
          ),
          padding: const EdgeInsets.only(bottom: 64),
        ),
      );

      final footerSize = tester.getSize(find.byType(DndFooterBar));
      expect(footerSize, const Size(800, 128));

      final childRect = tester.getRect(
        find.byKey(const ValueKey('footer-child')),
      );
      expect(childRect.bottom, 600 - 64 - 12);
    });
  });

  testWidgets('whats-new footer lifts controls without double scroll gap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _testApp(
        WhatsNewPage(release: _release('9.0.0')),
        padding: const EdgeInsets.only(bottom: 64),
      ),
    );

    final scrollView = tester.widget<SingleChildScrollView>(
      find.byType(SingleChildScrollView),
    );
    expect((scrollView.padding! as EdgeInsets).bottom, 28);

    final gotIt = find.text('Got it');
    expect(gotIt, findsOneWidget);
    // Bottom padding (12) + system inset (64) + one pixel of tolerance.
    expect(tester.getBottomLeft(gotIt).dy, lessThanOrEqualTo(600 - 64 - 12));
  });

  testWidgets('changelog history can scroll its last release above taskbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final releases = [
      for (var i = 0; i < 10; i++) _release('9.0.$i'),
    ];

    await tester.pumpWidget(
      _testApp(
        WhatsNewHistoryPage(releases: releases),
        padding: const EdgeInsets.only(bottom: 64),
      ),
    );

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('v9.0.0'),
      300,
      scrollable: scrollable,
    );
    await tester.drag(scrollable, const Offset(0, -500));
    await tester.pumpAndSettle();

    final lastBadge = find.text('v9.0.0');
    expect(lastBadge, findsOneWidget);
    expect(tester.getBottomLeft(lastBadge).dy, lessThanOrEqualTo(600 - 64));
  });
}
