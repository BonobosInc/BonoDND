import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/main.dart' show appLocale, isDarkMode;
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:dnd/configs/app_links.dart';
import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/widgets/dnd_components.dart';

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: DndTheme.dark(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('de'), Locale('en')],
    home: home,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    isDarkMode.value = true;
    appLocale.value = const Locale('en');
    appUnits.value = UnitSystem.imperial;
  });

  tearDown(() {
    appUnits.value = UnitSystem.imperial;
  });

  testWidgets('update section is shown when update checks are enabled', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SettingsPage(showUpdateChecks: true)));
    await tester.pumpAndSettle();

    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('Check for Updates'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('App Status'), findsNothing);
    expect(find.text('Share BonoDND'), findsOneWidget);
  });

  testWidgets('update section is hidden when update checks are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SettingsPage(showUpdateChecks: false)));
    await tester.pumpAndSettle();

    expect(find.text('Updates'), findsNothing);
    expect(find.text('Check for Updates'), findsNothing);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('App Status'), findsNothing);
    expect(find.text('Share BonoDND'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
  });

  testWidgets('tapping the theme row toggles dark mode (L-5)', (tester) async {
    await tester.pumpWidget(_app(const SettingsPage(showUpdateChecks: false)));
    await tester.pumpAndSettle();

    expect(isDarkMode.value, isTrue);
    await tester.tap(find.byKey(const ValueKey('settings-theme-row')));
    await tester.pumpAndSettle();
    expect(isDarkMode.value, isFalse);
    await tester.tap(find.byKey(const ValueKey('settings-theme-row')));
    await tester.pumpAndSettle();
    expect(isDarkMode.value, isTrue);
  });

  testWidgets('manual update check shows busy then up-to-date feedback', (
    tester,
  ) async {
    final completer = Completer<UpdateCheckResult>();
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: true,
          updateChecker: (_) => completer.future,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Check for Updates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for Updates'));
    await tester.pump();
    expect(find.text('Checking for updates...'), findsOneWidget);
    expect(find.byType(DndCircularProgressIndicator), findsOneWidget);

    completer.complete(const UpdateCheckResult.upToDate());
    await tester.pumpAndSettle();
    expect(find.text("You're up to date."), findsOneWidget);
    expect(find.byType(DndCircularProgressIndicator), findsNothing);
  });

  testWidgets('manual update check failure surfaces an error', (tester) async {
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: true,
          updateChecker: (_) async => const UpdateCheckResult.failed(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Check for Updates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for Updates'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "Couldn't check for updates. Check your connection and try again.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('update section is hidden while support is unknown on desktop', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Updates'), findsNothing);
    expect(find.text('Check for Updates'), findsNothing);
  });

  testWidgets('units dropdown switches to metric and persists the choice', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SettingsPage(showUpdateChecks: false)));
    await tester.pumpAndSettle();

    expect(find.text('Units'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settings-units-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metric (m, kg)').last);
    await tester.pumpAndSettle();

    expect(appUnits.value, UnitSystem.metric);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(unitSystemPrefKey), 'metric');
  });

  testWidgets('share row shares app link and confirms desktop copy fallback', (
    tester,
  ) async {
    String? sharedMessage;
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: false,
          shareApp: (message) async {
            sharedMessage = message;
            return AppShareOutcome.copied;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('settings-share-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(sharedMessage, contains(playStoreListingUrl));
    expect(sharedMessage, contains('BonoDND'));
    expect(find.text('Link copied to clipboard'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('share row reports shared outcome without clipboard toast', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: false,
          shareApp: (_) async => AppShareOutcome.shared,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('settings-share-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.text('Link copied to clipboard'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('share failure surfaces a localized error', (tester) async {
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: false,
          shareApp: (_) async => throw StateError('share failed'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('settings-share-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(
      find.text('Could not share BonoDND. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('Rate row is Android-only and opens the store action', (
    tester,
  ) async {
    var opens = 0;
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: false,
          isAndroid: true,
          rateApp: () async {
            opens++;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('settings-rate-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(find.text('Rate BonoDND'), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(opens, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _app(const SettingsPage(showUpdateChecks: false, isAndroid: false)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rate BonoDND'), findsNothing);
    expect(find.byKey(const ValueKey('settings-rate-row')), findsNothing);
  });

  testWidgets('Rate failure surfaces a localized error', (tester) async {
    await tester.pumpWidget(
      _app(
        SettingsPage(
          showUpdateChecks: false,
          isAndroid: true,
          rateApp: () async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('settings-rate-row'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open the Play Store. Please try again.'),
      findsOneWidget,
    );
  });
}
