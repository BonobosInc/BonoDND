import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3EProgressIndicator;
import 'package:material_ui/material_ui.dart';

import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/widgets/dnd_components.dart';

void main() {
  group('DownloadProgress', () {
    test('calculates clamped fractions and rounded percentages', () {
      const progress = DownloadProgress(
        receivedBytes: 4800000,
        totalBytes: 48000000,
      );
      expect(progress.fraction, 0.1);
      expect(progress.percent, 10);

      const complete = DownloadProgress(
        receivedBytes: 48000000,
        totalBytes: 48000000,
      );
      expect(complete.fraction, 1.0);
      expect(complete.percent, 100);

      const over = DownloadProgress(
        receivedBytes: 50000000,
        totalBytes: 48000000,
      );
      expect(over.fraction, 1.0);
      expect(over.percent, 100);

      const starting = DownloadProgress(receivedBytes: 0, totalBytes: 48000000);
      expect(starting.fraction, 0.0);
      expect(starting.percent, 0);
    });

    test('returns null fraction and percent when total is unknown or zero', () {
      expect(const DownloadProgress(receivedBytes: 100).fraction, isNull);
      expect(const DownloadProgress(receivedBytes: 100).percent, isNull);
      expect(
        const DownloadProgress(receivedBytes: 100, totalBytes: 0).fraction,
        isNull,
      );
      expect(
        const DownloadProgress(receivedBytes: 100, totalBytes: -5).fraction,
        isNull,
      );
    });
  });

  group('formatDownloadSize', () {
    test('formats bytes, KB, MB and GB with sensible decimals', () {
      expect(formatDownloadSize(0), '0 B');
      expect(formatDownloadSize(512), '512 B');
      expect(formatDownloadSize(1024), '1.0 KB');
      expect(formatDownloadSize(1536), '1.5 KB');
      expect(formatDownloadSize(1024 * 1024), '1.0 MB');
      expect(formatDownloadSize(48000000), '45.8 MB');
      expect(formatDownloadSize(1024 * 1024 * 1024), '1.0 GB');
    });
  });

  test('APK download requests identity encoding for Content-Length', () {
    final request = buildApkDownloadRequest(
      'https://dnd.bonodnd.de/4.3.0/BonoDND-4.3.0.apk',
    );
    expect(request.headers['Accept-Encoding'], 'identity');
  });

  group('UpdateDownloadDialogContent', () {
    Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
      return MaterialApp(
        locale: locale,
        theme: DndTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: Center(child: child)),
      );
    }

    testWidgets('shows determinate swirl with size and percent', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => UpdateDownloadDialogContent(
              progress: const DownloadProgress(
                receivedBytes: 12900000,
                totalBytes: 48000000,
              ),
              loc: AppLocalizations.of(context)!,
            ),
          ),
        ),
      );
      await tester.pump();

      final indicator = tester.widget<DndCircularProgressIndicator>(
        find.byType(DndCircularProgressIndicator),
      );
      expect(indicator.size, DndSpinnerSize.large);
      expect(indicator.value, closeTo(0.26875, 0.0001));
      final progress = tester.widget<M3EProgressIndicator>(
        find.byType(M3EProgressIndicator),
      );
      expect(progress.value, closeTo(0.26875, 0.0001));
      expect(progress.size, 40);
      expect(progress.strokeWidth, 4);
      expect(find.text('12.3 MB / 45.8 MB (27%)'), findsOneWidget);
    });

    testWidgets('shows indeterminate swirl and downloaded amount in German', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => UpdateDownloadDialogContent(
              progress: const DownloadProgress(receivedBytes: 12900000),
              loc: AppLocalizations.of(context)!,
            ),
          ),
          locale: const Locale('de'),
        ),
      );
      await tester.pump();

      final indicator = tester.widget<DndCircularProgressIndicator>(
        find.byType(DndCircularProgressIndicator),
      );
      expect(indicator.size, DndSpinnerSize.large);
      expect(indicator.value, isNull);
      final progress = tester.widget<M3EProgressIndicator>(
        find.byType(M3EProgressIndicator),
      );
      expect(progress.value, isNull);
      expect(progress.size, 40);
      expect(progress.strokeWidth, 4);
      expect(find.text('12.3 MB heruntergeladen'), findsOneWidget);
    });
  });
}
