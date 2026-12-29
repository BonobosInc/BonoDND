import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3ELoadingIndicator;
import 'package:material_ui/material_ui.dart';

import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/configs/version.dart';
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

  test('GitHub update source points at the public BonoDND repository', () {
    expect(repoOwner, 'BonobosInc');
    expect(repoName, 'BonoDND');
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
      final loading = tester.widget<M3ELoadingIndicator>(
        find.byType(M3ELoadingIndicator),
      );
      expect(loading.size, 48);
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
      final loading = tester.widget<M3ELoadingIndicator>(
        find.byType(M3ELoadingIndicator),
      );
      expect(loading.size, 48);
      expect(find.text('12.3 MB heruntergeladen'), findsOneWidget);
    });
  });

  group('Update support detection', () {
    test(
      'unsupported on non-Android, disabled builds and Play installs',
      () async {
        expect(
          await isInAppUpdateSupported(isAndroid: false, checksEnabled: true),
          isFalse,
        );
        expect(
          await isInAppUpdateSupported(
            isAndroid: true,
            checksEnabled: false,
            installerLookup: () async => null,
          ),
          isFalse,
        );
        expect(
          await isInAppUpdateSupported(
            isAndroid: true,
            checksEnabled: true,
            installerLookup: () async => 'com.android.vending',
          ),
          isFalse,
        );
        expect(
          await isInAppUpdateSupported(
            isAndroid: true,
            checksEnabled: true,
            installerLookup: () async => null,
          ),
          isTrue,
        );
      },
    );
  });

  group('Update check payload parsing', () {
    test('custom source selects the newest release and checksum file', () {
      final result = parseCustomReleaseCheck({
        'releases': [
          {
            'version': '4.12.0',
            'artifacts': {'android_apk': '4.12.0/old.apk'},
          },
          {
            'version': '4.17.0',
            'artifacts': {'android_apk': '4.17.0/BonoDND-4.17.0.apk'},
          },
        ],
      }, appVersion);
      expect(result, isNotNull);
      expect(result!.status, UpdateCheckStatus.updateAvailable);
      expect(result.latestVersion, '4.17.0');
      expect(result.apkUrl, '$customBaseUrl/4.17.0/BonoDND-4.17.0.apk');
      expect(result.checksumUrl, '$customBaseUrl/4.17.0/SHA256SUMS');
    });

    test('custom source reports up to date and rejects missing apk path', () {
      final current = parseCustomReleaseCheck({
        'releases': [
          {
            'version': appVersion,
            'artifacts': {'android_apk': '$appVersion/app.apk'},
          },
        ],
      }, appVersion);
      expect(current!.status, UpdateCheckStatus.upToDate);

      final noApk = parseCustomReleaseCheck({
        'releases': [
          {'version': '9.0.0', 'artifacts': {}},
        ],
      }, appVersion);
      expect(noApk, isNull);
    });

    test('GitHub source requires the published checksum asset', () {
      final withSums = parseGitHubReleaseCheck({
        'tag_name': 'v9.0.0',
        'assets': [
          {
            'name': 'BonoDND-9.0.0.apk',
            'browser_download_url': 'https://x/a.apk',
          },
          {
            'name': 'SHA256SUMS',
            'browser_download_url': 'https://x/SHA256SUMS',
          },
        ],
      }, appVersion);
      expect(withSums.status, UpdateCheckStatus.updateAvailable);
      expect(withSums.checksumUrl, 'https://x/SHA256SUMS');

      final withoutSums = parseGitHubReleaseCheck({
        'tag_name': 'v9.0.0',
        'assets': [
          {
            'name': 'BonoDND-9.0.0.apk',
            'browser_download_url': 'https://x/a.apk',
          },
        ],
      }, appVersion);
      expect(withoutSums.status, UpdateCheckStatus.failed);
    });
  });

  group('SHA256SUMS parsing', () {
    const hash =
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

    test('matches plain and binary markers, with directories', () {
      final sums =
          '$hash  BonoDND-9.0.0.apk\n'
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa *other.aab\n';
      expect(checksumForApk(sums, 'BonoDND-9.0.0.apk'), hash);
      expect(checksumForApk(sums, 'missing.apk'), isNull);

      final prefixed = '$hash  build/BonoDND-9.0.0.apk\n';
      expect(checksumForApk(prefixed, 'bonodnd-9.0.0.apk'), hash);
      expect(
        apkFileNameFromUrl('https://x/4.14.0/BonoDND-4.14.0.apk'),
        'BonoDND-4.14.0.apk',
      );
    });
  });

  group('Update check flow', () {
    testWidgets('reports up to date, failure and skipped versions', (
      tester,
    ) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      SharedPreferences.setMockInitialValues({});
      final upToDate = await checkForUpdateResult(
        ctx,
        forceCheck: true,
        supportCheck: () async => true,
        clientFactory: () => MockClient(
          (request) async => request.url.host == 'api.github.com'
              ? http.Response(
                  jsonEncode({
                    'tag_name': 'v$appVersion',
                    'assets': <Map<String, String>>[],
                  }),
                  200,
                )
              : http.Response('unexpected request', 500),
        ),
      );
      expect(upToDate.status, UpdateCheckStatus.upToDate);

      final failed = await checkForUpdateResult(
        ctx,
        forceCheck: true,
        supportCheck: () async => true,
        clientFactory: () =>
            MockClient((_) async => http.Response('offline', 503)),
      );
      expect(failed.status, UpdateCheckStatus.failed);

      SharedPreferences.setMockInitialValues({
        skippedUpdateVersionKey: '9.0.0',
      });
      final skipped = await checkForUpdateResult(
        ctx,
        supportCheck: () async => true,
        clientFactory: () => MockClient(
          (request) async => request.url.host == 'api.github.com'
              ? http.Response(
                  jsonEncode({
                    'tag_name': 'v9.0.0',
                    'assets': [
                      {
                        'name': 'BonoDND-9.0.0.apk',
                        'browser_download_url': 'https://x/9.0.0/a.apk',
                      },
                      {
                        'name': 'SHA256SUMS',
                        'browser_download_url': 'https://x/9.0.0/SHA256SUMS',
                      },
                    ],
                  }),
                  200,
                )
              : http.Response('unexpected request', 500),
        ),
      );
      expect(skipped.status, UpdateCheckStatus.skipped);
      expect(skipped.latestVersion, '9.0.0');

      final prefs = await SharedPreferences.getInstance();
      await skipUpdateVersion('9.1.0', preferences: prefs);
      expect(await isUpdateVersionSkipped('9.1.0', preferences: prefs), isTrue);
      expect(
        await isUpdateVersionSkipped('9.0.0', preferences: prefs),
        isFalse,
      );
    });

    testWidgets('uses GitHub first and falls back to custom site on failure', (
      tester,
    ) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      final githubHosts = <String>[];
      SharedPreferences.setMockInitialValues({});
      final primary = await checkForUpdateResult(
        ctx,
        forceCheck: true,
        supportCheck: () async => true,
        clientFactory: () => MockClient((request) async {
          githubHosts.add(request.url.host);
          return http.Response(
            jsonEncode({
              'tag_name': 'v9.0.0',
              'assets': [
                {
                  'name': 'BonoDND-9.0.0.apk',
                  'browser_download_url': 'https://github.com/dl/a.apk',
                },
                {
                  'name': 'SHA256SUMS',
                  'browser_download_url': 'https://github.com/dl/SHA256SUMS',
                },
              ],
            }),
            200,
          );
        }),
      );
      expect(primary.status, UpdateCheckStatus.updateAvailable);
      expect(primary.apkUrl, 'https://github.com/dl/a.apk');
      expect(githubHosts, ['api.github.com']);

      SharedPreferences.setMockInitialValues({});
      final fallbackHosts = <String>[];
      final fallback = await checkForUpdateResult(
        ctx,
        forceCheck: true,
        supportCheck: () async => true,
        clientFactory: () => MockClient((request) async {
          fallbackHosts.add(request.url.host);
          if (request.url.host == 'api.github.com') {
            return http.Response('offline', 503);
          }
          return http.Response(
            jsonEncode({
              'releases': [
                {
                  'version': '9.0.0',
                  'artifacts': {'android_apk': '9.0.0/app.apk'},
                },
              ],
            }),
            200,
          );
        }),
      );
      expect(fallback.status, UpdateCheckStatus.updateAvailable);
      expect(fallback.latestVersion, '9.0.0');
      expect(fallback.apkUrl, '$customBaseUrl/9.0.0/app.apk');
      expect(fallbackHosts, ['api.github.com', 'dnd.bonodnd.de']);
    });

    testWidgets('unsupported platform returns unsupported without network', (
      tester,
    ) async {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      final result = await checkForUpdateResult(
        ctx,
        forceCheck: true,
        supportCheck: () async => false,
        clientFactory: () =>
            MockClient((_) async => throw StateError('should not be called')),
      );
      expect(result.status, UpdateCheckStatus.unsupported);
    });
  });
}
