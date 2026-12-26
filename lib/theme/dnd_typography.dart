import 'package:material_ui/material_ui.dart';

/// Semantic typography tokens for the whole application.
///
/// Colors are intentionally omitted so widgets pair these styles with
/// [DndPalette] text and accent tokens. All micro/caption tokens use at least
/// 12 logical pixels to keep dense metadata readable.
class DndTypography {
  const DndTypography._();

  static const String sansFamily = 'Inter';
  static const String displayFamily = 'Cinzel';

  // Display and heading roles (Cinzel).
  static const TextStyle displayLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: 0.6,
  );
  static const TextStyle displayMedium = TextStyle(
    fontFamily: displayFamily,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: 0.5,
  );
  static const TextStyle displaySmall = TextStyle(
    fontFamily: displayFamily,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.4,
  );
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.22,
    letterSpacing: 0.35,
  );
  static const TextStyle headlineMedium = TextStyle(
    fontFamily: displayFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0.3,
  );
  static const TextStyle headlineSmall = TextStyle(
    fontFamily: displayFamily,
    fontSize: 19,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.3,
  );
  static const TextStyle titleLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.3,
  );
  static const TextStyle appBarTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.35,
  );
  static const TextStyle titleCard = TextStyle(
    fontFamily: displayFamily,
    fontSize: 16.5,
    fontWeight: FontWeight.w600,
    height: 1.22,
    letterSpacing: 0.3,
  );

  // Titles, body copy and controls (Inter).
  static const TextStyle titleMedium = TextStyle(
    fontFamily: sansFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.1,
  );
  static const TextStyle titleCompact = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.1,
  );
  static const TextStyle titleSmall = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.1,
  );
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: sansFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );
  static const TextStyle bodyCompact = TextStyle(
    fontFamily: sansFamily,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0.1,
  );
  static const TextStyle bodySmall = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );
  static const TextStyle button = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.2,
  );
  static const TextStyle labelLarge = TextStyle(
    fontFamily: sansFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.2,
  );
  static const TextStyle labelMedium = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.35,
    letterSpacing: 0.2,
  );
  static const TextStyle labelSmall = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0.3,
  );

  // Dense metadata and micro copy. Never below 12 logical pixels.
  static const TextStyle caption = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.35,
    letterSpacing: 0.1,
  );
  static const TextStyle captionStrong = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.15,
  );
  static const TextStyle meta = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0.1,
  );
  static const TextStyle overline = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: 0.5,
  );
  static const TextStyle badge = TextStyle(
    fontFamily: sansFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.2,
  );
}
