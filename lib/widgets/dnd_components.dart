import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart'
    show M3ELoadingIndicator;
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_overlays.dart';

export 'package:dnd/widgets/dnd_dropdown.dart';
export 'package:dnd/widgets/dnd_overlays.dart';

/// Width breakpoints used for adaptive layouts across the app.
class DndBreakpoints {
  const DndBreakpoints._();

  static const double compact = 600;
  static const double medium = 900;
  static const double expanded = 1200;
}

/// Subtle page backdrop: gradient + soft corner glow. Wrap scaffold bodies.
class DndBackdrop extends StatelessWidget {
  final Widget child;

  const DndBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final backdrop = DecoratedBox(
      decoration: BoxDecoration(gradient: p.pageGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -140,
            left: -100,
            child: IgnorePointer(
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.gold.withValues(alpha: p.isDark ? 0.06 : 0.12),
                      p.gold.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -180,
            right: -120,
            child: IgnorePointer(
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.bronze.withValues(alpha: p.isDark ? 0.05 : 0.08),
                      p.bronze.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        // Keep the decorative gradients in their own layers so scrolling
        // children don't repaint the full-screen backdrop every frame.
        RepaintBoundary(child: backdrop),
        RepaintBoundary(child: child),
      ],
    );
  }
}

/// Themed app bar with optional crest icon and subtitle, used across the app.
class DndAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final String? iconAsset;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final bool automaticallyImplyLeading;
  final double toolbarHeight;

  const DndAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.actions,
    this.leading,
    this.bottom,
    this.automaticallyImplyLeading = true,
    this.toolbarHeight = 62,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(toolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final theme = Theme.of(context);
    return AppBar(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: toolbarHeight,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      actions: actions,
      bottom: bottom,
      flexibleSpace: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(
                p.gold.withValues(alpha: p.isDark ? 0.05 : 0.07),
                p.surface,
              ),
              p.surface,
            ],
          ),
          border: Border(
            bottom: BorderSide(color: p.border.withValues(alpha: 0.7)),
          ),
        ),
      ),
      title: Row(
        children: [
          if (iconAsset != null) ...[
            DndIcon(iconAsset!, size: 24, color: p.gold, semanticLabel: title),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      theme.appBarTheme.titleTextStyle ??
                      theme.textTheme.titleLarge,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.25,
                      color: p.textSecondary,
                      letterSpacing: 0.1,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps a tappable surface with a subtle press-down scale animation.
///
/// Pointer tracking is passive so existing InkWell taps, long presses and
/// overlays continue to work unchanged.
class DndPressable extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double pressedScale;
  final Duration duration;

  const DndPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.985,
    this.duration = DndMotion.micro,
  });

  @override
  State<DndPressable> createState() => _DndPressableState();
}

class _DndPressableState extends State<DndPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = DndMotion.reduceMotion(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled && !reduce
          ? (_) => _setPressed(true)
          : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: widget.enabled && _pressed && !reduce
            ? widget.pressedScale
            : 1.0,
        duration: DndMotion.durationFor(context, widget.duration),
        curve: DndMotion.standardCurve,
        child: widget.child,
      ),
    );
  }
}

/// Card surface with a subtle diagonal gradient and hairline border. Elevation
/// is conveyed with a stronger border rather than a blurred shadow so lists of
/// cards stay cheap to paint while scrolling. Optionally clickable via [onTap].
class DndCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? accentColor;
  final double radius;
  final bool elevated;

  const DndCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(DndSpacing.lg),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.onLongPress,
    this.accentColor,
    this.radius = DndRadius.lg,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final borderRadius = BorderRadius.circular(radius);
    final topColor = accentColor == null
        ? p.cardElevated
        : Color.alphaBlend(
            accentColor!.withValues(alpha: p.isDark ? 0.10 : 0.07),
            p.cardElevated,
          );
    final content = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, p.card],
        ),
        borderRadius: borderRadius,
        border: Border.all(
          color:
              accentColor?.withValues(alpha: 0.5) ??
              (elevated
                  ? Color.alphaBlend(
                      p.borderStrong.withValues(alpha: p.isDark ? 0.55 : 0.4),
                      p.border,
                    )
                  : p.border),
        ),
        // Avoid blurred BoxShadows here: cards are used in bulk inside
        // scrolling views, where Gaussian blur passes are expensive on mobile
        // GPUs. Elevation is expressed with the brighter top gradient + border.
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: borderRadius,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    final interactive = onTap != null || onLongPress != null;
    final result = interactive
        ? DndPressable(pressedScale: 0.985, child: content)
        : content;
    if (margin == EdgeInsets.zero) return result;
    return Padding(padding: margin, child: result);
  }
}

