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
    expect(find.text('App Status'), findsOneWidget);
  });

  testWidgets('update section is hidden when update checks are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SettingsPage(showUpdateChecks: false)));
    await tester.pumpAndSettle();

    expect(find.text('Updates'), findsNothing);
    expect(find.text('Check for Updates'), findsNothing);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('App Status'), findsOneWidget);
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
}
