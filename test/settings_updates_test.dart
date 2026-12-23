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
}
