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
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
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
    test('contains grouped entries for the current release', () {
      final release = changelogForVersion(appVersion);
      expect(release, isNotNull);
      expect(release!.version, '4.8.0');
      expect(release.entriesFor(ChangelogCategory.features), isNotEmpty);
      expect(release.entriesFor(ChangelogCategory.improvements), isNotEmpty);
      expect(release.entriesFor(ChangelogCategory.fixes), isNotEmpty);
      for (final entry in release.entries) {
        expect(entry.de.trim(), isNotEmpty);
        expect(entry.en.trim(), isNotEmpty);
      }
      expect(changelogForVersion('0.0.0'), isNull);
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
      final release = changelogForVersion('4.8.0')!;
      await tester.pumpWidget(_testApp(WhatsNewPage(release: release)));
      await tester.pumpAndSettle();

      expect(find.text("What's New"), findsOneWidget);
      expect(find.text('v4.8.0'), findsOneWidget);
      expect(find.text('New Features'), findsOneWidget);
      expect(find.text('Improvements'), findsOneWidget);
      expect(find.text('Bug Fixes'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      expect(
        find.text(
          'New Character Creator with a guided 9-step wizard, structured class, race, background and feat data, spell quotas, equipment loadouts and a review screen.',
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
          WhatsNewPage(release: changelogForVersion('4.8.0')!),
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
                          release: changelogForVersion('4.8.0')!,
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

  group('Settings What\'s New entry', () {
    testWidgets('opens the current release notes', (tester) async {
      await tester.pumpWidget(_testApp(const SettingsPage()));
      await tester.pumpAndSettle();

      final whatsNewTile = find.text("What's New");
      expect(whatsNewTile, findsOneWidget);
      await tester.ensureVisible(whatsNewTile);
      await tester.tap(whatsNewTile);
      await tester.pumpAndSettle();
      expect(find.byType(WhatsNewPage), findsOneWidget);
      expect(find.text('v4.8.0'), findsOneWidget);
    });
  });
}
