import 'package:material_ui/material_ui.dart';

/// Central spacing scale for the whole application.
class DndSpacing {
  const DndSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
}

/// Central corner radius scale.
class DndRadius {
  const DndRadius._();

  static const double xs = 6;
  static const double sm = 10;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 999;
}

/// Dungeons & Dragons inspired palette.
///
/// Dark is the primary direction: deep charcoal, dark slate and antique gold.
/// Light is an intentional parchment / stone variant that derives from the
/// same semantic tokens.
class DndPalette {
  final bool isDark;

  // Surfaces
  final Color background;
  final Color backgroundDeep;
  final Color surface;
  final Color surfaceAlt;
  final Color card;
  final Color cardElevated;
  final Color border;
  final Color borderStrong;
  final Color divider;

  // Accents
  final Color gold;
  final Color goldBright;
  final Color bronze;
  final Color onGold;

  // Text
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // Semantic
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color health;
  final Color damage;
  final Color tempHealth;

  // Fantasy category accents
  final Color accentPurple;
  final Color accentOrange;
  final Color accentTeal;
  final Color accentYellow;
  final Color accentPink;
  final Color accentCyan;
  final Color sessionHost;
  final Color sessionJoin;

  final Color shadow;
  final Color glow;

  const DndPalette({
    required this.isDark,
    required this.background,
    required this.backgroundDeep,
    required this.surface,
    required this.surfaceAlt,
    required this.card,
    required this.cardElevated,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.gold,
    required this.goldBright,
    required this.bronze,
    required this.onGold,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.health,
    required this.damage,
    required this.tempHealth,
    required this.accentPurple,
    required this.accentOrange,
    required this.accentTeal,
    required this.accentYellow,
    required this.accentPink,
    required this.accentCyan,
    required this.sessionHost,
    required this.sessionJoin,
    required this.shadow,
    required this.glow,
  });

  static const DndPalette dark = DndPalette(
    isDark: true,
    background: Color(0xFF151719),
    backgroundDeep: Color(0xFF0F1113),
    surface: Color(0xFF202429),
    surfaceAlt: Color(0xFF1B1E22),
    card: Color(0xFF292D32),
    cardElevated: Color(0xFF2F343A),
    border: Color(0xFF3A3F45),
    borderStrong: Color(0xFF4B5159),
    divider: Color(0xFF34383E),
    gold: Color(0xFFC5A45B),
    goldBright: Color(0xFFE0C586),
    bronze: Color(0xFF987442),
    onGold: Color(0xFF1A1611),
    textPrimary: Color(0xFFF0E8D8),
    textSecondary: Color(0xFFB6AD9D),
    textMuted: Color(0xFFA8A092),
    success: Color(0xFF72B183),
    warning: Color(0xFFD9A441),
    error: Color(0xFFE2868A),
    info: Color(0xFF7BA2C4),
    health: Color(0xFF72B183),
    damage: Color(0xFFE2868A),
    tempHealth: Color(0xFF7BA2C4),
    accentPurple: Color(0xFFB199CE),
    accentOrange: Color(0xFFCE9455),
    accentTeal: Color(0xFF68ADA3),
    accentYellow: Color(0xFFD3B262),
    accentPink: Color(0xFFD092A4),
    accentCyan: Color(0xFF76A8C0),
    sessionHost: Color(0xFFB199CE),
    sessionJoin: Color(0xFF68ADA3),
    shadow: Color(0xFF000000),
    glow: Color(0xFFC5A45B),
  );

  static const DndPalette light = DndPalette(
    isDark: false,
    background: Color(0xFFF4EEE2),
    backgroundDeep: Color(0xFFE9DFCC),
    surface: Color(0xFFEBE2D2),
    surfaceAlt: Color(0xFFEFE7D8),
    card: Color(0xFFFBF7EE),
    cardElevated: Color(0xFFFFFDF8),
    border: Color(0xFFD6C9B4),
    borderStrong: Color(0xFFB9A88C),
    divider: Color(0xFFDED3C0),
    gold: Color(0xFF7A5B25),
    goldBright: Color(0xFF8F6E2E),
    bronze: Color(0xFF6E5129),
    onGold: Color(0xFFFFF9EE),
    textPrimary: Color(0xFF2A2420),
    textSecondary: Color(0xFF5C5247),
    textMuted: Color(0xFF6A6053),
    success: Color(0xFF336B47),
    warning: Color(0xFF805617),
    error: Color(0xFFA8434A),
    info: Color(0xFF355F7E),
    health: Color(0xFF336B47),
    damage: Color(0xFFA8434A),
    tempHealth: Color(0xFF355F7E),
    accentPurple: Color(0xFF6F5591),
    accentOrange: Color(0xFF7C4D1C),
    accentTeal: Color(0xFF336660),
    accentYellow: Color(0xFF7A5F1E),
    accentPink: Color(0xFF8F4E61),
    accentCyan: Color(0xFF3E6A82),
    sessionHost: Color(0xFF6F5591),
    sessionJoin: Color(0xFF336660),
    shadow: Color(0xFF5A4A32),
    glow: Color(0xFFC5A45B),
  );

  static DndPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static DndPalette forMode(bool isDark) => isDark ? dark : light;

  /// Very subtle page backdrop: warm glow from the top-left corner fading
  /// into a slightly deeper base tone at the bottom-right.
  LinearGradient get pageGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.alphaBlend(glow.withValues(alpha: isDark ? 0.07 : 0.08), background),
          background,
          backgroundDeep,
        ],
        stops: const [0.0, 0.45, 1.0],
      );

  /// Subtle raised surface gradient used by cards and dialogs.
  LinearGradient get surfaceGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cardElevated, card],
      );

  /// Gold hairline gradient used for ornamental dividers.
  LinearGradient get goldHairline => LinearGradient(
        colors: [
          gold.withValues(alpha: 0.0),
          gold.withValues(alpha: 0.7),
          gold.withValues(alpha: 0.0),
        ],
      );

  Color get shadowSoft => shadow.withValues(alpha: isDark ? 0.28 : 0.10);
  Color get overlay => isDark
      ? const Color(0xCC0B0D0F)
      : const Color(0x996B5A3E);
}
