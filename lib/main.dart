import 'dart:io';

import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/whats_new_service.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/configs/units.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'views/profile_home_screen.dart';
import 'configs/colours.dart';
import 'theme/dnd_theme.dart';
import 'widgets/dnd_components.dart';

import 'package:flutter/services.dart';
import 'package:window_size/window_size.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

ValueNotifier<bool> isDarkMode = ValueNotifier(true);
ValueNotifier<Locale> appLocale = ValueNotifier(const Locale('de'));
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await cleanupPendingApk();

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    setWindowTitle('BonoDND');
    setWindowMinSize(const Size(400, 700));
  }

  await AppColors.loadThemePreference();
  isDarkMode.value = AppColors.isDarkMode;

  await _loadSavedLocale();
  await loadUnitsPreference();

  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final hasExistingInstall = await ProfileManager().hasExistingAppDatabase();

  WikiParser wikiParser = WikiParser();
  await wikiParser.loadXml();

  runApp(DNDApp(wikiParser: wikiParser));

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final context = navigatorKey.currentContext;
    final navigator = navigatorKey.currentState;
    if (context == null || navigator == null) return;
    final deviceType = getDeviceType(context);
    if (deviceType == 'phone') {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    }
    await showWhatsNewIfNeeded(
      navigator,
      hasExistingInstall: hasExistingInstall,
    );
    final updateContext = navigatorKey.currentContext;
    if (updateContext != null && updateContext.mounted) {
      checkForUpdate(updateContext);
    }
  });
}

Future<void> _loadSavedLocale() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString('locale');
  if (saved != null) {
    appLocale.value = Locale(saved);
    return;
  }
  final system = WidgetsBinding.instance.platformDispatcher.locale.languageCode
      .toLowerCase();
  appLocale.value = Locale(system == 'en' ? 'en' : 'de');
}

Future<void> saveLocale(Locale locale) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('locale', locale.languageCode);
}

String getDeviceType(BuildContext context) {
  final data = MediaQuery.of(context);
  return data.size.shortestSide < 600 ? 'phone' : 'tablet';
}

class DNDApp extends StatelessWidget {
  final WikiParser wikiParser;

  const DNDApp({super.key, required this.wikiParser});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        AppColors.toggleTheme(isDark);

        return ValueListenableBuilder<Locale>(
          valueListenable: appLocale,
          builder: (context, locale, _) {
            return MaterialApp(
              navigatorKey: navigatorKey,
              navigatorObservers: [homeRouteObserver],
              title: 'DND App',
              locale: locale,
              theme: DndTheme.light(),
              darkTheme: DndTheme.dark(),
              themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
              builder: (context, child) =>
                  DndBackdrop(child: child ?? const SizedBox.shrink()),
              home: ProfileHomeScreen(wikiParser: wikiParser),
              debugShowCheckedModeBanner: false,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('de'), Locale('en')],
            );
          },
        );
      },
    );
  }
}
