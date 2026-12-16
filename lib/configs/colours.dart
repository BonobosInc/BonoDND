import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/theme/dnd_palette.dart';

/// Legacy colour facade kept for the many existing `AppColors.*` call sites.
///
/// Every getter now resolves to the centralized [DndPalette], so untouched
/// screens immediately inherit the new design language while the redesign is
/// rolled out screen by screen.
class AppColors {
  static bool isDarkMode = true;

  static Future<void> loadThemePreference() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    isDarkMode = prefs.getBool('isDarkMode') ?? true;
  }

  static Future<void> saveThemePreference(bool darkMode) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', darkMode);
  }

  static DndPalette get palette => DndPalette.forMode(isDarkMode);

  static Color get primaryColor => palette.background;
  static Color get appBarColor => palette.surface;
  static Color get cardColor => palette.card;
  static Color get borderColor => palette.border;
  static Color get dividerColor => palette.divider;
  static Color get textColorLight => palette.textPrimary;
  static Color get textColorDark => palette.textSecondary;
  static Color get warningColor => palette.error;

  static Color get missingHealth => palette.damage;
  static Color get currentHealth => palette.health;
  static Color get tempHealth => palette.tempHealth;

  // Dialog / modal colors
  static Color get dialogBackground => palette.cardElevated;
  static Color get dialogTitleText => palette.textPrimary;
  static Color get dialogContentText => palette.textSecondary;
  static Color get dialogButtonText => palette.gold;

  // Category accents
  static Color get accentPurple => palette.accentPurple;
  static Color get accentOrange => palette.accentOrange;
  static Color get accentTeal => palette.accentTeal;
  static Color get accentYellow => palette.accentYellow;
  static Color get accentPink => palette.accentPink;
  static Color get accentCyan => palette.accentCyan;

  // Session accents
  static Color get sessionHost => palette.sessionHost;
  static Color get sessionJoin => palette.sessionJoin;

  static void toggleTheme(bool darkMode) async {
    isDarkMode = darkMode;
    await saveThemePreference(darkMode);
  }
}
