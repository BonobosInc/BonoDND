import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';

/// Builds the central [ThemeData] for both dark and light mode from
/// [DndPalette]. Every reusable component style lives here so screens only
/// express layout and intent.
class DndTheme {
  const DndTheme._();

  static ThemeData dark() => _build(DndPalette.dark);
  static ThemeData light() => _build(DndPalette.light);

  static TextStyle _inter(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle _cinzel(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? height,
    double letterSpacing = 0.3,
  }) => TextStyle(
    fontFamily: 'Cinzel',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextTheme _textTheme(DndPalette p) {
    return TextTheme(
      displayLarge: _cinzel(
        34,
        weight: FontWeight.w700,
        color: p.textPrimary,
        height: 1.15,
        letterSpacing: 0.6,
      ),
      displayMedium: _cinzel(
        30,
        weight: FontWeight.w700,
        color: p.textPrimary,
        height: 1.18,
        letterSpacing: 0.5,
      ),
      displaySmall: _cinzel(
        26,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.2,
        letterSpacing: 0.4,
      ),
      headlineLarge: _cinzel(
        24,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.22,
        letterSpacing: 0.35,
      ),
      headlineMedium: _cinzel(
        22,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.25,
        letterSpacing: 0.3,
      ),
      headlineSmall: _cinzel(
        19,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.3,
        letterSpacing: 0.3,
      ),
      titleLarge: _cinzel(
        18,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.3,
        letterSpacing: 0.3,
      ),
      titleMedium: _inter(
        16,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.35,
        letterSpacing: 0.1,
      ),
      titleSmall: _inter(
        14,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.35,
        letterSpacing: 0.1,
      ),
      bodyLarge: _inter(16, color: p.textPrimary, height: 1.5),
      bodyMedium: _inter(14, color: p.textPrimary, height: 1.5),
      bodySmall: _inter(12.5, color: p.textSecondary, height: 1.45),
      labelLarge: _inter(
        14,
        weight: FontWeight.w600,
        color: p.textPrimary,
        letterSpacing: 0.2,
      ),
      labelMedium: _inter(
        12.5,
        weight: FontWeight.w500,
        color: p.textSecondary,
        letterSpacing: 0.2,
      ),
      labelSmall: _inter(
        11,
        weight: FontWeight.w500,
        color: p.textMuted,
        letterSpacing: 0.3,
      ),
    );
  }

  static InputDecorationTheme _inputTheme(DndPalette p) {
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(DndRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceAlt,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: _inter(14, color: p.textMuted),
      labelStyle: _inter(14, color: p.textSecondary),
      floatingLabelStyle: _inter(12.5, weight: FontWeight.w600, color: p.gold),
      helperStyle: _inter(12, color: p.textMuted),
      helperMaxLines: 3,
      errorStyle: _inter(12, weight: FontWeight.w500, color: p.error),
      errorMaxLines: 3,
      prefixStyle: _inter(14, color: p.textSecondary),
      suffixStyle: _inter(14, color: p.textSecondary),
      prefixIconColor: p.textMuted,
      suffixIconColor: p.textSecondary,
      iconColor: p.textMuted,
      border: outline(p.border),
      enabledBorder: outline(p.border),
      focusedBorder: outline(p.gold, 1.4),
      errorBorder: outline(p.error),
      focusedErrorBorder: outline(p.error, 1.4),
      disabledBorder: outline(p.border.withValues(alpha: 0.5)),
      counterStyle: _inter(11, color: p.textMuted),
    );
  }

  static ButtonStyle _buttonStyle(
    DndPalette p, {
    required Color background,
    required Color foreground,
    Color? disabledBackground,
    Color? disabledForeground,
    BorderSide? side,
    double radius = DndRadius.md,
  }) {
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return disabledBackground ?? background.withValues(alpha: 0.3);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed)) {
          return Color.alphaBlend(
            p.goldBright.withValues(alpha: 0.14),
            background,
          );
        }
        return background;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return disabledForeground ?? foreground.withValues(alpha: 0.5);
        }
        return foreground;
      }),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return foreground.withValues(alpha: 0.14);
        }
        if (states.contains(WidgetState.hovered)) {
          return foreground.withValues(alpha: 0.07);
        }
        if (states.contains(WidgetState.focused)) {
          return foreground.withValues(alpha: 0.10);
        }
        return null;
      }),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: side ?? BorderSide.none,
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        _inter(14.5, weight: FontWeight.w600, letterSpacing: 0.2),
      ),
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return foreground.withValues(alpha: 0.5);
        }
        return foreground;
      }),
    );
  }

  static ThemeData _build(DndPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: p.gold,
          brightness: brightness,
        ).copyWith(
          primary: p.gold,
          onPrimary: p.onGold,
          secondary: p.bronze,
          onSecondary: p.onGold,
          tertiary: p.goldBright,
          onTertiary: p.onGold,
          surface: p.background,
          onSurface: p.textPrimary,
          error: p.error,
          onError: p.isDark ? const Color(0xFF1B1112) : Colors.white,
          outline: p.border,
          outlineVariant: p.divider,
          surfaceContainerLowest: p.backgroundDeep,
          surfaceContainerLow: p.surface,
          surfaceContainer: p.card,
          surfaceContainerHigh: p.card,
          surfaceContainerHighest: p.cardElevated,
          inverseSurface: p.textPrimary,
          onInverseSurface: p.background,
        );

    final cardRadius = BorderRadius.circular(DndRadius.lg);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: 'Inter',
      scaffoldBackgroundColor: p.background,
      canvasColor: p.surface,
      cardColor: p.card,
      dividerColor: p.divider,
      shadowColor: p.shadowSoft,
      primaryColor: p.gold,
      hintColor: p.textMuted,
      disabledColor: p.textMuted.withValues(alpha: 0.5),
      unselectedWidgetColor: p.textMuted,
      splashColor: p.gold.withValues(alpha: 0.10),
      highlightColor: p.gold.withValues(alpha: 0.10),
      hoverColor: p.gold.withValues(alpha: 0.06),
      focusColor: p.gold.withValues(alpha: 0.08),
      textTheme: _textTheme(p),
      iconTheme: IconThemeData(color: p.textSecondary, size: 22),
      primaryIconTheme: IconThemeData(color: p.textPrimary, size: 22),
      splashFactory: NoSplash.splashFactory,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.gold,
        selectionColor: p.gold.withValues(alpha: 0.28),
        selectionHandleColor: p.gold,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 60,
        titleSpacing: 16,
        titleTextStyle: _cinzel(
          20,
          weight: FontWeight.w600,
          color: p.textPrimary,
          letterSpacing: 0.35,
        ),
        iconTheme: IconThemeData(color: p.gold, size: 24),
        actionsIconTheme: IconThemeData(color: p.gold, size: 24),
        shape: Border(
          bottom: BorderSide(color: p.border.withValues(alpha: 0.7), width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: p.shadowSoft,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: BorderSide(color: p.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.cardElevated,
        surfaceTintColor: Colors.transparent,
        shadowColor: p.shadowSoft,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.xl),
          side: BorderSide(color: p.gold.withValues(alpha: 0.28)),
        ),
        titleTextStyle: _cinzel(
          20,
          weight: FontWeight.w600,
          color: p.textPrimary,
          letterSpacing: 0.3,
        ),
        contentTextStyle: _inter(14, color: p.textSecondary, height: 1.45),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        barrierColor: p.overlay,
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.textMuted.withValues(alpha: 0.5);
            }
            return p.gold;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return p.gold.withValues(alpha: 0.16);
            }
            if (states.contains(WidgetState.hovered)) {
              return p.gold.withValues(alpha: 0.08);
            }
            return p.gold.withValues(alpha: 0.10);
          }),
          minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DndRadius.sm),
            ),
          ),
          textStyle: WidgetStatePropertyAll(
            _inter(14, weight: FontWeight.w600, letterSpacing: 0.2),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: _buttonStyle(p, background: p.gold, foreground: p.onGold),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _buttonStyle(p, background: p.gold, foreground: p.onGold),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _buttonStyle(
          p,
          background: Colors.transparent,
          foreground: p.gold,
          disabledBackground: Colors.transparent,
          disabledForeground: p.textMuted,
          side: BorderSide(color: p.gold.withValues(alpha: 0.55)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.gold,
        foregroundColor: p.onGold,
        splashColor: p.onGold.withValues(alpha: 0.12),
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 4,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.lg),
        ),
        extendedTextStyle: _inter(
          14,
          weight: FontWeight.w600,
          color: p.onGold,
          letterSpacing: 0.2,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return p.textMuted.withValues(alpha: 0.4);
            }
            return p.textSecondary;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return p.gold.withValues(alpha: 0.18);
            }
            if (states.contains(WidgetState.hovered)) {
              return p.gold.withValues(alpha: 0.08);
            }
            return p.gold.withValues(alpha: 0.12);
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DndRadius.sm),
            ),
          ),
        ),
      ),
      inputDecorationTheme: _inputTheme(p),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: _inter(14, color: p.textPrimary),
        inputDecorationTheme: _inputTheme(p),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.cardElevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shadowColor: WidgetStatePropertyAll(p.shadowSoft),
          elevation: const WidgetStatePropertyAll(4),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DndRadius.md),
              side: BorderSide(color: p.border),
            ),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 6),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.cardElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        textStyle: _inter(14, color: p.textPrimary),
        iconColor: p.textSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.md),
          side: BorderSide(color: p.border),
        ),
        menuPadding: const EdgeInsets.symmetric(vertical: 6),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(DndRadius.xxl),
          ),
          side: BorderSide(color: p.border.withValues(alpha: 0.7)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.cardElevated,
        modalBackgroundColor: p.cardElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: p.borderStrong,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(DndRadius.xxl),
          ),
          side: BorderSide(color: p.border.withValues(alpha: 0.7)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        textColor: p.textPrimary,
        iconColor: p.textSecondary,
        titleTextStyle: _inter(
          14.5,
          weight: FontWeight.w500,
          color: p.textPrimary,
        ),
        subtitleTextStyle: _inter(12.5, color: p.textSecondary, height: 1.35),
        leadingAndTrailingTextStyle: _inter(12.5, color: p.textSecondary),
        minLeadingWidth: 32,
        horizontalTitleGap: 12,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: DndSpacing.lg,
          vertical: 2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      tabBarTheme: TabBarThemeData(
        labelColor: p.gold,
        unselectedLabelColor: p.textSecondary,
        indicatorColor: p.gold,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        overlayColor: WidgetStatePropertyAll(p.gold.withValues(alpha: 0.08)),
        labelStyle: _inter(13.5, weight: FontWeight.w600, letterSpacing: 0.2),
        unselectedLabelStyle: _inter(13.5, weight: FontWeight.w500),
        labelPadding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: p.gold.withValues(alpha: p.isDark ? 0.18 : 0.14),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.lg),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelPadding: const EdgeInsets.only(top: 2),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return p.gold.withValues(alpha: 0.16);
          }
          if (states.contains(WidgetState.hovered)) {
            return p.gold.withValues(alpha: 0.08);
          }
          return null;
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return _inter(
            10.5,
            weight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? p.gold : p.textSecondary,
            height: 1.15,
            letterSpacing: 0.1,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 23,
            color: selected ? p.gold : p.textSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.cardElevated,
        contentTextStyle: _inter(13.5, color: p.textPrimary, height: 1.35),
        actionTextColor: p.gold,
        behavior: SnackBarBehavior.floating,
        elevation: 4,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.md),
          side: BorderSide(color: p.gold.withValues(alpha: 0.3)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.cardElevated,
          borderRadius: BorderRadius.circular(DndRadius.sm),
          border: Border.all(color: p.border),
        ),
        textStyle: _inter(12, color: p.textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        waitDuration: const Duration(milliseconds: 450),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? p.onGold : p.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? p.gold : p.surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? p.gold
              : p.borderStrong;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? p.gold
              : Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(p.onGold),
        side: BorderSide(color: p.borderStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected) ? p.gold : p.textMuted;
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        disabledColor: p.surfaceAlt,
        selectedColor: p.gold.withValues(alpha: 0.18),
        side: BorderSide(color: p.border),
        labelStyle: _inter(12.5, weight: FontWeight.w500, color: p.textPrimary),
        secondaryLabelStyle: _inter(
          12.5,
          weight: FontWeight.w600,
          color: p.gold,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.pill),
        ),
        iconTheme: IconThemeData(color: p.gold, size: 18),
        checkmarkColor: p.gold,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.gold,
        linearTrackColor: p.border.withValues(alpha: 0.5),
        circularTrackColor: p.border.withValues(alpha: 0.4),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.gold,
        inactiveTrackColor: p.border,
        thumbColor: p.gold,
        overlayColor: p.gold.withValues(alpha: 0.14),
        trackHeight: 3,
        valueIndicatorColor: p.cardElevated,
        valueIndicatorTextStyle: _inter(12, color: p.textPrimary),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(3),
        thumbColor: WidgetStatePropertyAll(p.textMuted.withValues(alpha: 0.45)),
        crossAxisMargin: 2,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        textColor: p.textPrimary,
        collapsedTextColor: p.textPrimary,
        iconColor: p.gold,
        collapsedIconColor: p.gold,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? p.onGold
                : p.textSecondary;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? p.gold
                : Colors.transparent;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: p.border)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: DndSharedAxisPageTransitionsBuilder(),
          TargetPlatform.iOS: DndSharedAxisPageTransitionsBuilder(),
          TargetPlatform.macOS: DndSharedAxisPageTransitionsBuilder(),
          TargetPlatform.windows: DndSharedAxisPageTransitionsBuilder(),
          TargetPlatform.linux: DndSharedAxisPageTransitionsBuilder(),
          TargetPlatform.fuchsia: DndSharedAxisPageTransitionsBuilder(),
        },
      ),
    );
  }
}