/// Section heading with an icon crest, title and optional subtitle/trailing.
class DndSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? iconAsset;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const DndSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (iconAsset != null) ...[
            DndIconBadge(asset: iconAsset!, size: 38, iconSize: 20),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    color: p.textPrimary,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Ornamental gold hairline with a small diamond in the center.
class DndOrnament extends StatelessWidget {
  final Color? color;
  final double height;

  const DndOrnament({super.key, this.color, this.height = 14});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tint = color ?? p.gold;
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    tint.withValues(alpha: 0),
                    tint.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Transform.rotate(
              angle: 0.785398,
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    tint.withValues(alpha: 0.45),
                    tint.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded icon container used for crests and row leading icons.
class DndIconBadge extends StatelessWidget {
  final String asset;
  final double size;
  final double iconSize;
  final Color? color;
  final bool filled;

  const DndIconBadge({
    super.key,
    required this.asset,
    this.size = 40,
    this.iconSize = 22,
    this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tint = color ?? p.gold;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled
            ? tint
            : Color.alphaBlend(
                tint.withValues(alpha: p.isDark ? 0.14 : 0.10),
                p.surface,
              ),
        borderRadius: BorderRadius.circular(
          size >= 56 ? DndRadius.xl : DndRadius.md,
        ),
        border: Border.all(color: tint.withValues(alpha: filled ? 0.0 : 0.30)),
      ),
      alignment: Alignment.center,
      child: DndIcon(asset, size: iconSize, color: filled ? p.onGold : tint),
    );
  }
}

/// Crossfades and subtly rotates an icon whose key/state changed.
class DndAnimatedIconSwap extends StatelessWidget {
  final Widget icon;
  final Duration duration;

  const DndAnimatedIconSwap({
    super.key,
    required this.icon,
    this.duration = DndMotion.short,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = DndMotion.reduceMotion(context);
    if (reduced) return icon;
    return AnimatedSwitcher(
      duration: DndMotion.durationFor(context, duration),
      switchInCurve: DndMotion.standardCurve,
      switchOutCurve: DndMotion.emphasizedCurve,
      transitionBuilder: (child, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: DndMotion.standardCurve,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.82, end: 1).animate(curved),
            child: RotationTransition(
              turns: Tween<double>(begin: -0.08, end: 0).animate(curved),
              child: child,
            ),
          ),
        );
      },
      child: icon,
    );
  }
}

/// Compact pill label, e.g. level, school or status.
class DndBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final String? iconAsset;
  final int? animatedValue;
  final String Function(int value)? animatedFormatter;
  final bool pulseValue;

  const DndBadge({
    super.key,
    required this.label,
    this.color,
    this.iconAsset,
    this.animatedValue,
    this.animatedFormatter,
    this.pulseValue = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tint = color ?? p.gold;
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: p.isDark
          ? tint
          : Color.alphaBlend(tint.withValues(alpha: 0.85), p.textPrimary),
      letterSpacing: 0.2,
      height: 1.2,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: p.isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(DndRadius.pill),
        border: Border.all(color: tint.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconAsset != null) ...[
            DndIcon(iconAsset!, size: 13, color: tint),
            const SizedBox(width: 5),
          ],
          if (animatedValue != null)
            DndAnimatedNumber(
              value: animatedValue!,
              formatter: animatedFormatter ?? (value) => '$value',
              pulse: pulseValue,
              maxLines: 1,
              style: style,
            )
          else
            Text(label, style: style),
        ],
      ),
    );
  }
}

