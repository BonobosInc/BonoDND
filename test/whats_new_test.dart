import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/whats_new_service.dart';
import 'package:dnd/configs/changelog.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:dnd/views/whats_new_page.dart';

Widget _testApp(
  Widget home, {
  bool dark = true,
  double textScale = 1.0,
  Locale locale = const Locale('en'),
  GlobalKey<NavigatorState>? navigatorKey,
}) {
  return MaterialApp(
    navigatorKey: navigatorKey,
    locale: locale,
    builder: textScale == 1.0
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child ?? const SizedBox.shrink(),
          ),
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('App version', () {
    test('matches pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(
        r'^version:\s*([^\s#]+)',
        multiLine: true,
      ).firstMatch(pubspec);
      expect(match, isNotNull);
      expect(match!.group(1), appVersion);
    });

    test('compares dotted versions numerically', () {
      expect(compareAppVersions('4.7.0', '4.6.9'), greaterThan(0));
      expect(compareAppVersions('4.10.0', '4.9.9'), greaterThan(0));
      expect(compareAppVersions('4.7', '4.7.0'), 0);
      expect(compareAppVersions('4.6.0', '4.7.0'), lessThan(0));
    });
  });

  group('Changelog data', () {
    test('contains localized entries for the current release', () {
      final release = changelogForVersion(appVersion);
      expect(release, isNotNull);
      expect(release!.version, '4.16.1');
      expect(release.entries, isNotEmpty);
      expect(release.entriesFor(ChangelogCategory.fixes), isNotEmpty);
      for (final entry in release.entries) {
        expect(entry.de.trim(), isNotEmpty);
        expect(entry.en.trim(), isNotEmpty);
      }
      expect(changelogForVersion('0.0.0'), isNull);
    });

    test('keeps grouped feature, improvement and fix entries for 4.14.0', () {
      final release = changelogForVersion('4.14.0');
      expect(release, isNotNull);
      expect(release!.entriesFor(ChangelogCategory.features), isNotEmpty);
      expect(release.entriesFor(ChangelogCategory.improvements), isNotEmpty);
      expect(release.entriesFor(ChangelogCategory.fixes), isNotEmpty);
    });

    test('backfills tagged release history through 1.0.3', () {
      expect(changelogReleases.length, greaterThanOrEqualTo(44));
      final versions = [
        for (final release in changelogReleases) release.version,
      ];
      expect(versions.toSet().length, versions.length);
      for (var i = 1; i < versions.length; i++) {
        expect(
          compareAppVersions(versions[i - 1], versions[i]),
          greaterThan(0),
          reason: 'changelogReleases should stay newest-first',
        );
      }
      expect(
        versions,
        containsAll([
          '4.16.1',
          '4.16.0',
          '4.15.0',
          '4.14.1',
          '4.14.0',
          '4.13.0',
          '4.12.3',
          '4.12.2',
          '4.12.1',
          '4.12.0',
          '4.11.0',
          '4.10.0',
          '4.9.1',
          '4.7.0',
          '4.6.0',
          '3.0.0',
          '2.0.0',
          '1.0.3',
        ]),
      );
      for (final release in changelogReleases) {
        expect(release.entries, isNotEmpty, reason: release.version);
        for (final entry in release.entries) {
          expect(entry.de.trim(), isNotEmpty);
          expect(entry.en.trim(), isNotEmpty);
        }
      }
    });
  });

  group('WhatsNew evaluation', () {
    final release = ChangelogRelease(
      version: '4.7.0',
      entries: const [
        ChangelogEntry(
          category: ChangelogCategory.features,
          de: 'Neu',
          en: 'New',
        ),
      ],
    );

    test('fresh install stores baseline without showing', () {
      final result = evaluateWhatsNew(
        storedVersion: null,
        currentVersion: '4.7.0',
        hasExistingInstall: false,
        release: release,
      );
      expect(result.shouldPersistVersion, isTrue);
      expect(result.releaseToShow, isNull);
    });

    test('existing install without stored version shows release once', () {
      final result = evaluateWhatsNew(
        storedVersion: null,
        currentVersion: '4.7.0',
        hasExistingInstall: true,
        release: release,
      );
      expect(result.shouldPersistVersion, isTrue);
      expect(result.releaseToShow, same(release));
    });

    test('newer version shows matching release', () {
      final result = evaluateWhatsNew(
        storedVersion: '4.6.0',
        currentVersion: '4.7.0',
        hasExistingInstall: true,
        release: release,
      );
      expect(result.shouldPersistVersion, isTrue);
      expect(result.releaseToShow, same(release));
    });

    test('same or downgraded version does nothing', () {
      final same = evaluateWhatsNew(
        storedVersion: '4.7.0',
        currentVersion: '4.7.0',
        hasExistingInstall: true,
        release: release,
      );
      expect(same.shouldPersistVersion, isFalse);
      expect(same.releaseToShow, isNull);

      final downgrade = evaluateWhatsNew(
        storedVersion: '4.8.0',
        currentVersion: '4.7.0',
        hasExistingInstall: true,
        release: release,
      );
      expect(downgrade.shouldPersistVersion, isFalse);
      expect(downgrade.releaseToShow, isNull);
    });

    test('newer version without release still updates stored version', () {
      final result = evaluateWhatsNew(
        storedVersion: '4.6.0',
        currentVersion: '4.8.0',
        hasExistingInstall: true,
        release: null,
      );
      expect(result.shouldPersistVersion, isTrue);
      expect(result.releaseToShow, isNull);
    });
  });

  group('Existing install detection', () {
    test('checks database existence without creating it', () async {
      final dir = await Directory.systemTemp.createTemp('dnd_welcome_db_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final dbPath = p.join(dir.path, 'characters.db');
      final manager = ProfileManager(databasePathOverride: dbPath);

      expect(await manager.hasExistingAppDatabase(), isFalse);
      File(dbPath).writeAsStringSync('');
      expect(await manager.hasExistingAppDatabase(), isTrue);
    });
  });

  group('WhatsNew startup service', () {
    testWidgets('fresh install stores baseline without navigating', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _testApp(
          const Scaffold(body: Text('Home')),
          navigatorKey: navigatorKey,
        ),
      );
      await tester.pumpAndSettle();

      await showWhatsNewIfNeeded(
        navigatorKey.currentState!,
        currentVersion: '4.7.0',
        hasExistingInstall: false,
      );
      await tester.pump();
      expect(find.byType(WhatsNewPage), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(whatsNewLastVersionKey), '4.7.0');
    });

    testWidgets('existing install shows release only once per version', (
      tester,
    ) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _testApp(
          const Scaffold(body: Text('Home')),
          navigatorKey: navigatorKey,
        ),
      );
      await tester.pumpAndSettle();

      final presentation = showWhatsNewIfNeeded(
        navigatorKey.currentState!,
        currentVersion: '4.7.0',
        hasExistingInstall: true,
      );
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewPage), findsOneWidget);
      expect(find.text("What's New"), findsOneWidget);
      expect(find.text('v4.7.0'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      final prefsWhileOpen = await SharedPreferences.getInstance();
      expect(prefsWhileOpen.getString(whatsNewLastVersionKey), isNull);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      await presentation;
      expect(find.byType(WhatsNewPage), findsNothing);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(whatsNewLastVersionKey), '4.7.0');

      await showWhatsNewIfNeeded(
        navigatorKey.currentState!,
        currentVersion: '4.7.0',
        hasExistingInstall: true,
      );
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewPage), findsNothing);
    });

    testWidgets('skips versions without a changelog entry', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        _testApp(
          const Scaffold(body: Text('Home')),
          navigatorKey: navigatorKey,
        ),
      );
      await tester.pumpAndSettle();

      await showWhatsNewIfNeeded(
        navigatorKey.currentState!,
        currentVersion: '9.9.9',
        hasExistingInstall: true,
      );
      await tester.pump();
      expect(find.byType(WhatsNewPage), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(whatsNewLastVersionKey), '9.9.9');
    });
  });

  group('WhatsNew page', () {
    testWidgets('renders localized sections, version and Got it button', (
      tester,
    ) async {
      final release = changelogForVersion('4.11.0')!;
      await tester.pumpWidget(_testApp(WhatsNewPage(release: release)));
      await tester.pumpAndSettle();

      expect(find.text("What's New"), findsOneWidget);
      expect(find.text('v4.11.0'), findsOneWidget);
      expect(find.text('New Features'), findsOneWidget);
      expect(find.text('Improvements'), findsOneWidget);
      expect(find.text('Bug Fixes'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      expect(
        find.text(
          'The Weapons, Spells and Equipment tabs now share a redesigned interface with summary headers, labeled add/import actions, search, adaptive cards, detail sheets and sectioned editor forms.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders German copy and omits empty categories', (
      tester,
    ) async {
      const release = ChangelogRelease(
        version: '1.0.0',
        entries: [
          ChangelogEntry(
            category: ChangelogCategory.features,
            de: 'Etwas Neues',
            en: 'Something new',
          ),
        ],
      );
      await tester.pumpWidget(
        _testApp(
          const WhatsNewPage(release: release),
          locale: const Locale('de'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Was ist neu'), findsOneWidget);
      expect(find.text('Neue Funktionen'), findsOneWidget);
      expect(find.text('Etwas Neues'), findsOneWidget);
      expect(find.text('Verbesserungen'), findsNothing);
      expect(find.text('Fehlerbehebungen'), findsNothing);
      expect(find.text('Verstanden'), findsOneWidget);
    });

    testWidgets('stays overflow-free on compact screens with larger text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _testApp(
          WhatsNewPage(release: changelogForVersion('4.11.0')!),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("What's New"), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Got it pops the page', (tester) async {
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => WhatsNewPage(
                          release: changelogForVersion('4.11.0')!,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewPage), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('WhatsNew history page', () {
    testWidgets(
      'shows current expanded, older collapsed, and expands history',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_testApp(const WhatsNewHistoryPage()));
        await tester.pumpAndSettle();

        expect(find.text('Version History'), findsOneWidget);
        expect(find.text('Current'), findsOneWidget);
        expect(find.text('v4.16.1'), findsOneWidget);
        expect(
          find.text(
            'Update checks now fetch releases from GitHub first and fall back to dnd.bonodnd.de only when GitHub is unavailable or has no installable release.',
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Backups now show your phone or computer name instead of random labels such as “Android 4869”; you can set a custom device name in Settings, and the new name is also displayed for older backups from that device on other devices.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Local backups and restore: BonoDND creates versioned `.dndbackup` packages containing the character database, compendium database, note media and selected settings, including automatic backups, retention rules and full restore with automatic relaunch.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Fixed an issue on Samsung tablets with the Taskbar where the last items in scrollable lists, such as Version History, could be hidden behind the Taskbar. Lists, fixed action bars, and the image viewer now account for system bars and display cutouts, and spacing beneath floating action buttons was corrected.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Game sessions are now more reliable with stable player IDs, server-owned turns, disconnect and host-ended detection, verified joins, manual IP connections and clearer lobby status.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Trackers now have inline plus/minus controls on each card, show current and maximum values with a small rest-cadence icon, and clamp increases at the maximum.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Android builds now come as separate Play Store and sideload flavors: the Play bundle has in-app update checks disabled, while the APK keeps automatic updates enabled.',
          ),
          findsNothing,
        );
        expect(
          find.text(
            'Automated tests and SHA-256 checksums for every release package are now part of publishing, while Android, AppImage and Linux packages continue to be built automatically.',
          ),
          findsNothing,
        );
        final olderRelease = find.byKey(
          const ValueKey('whats-new-history-4.9.0'),
        );
        expect(olderRelease, findsOneWidget);
        expect(find.text('v1.0.3'), findsOneWidget);
        expect(
          find.text(
            'New dice roller with genuine random rolls for d4–d100, mixed dice pools, modifiers, advantage/disadvantage, temporary adjustments and animated results.',
          ),
          findsNothing,
        );

        await tester.ensureVisible(olderRelease);
        await tester.pumpAndSettle();
        await tester.tap(olderRelease);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'New dice roller with genuine random rolls for d4–d100, mixed dice pools, modifiers, advantage/disadvantage, temporary adjustments and animated results.',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('stays localized and overflow-free on compact screens', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _testApp(
          const WhatsNewHistoryPage(),
          locale: const Locale('de'),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Versionsverlauf'), findsOneWidget);
      expect(find.text('Aktuell'), findsOneWidget);
      expect(find.text('Änderungen: 6'), findsWidgets);
      expect(
        find.byKey(const ValueKey('whats-new-history-4.9.0')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Settings What\'s New entry', () {
    testWidgets('opens the version history page', (tester) async {
      await tester.pumpWidget(_testApp(const SettingsPage()));
      await tester.pumpAndSettle();

      final whatsNewTile = find.text("What's New");
      expect(whatsNewTile, findsOneWidget);
      await tester.ensureVisible(whatsNewTile);
      await tester.tap(whatsNewTile);
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewHistoryPage), findsOneWidget);
      expect(find.text('Version History'), findsOneWidget);
      expect(find.text('v4.11.0'), findsOneWidget);
      expect(find.byType(WhatsNewPage), findsNothing);
    });
  });
}
