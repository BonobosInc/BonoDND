import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_palette.dart';

/// Helpers for keeping edge-to-edge layouts clear of system bars and cutouts.
///
/// Inset-aware widgets use the currently effective [MediaQueryData.padding],
/// not `viewPadding`. This means an open keyboard replaces the bottom system
/// inset instead of reserving both the keyboard and the taskbar.
abstract final class DndInsets {
  const DndInsets._();

  /// Space needed above the FAB's bottom margin so the last scroll item can be
  /// scrolled above a default 56 dp floating action button.
  static const double floatingActionButtonClearance = 88;

  /// Resolves [base] padding while adding the unconsumed system insets.
  static EdgeInsets resolve(
    BuildContext context,
    EdgeInsets base, {
    bool applyInsets = true,
    bool includeBottom = true,
    bool includeSides = true,
    bool clearFloatingActionButton = false,
  }) {
    final insets = applyInsets
        ? MediaQuery.paddingOf(context)
        : EdgeInsets.zero;
    final left = base.left + (includeSides ? insets.left : 0);
    final right = base.right + (includeSides ? insets.right : 0);
    var bottom = base.bottom + (includeBottom ? insets.bottom : 0);

    if (clearFloatingActionButton) {
      final reservedBottom = includeBottom ? insets.bottom : 0;
      bottom = math.max(bottom, reservedBottom + floatingActionButtonClearance);
    }

    return EdgeInsets.fromLTRB(left, base.top, right, bottom);
  }

  /// Resolves directional [padding] and adds the unconsumed system insets.
  static EdgeInsetsGeometry scrollPadding(
    BuildContext context,
    EdgeInsetsGeometry padding, {
    bool applyInsets = true,
    bool includeBottom = true,
    bool includeSides = true,
    bool clearFloatingActionButton = false,
  }) {
    final base = padding.resolve(Directionality.of(context));
    return resolve(
      context,
      base,
      applyInsets: applyInsets,
      includeBottom: includeBottom,
      includeSides: includeSides,
      clearFloatingActionButton: clearFloatingActionButton,
    );
  }
}

/// A [SingleChildScrollView] that reserves unconsumed system insets at its end.
///
/// Use [includeBottom] = false when the scroll viewport is already lifted above
/// the system bar by a fixed footer. Use [applyInsets] = false for intentionally
/// full-bleed scroll areas, such as horizontal carousels.
class DndSafeScrollView extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final bool? primary;
  final bool reverse;
  final Axis scrollDirection;
  final bool applyInsets;
  final bool includeBottom;
  final bool includeSides;
  final bool clearFloatingActionButton;
  final Key? scrollViewKey;

  const DndSafeScrollView({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.controller,
    this.physics,
    this.primary,
    this.reverse = false,
    this.scrollDirection = Axis.vertical,
    this.applyInsets = true,
    this.includeBottom = true,
    this.includeSides = true,
    this.clearFloatingActionButton = false,
    this.scrollViewKey,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: scrollViewKey,
      controller: controller,
      physics: physics,
      primary: primary,
      reverse: reverse,
      scrollDirection: scrollDirection,
      padding: DndInsets.scrollPadding(
        context,
        padding,
        applyInsets: applyInsets,
        includeBottom: includeBottom,
        includeSides: includeSides,
        clearFloatingActionButton: clearFloatingActionButton,
      ),
      child: child,
    );
  }
}

/// A [SliverPadding] that reserves unconsumed system insets for its sliver.
class DndSafeSliverPadding extends StatelessWidget {
  final Widget sliver;
  final EdgeInsetsGeometry padding;
  final bool applyInsets;
  final bool includeBottom;
  final bool includeSides;
  final bool clearFloatingActionButton;

  const DndSafeSliverPadding({
    super.key,
    required this.sliver,
    this.padding = EdgeInsets.zero,
    this.applyInsets = true,
    this.includeBottom = true,
    this.includeSides = true,
    this.clearFloatingActionButton = false,
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: DndInsets.scrollPadding(
        context,
        padding,
        applyInsets: applyInsets,
        includeBottom: includeBottom,
        includeSides: includeSides,
        clearFloatingActionButton: clearFloatingActionButton,
      ),
      sliver: sliver,
    );
  }
}

/// Full-bleed bottom surface whose controls are inset from system bars.
///
/// The decoration spans the entire available width and extends behind the
/// system taskbar/home indicator. Only [child] is wrapped in a bottom
/// [SafeArea], matching the app's existing action-bar treatment.
class DndFooterBar extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Decoration? decoration;
  final Color? color;
  final Color? borderColor;
  final double? maxWidth;
  final bool useSafeArea;

  const DndFooterBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 12),
    this.decoration,
    this.color,
    this.borderColor,
    this.maxWidth,
    this.useSafeArea = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final surface =
        decoration ??
        BoxDecoration(
          color: color ?? p.surface.withValues(alpha: p.isDark ? 0.96 : 0.98),
          border: Border(top: BorderSide(color: borderColor ?? p.border)),
        );

    Widget content = child;
    if (maxWidth != null) {
      content = Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth!),
          child: content,
        ),
      );
    }
    content = Padding(padding: padding, child: content);
    if (useSafeArea) {
      content = SafeArea(top: false, child: content);
    }

    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(decoration: surface, child: content),
    );
  }
}