/// Primary gold action button with subtle gradient and optional icon/loading.
class DndPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final String? iconAsset;
  final bool isLoading;
  final bool expand;

  const DndPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.iconAsset,
    this.isLoading = false,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final enabled = onPressed != null && !isLoading;
    final radius = BorderRadius.circular(DndRadius.md);
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          DndCircularProgressIndicator(
            size: DndSpinnerSize.compact,
            color: p.onGold,
          )
        else if (iconAsset != null)
          DndIcon(iconAsset!, size: 18, color: p.onGold),
        if (isLoading || iconAsset != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
              color: p.onGold,
            ),
          ),
        ),
      ],
    );
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DndPressable(
        enabled: enabled,
        pressedScale: 0.97,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.goldBright, p.gold],
            ),
            borderRadius: radius,
            boxShadow: [
              if (enabled)
                BoxShadow(
                  color: p.gold.withValues(alpha: p.isDark ? 0.22 : 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: enabled ? onPressed : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 46),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Subtle outlined secondary action button.
class DndSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final String? iconAsset;
  final bool expand;

  const DndSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.iconAsset,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(DndRadius.md);
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DndPressable(
        enabled: enabled,
        pressedScale: 0.97,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.card.withValues(alpha: 0.6),
            borderRadius: radius,
            border: Border.all(color: p.gold.withValues(alpha: 0.45)),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: enabled ? onPressed : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 46),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: Row(
                      mainAxisSize: expand
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (iconAsset != null) ...[
                          DndIcon(iconAsset!, size: 18, color: p.gold),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              color: p.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tappable action/option tile with a crest icon, title, subtitle and chevron.
class DndActionTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? iconAsset;
  final Color? accentColor;
  final VoidCallback? onTap;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const DndActionTile({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.accentColor,
    this.onTap,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return DndCard(
      onTap: onTap,
      accentColor: accentColor,
      padding: padding,
      child: Row(
        children: [
          if (iconAsset != null) ...[
            DndIconBadge(
              asset: iconAsset!,
              size: 40,
              iconSize: 21,
              color: accentColor ?? p.gold,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                    height: 1.3,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: p.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing ??
              (onTap != null
                  ? Icon(
                      Icons.chevron_right_rounded,
                      color: p.textMuted,
                      size: 22,
                    )
                  : const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// Centered empty state with crest, message and optional action(s).
class DndEmptyState extends StatelessWidget {
  final String iconAsset;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  const DndEmptyState({
    super.key,
    required this.iconAsset,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DndSpacing.lg,
          vertical: DndSpacing.md,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.gold.withValues(alpha: p.isDark ? 0.20 : 0.16),
                      p.surface.withValues(alpha: 0.6),
                    ],
                  ),
                  border: Border.all(color: p.gold.withValues(alpha: 0.35)),
                ),
                alignment: Alignment.center,
                child: DndIcon(iconAsset, size: 38, color: p.gold),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: p.textSecondary,
                  height: 1.5,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 22),
                DndPrimaryButton(
                  label: actionLabel!,
                  iconAsset: DndIcons.inspiration,
                  onPressed: onAction,
                ),
              ],
              if (secondaryActionLabel != null &&
                  onSecondaryAction != null) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: onSecondaryAction,
                  child: Text(secondaryActionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum DndSpinnerSize {
  compact(24),
  medium(32),
  large(48);

  final double diameter;

  const DndSpinnerSize(this.diameter);
}

/// Shared Material 3 Expressive loading indicator.
class DndCircularProgressIndicator extends StatelessWidget {
  final DndSpinnerSize size;
  final Color? color;

  const DndCircularProgressIndicator({
    super.key,
    this.size = DndSpinnerSize.medium,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final activeColor = color ?? p.gold;
    return M3ELoadingIndicator(size: size.diameter, color: activeColor);
  }
}

/// Centered loading state.
class DndLoadingState extends StatelessWidget {
  final String? message;

  const DndLoadingState({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DndSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DndCircularProgressIndicator(size: DndSpinnerSize.large),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  color: p.textSecondary,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centered error state with retry.
class DndErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  const DndErrorState({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DndSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DndIconBadge(
              asset: DndIcons.hazard,
              size: 64,
              iconSize: 32,
              color: p.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: p.textSecondary,
                height: 1.45,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 18),
              DndSecondaryButton(
                label:
                    retryLabel ??
                    AppLocalizations.of(context)?.retry ??
                    'Retry',
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Consistent fantasy dialog: crest icon, serif title, optional subtitle,
/// scrollable content and action buttons.
class DndDialog extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? iconAsset;
  final Widget content;
  final List<Widget> actions;
  final double maxWidth;
  final Widget? titleAction;
  final bool showCloseButton;

  const DndDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    required this.content,
    this.actions = const [],
    this.titleAction,
    this.showCloseButton = true,
  }) : maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final theme = Theme.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: p.surfaceGradient,
            borderRadius: BorderRadius.circular(DndRadius.xl),
            border: Border.all(color: p.gold.withValues(alpha: 0.32)),
            boxShadow: [
              BoxShadow(
                color: p.shadowSoft,
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DndRadius.xl),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (iconAsset != null) ...[
                          DndIconBadge(
                            asset: iconAsset!,
                            size: 44,
                            iconSize: 24,
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(title, style: theme.textTheme.headlineSmall),
                              if (subtitle != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    subtitle!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (titleAction != null) ...[
                          titleAction!,
                          const SizedBox(width: 4),
                        ],
                        if (showCloseButton)
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: DndIcon(
                              DndIcons.close,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            tooltip: MaterialLocalizations.of(context)
                                .closeButtonTooltip,
                          ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
                      child: content,
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    Divider(height: 1, color: p.divider),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: actions,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared confirmation dialog. Resolves to true only when confirmed.
Future<bool> showDndConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  String? iconAsset,
  bool destructive = false,
}) async {
  final p = DndPalette.of(context);
  final result = await showDndDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return DndDialog(
        title: title,
        iconAsset: iconAsset ?? DndIcons.hazard,
        content: Text(
          message,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.5,
            color: p.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: p.error,
                    foregroundColor: p.isDark
                        ? const Color(0xFF1B1112)
                        : Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
