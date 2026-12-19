import 'dart:math' as math;

import 'package:animations/animations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Marks dialog content that is being revealed by a container transform so
/// nested content entrances don't animate a second time.
class DndDialogMotionScope extends InheritedWidget {
  final bool containerTransform;

  const DndDialogMotionScope({
    super.key,
    required this.containerTransform,
    required super.child,
  });

  static DndDialogMotionScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DndDialogMotionScope>();

  @override
  bool updateShouldNotify(DndDialogMotionScope oldWidget) =>
      oldWidget.containerTransform != containerTransform;
}

/// Live source bounds for a container-transform dialog.
///
/// Captures a trigger context or key so the dialog frame can morph from the
/// trigger and contract back to it while it is still on screen.
class DndDialogOrigin {
  final BuildContext? context;
  final GlobalKey? key;
  final Rect? rect;
  final double? radius;

  const DndDialogOrigin.fromContext(BuildContext this.context, {this.radius})
    : key = null,
      rect = null;

  const DndDialogOrigin.fromKey(GlobalKey this.key, {this.radius})
    : context = null,
      rect = null;

  const DndDialogOrigin.fromRect(Rect this.rect, {this.radius})
    : context = null,
      key = null;

  Rect? resolve() {
    if (rect != null) return rect;
    return _resolveOriginRect(originContext: context, originKey: key);
  }
}

/// Resolves the live global bounds of a dialog's source trigger.
Rect? _resolveOriginRect({BuildContext? originContext, GlobalKey? originKey}) {
  BuildContext? context = originContext;
  if (context == null && originKey != null) {
    context = originKey.currentContext;
  }
  if (context == null || !context.mounted) return null;
  final renderObject = context.findRenderObject();
  if (renderObject is! RenderBox ||
      !renderObject.attached ||
      !renderObject.hasSize) {
    return null;
  }
  final size = renderObject.size;
  if (size.width <= 0 || size.height <= 0 || !size.isFinite) return null;
  final rect = renderObject.localToGlobal(Offset.zero) & size;
  if (!rect.isFinite) return null;
  final media = MediaQuery.maybeOf(context);
  if (media != null && !rect.overlaps(Offset.zero & media.size)) return null;
  return rect;
}

BorderRadius _inferOriginRadius(Rect rect) {
  final shortest = math.min(rect.width, rect.height);
  if (shortest <= 56) {
    return BorderRadius.circular(shortest / 2);
  }
  if (rect.width >= rect.height * 1.8) {
    return BorderRadius.circular(16);
  }
  if (rect.height >= rect.width * 1.8) {
    return BorderRadius.circular(16);
  }
  return BorderRadius.circular(20);
}

Rect? _findDialogFrameRect(RenderObject root, Size overlaySize) {
  Rect? result;
  void visit(RenderObject node) {
    if (result != null) return;
    if (node is RenderBox && node.attached && node.hasSize) {
      final size = node.size;
      final fillsViewport =
          size.width >= overlaySize.width - 0.5 &&
          size.height >= overlaySize.height - 0.5;
      if (!fillsViewport &&
          size.width >= 120 &&
          size.height >= 24 &&
          size.width <= overlaySize.width + 0.5 &&
          size.height <= overlaySize.height + 0.5) {
        final topLeft = node.localToGlobal(Offset.zero);
        result = topLeft & size;
        return;
      }
    }
    node.visitChildren(visit);
  }

  visit(root);
  return result;
}

/// Shows a modal dialog with the app's Material 3 overlay motion.
///
/// When a live [origin] is supplied the dialog opens with a geometry-first
/// container transform from the trigger bounds. Without a valid origin (or
/// when reduced motion is enabled) it falls back to M3 Fade Through / instant
/// appearance. Barrier, back, focus, inset and result behavior match
/// [showDialog].
Future<T?> showDndDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  DndDialogOrigin? origin,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  bool requestFocus = true,
  TraversalEdgeBehavior? traversalEdgeBehavior,
}) {
  final reduceMotion = DndMotion.reduceMotion(context);
  final hasInitialOrigin =
      !reduceMotion && origin != null && origin.resolve() != null;
  final dialogTheme = DialogTheme.of(context);
  final effectiveBarrierColor =
      barrierColor ?? dialogTheme.barrierColor ?? Colors.black54;
  final effectiveBarrierLabel =
      barrierLabel ??
      MaterialLocalizations.of(context).modalBarrierDismissLabel;
  final frameKey = GlobalKey();
  final route = _DndDialogRoute<T>(
    context: context,
    builder: builder,
    frameKey: frameKey,
    originResolver: hasInitialOrigin ? origin.resolve : null,
    originRadius: origin?.radius,
    barrierDismissible: barrierDismissible,
    barrierColor: effectiveBarrierColor,
    barrierLabel: effectiveBarrierLabel,
    useSafeArea: useSafeArea,
    settings: routeSettings,
    requestFocus: requestFocus,
    traversalEdgeBehavior: traversalEdgeBehavior,
    transitionDuration: reduceMotion ? Duration.zero : DndMotion.standard,
    reverseTransitionDuration: reduceMotion ? Duration.zero : DndMotion.medium,
  );
  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(route);
}

class _DndDialogRoute<T> extends RawDialogRoute<T> {
  _DndDialogRoute({
    required BuildContext context,
    required WidgetBuilder builder,
    required GlobalKey frameKey,
    required this.originResolver,
    required this.originRadius,
    required super.barrierDismissible,
    required super.barrierColor,
    required super.barrierLabel,
    required bool useSafeArea,
    required super.settings,
    required super.requestFocus,
    required super.traversalEdgeBehavior,
    required super.transitionDuration,
    required this.reverseTransitionDuration,
  }) : super(
         pageBuilder: (dialogContext, animation, secondaryAnimation) {
           final page = KeyedSubtree(
             key: frameKey,
             child: Builder(builder: builder),
           );
           return useSafeArea ? SafeArea(child: page) : page;
         },
         transitionBuilder: (transitionContext, animation, secondary, child) {
           return _DndDialogTransition(
             animation: animation,
             secondaryAnimation: secondary,
             originResolver: originResolver,
             originRadius: originRadius,
             child: child,
           );
         },
       );

  final Rect? Function()? originResolver;
  final double? originRadius;

  @override
  final Duration reverseTransitionDuration;

  // Start fading the scrim during the early part of the transform.
  @override
  Curve get barrierCurve =>
      const Interval(0.0, 0.55, curve: DndMotion.standardCurve);
}

class _DndDialogTransition extends StatefulWidget {
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Rect? Function()? originResolver;
  final double? originRadius;
  final Widget child;

  const _DndDialogTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.originResolver,
    required this.originRadius,
    required this.child,
  });

  @override
  State<_DndDialogTransition> createState() => _DndDialogTransitionState();
}

class _DndDialogTransitionState extends State<_DndDialogTransition> {
  Rect? _targetRect;
  bool _measureScheduled = false;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant _DndDialogTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_targetRect == null) _scheduleMeasure();
  }

  void _scheduleMeasure() {
    if (_measureScheduled) return;
    _measureScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureScheduled = false;
      if (!mounted || _targetRect != null) return;
      final root = context.findRenderObject();
      final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
      Size? overlaySize;
      if (overlay is RenderBox && overlay.hasSize) {
        overlaySize = overlay.size;
      }
      if (root == null || overlaySize == null) {
        _scheduleMeasure();
        return;
      }
      final rect = _findDialogFrameRect(root, overlaySize);
      if (rect != null && mounted) {
        setState(() => _targetRect = rect);
      } else if (mounted) {
        _scheduleMeasure();
      }
    });
  }

  Rect _toOverlayLocal(Rect globalRect) {
    final overlay = Overlay.maybeOf(context)?.context.findRenderObject();
    if (overlay is RenderBox && overlay.attached && overlay.hasSize) {
      final origin = overlay.localToGlobal(Offset.zero);
      return globalRect.shift(-origin);
    }
    return globalRect;
  }

  BoxDecoration _surfaceDecoration(
    BuildContext context,
    DndPalette p,
    double t,
  ) {
    final begin = BoxDecoration(
      color: Color.alphaBlend(
        p.gold.withValues(alpha: p.isDark ? 0.10 : 0.06),
        p.cardElevated,
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: p.gold.withValues(alpha: 0.28)),
      boxShadow: [
        BoxShadow(
          color: p.shadowSoft,
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
    final end = BoxDecoration(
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
    );
    return BoxDecoration.lerp(begin, end, t) ?? end;
  }

  @override
  Widget build(BuildContext context) {
    if (DndMotion.reduceMotion(context)) {
      return DndDialogMotionScope(
        containerTransform: true,
        child: widget.child,
      );
    }
    final animation = widget.animation;
    return AnimatedBuilder(
      animation: animation,
      child: widget.child,
      builder: (context, child) {
        final status = animation.status;
        final raw = animation.value.clamp(0.0, 1.0);
        final curve = status == AnimationStatus.reverse
            ? DndMotion.emphasizedAccelerate
            : DndMotion.emphasizedCurve;
        final t = curve.transform(raw);
        final p = DndPalette.of(context);
        final resolver = widget.originResolver;
        final sourceGlobal = resolver?.call();
        final targetGlobal = _targetRect;

        if (resolver == null) {
          return FadeThroughTransition(
            animation: animation,
            secondaryAnimation: widget.secondaryAnimation,
            fillColor: Colors.transparent,
            child: DndDialogMotionScope(
              containerTransform: false,
              child: child!,
            ),
          );
        }
        if (sourceGlobal == null && targetGlobal == null) {
          // First layout frame while measuring the exact dialog frame.
          return Opacity(opacity: 0.001, child: child);
        }
        if (sourceGlobal == null || targetGlobal == null) {
          // Origin disappeared mid-flight: settle with a restrained frame
          // fade/scale while preserving route mechanics.
          final opacity = t.clamp(0.0, 1.0);
          return Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: 0.96 + 0.04 * opacity,
              child: DndDialogMotionScope(
                containerTransform: true,
                child: child!,
              ),
            ),
          );
        }

        final target = _toOverlayLocal(targetGlobal);
        final source = _toOverlayLocal(sourceGlobal);
        final contentT = const Interval(
          0.62,
          1.0,
          curve: Curves.easeOut,
        ).transform(t).clamp(0.0, 1.0);
        final surfaceOpacity = (1 - contentT).clamp(0.0, 1.0);
        final rect = Rect.lerp(source, target, t)!;
        final startRadius = widget.originRadius != null
            ? BorderRadius.circular(widget.originRadius!)
            : _inferOriginRadius(source);
        final radius = BorderRadius.lerp(
          startRadius,
          BorderRadius.circular(DndRadius.xl),
          t,
        )!;
        final decoration = _surfaceDecoration(context, p, t);
        final scopedChild = DndDialogMotionScope(
          containerTransform: true,
          child: child!,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            if (surfaceOpacity > 0.001 && t < 0.999)
              Positioned.fromRect(
                rect: rect,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: surfaceOpacity,
                    child: DecoratedBox(
                      key: const ValueKey('dnd-dialog-transform-surface'),
                      decoration: decoration.copyWith(borderRadius: radius),
                    ),
                  ),
                ),
              ),
            Opacity(opacity: contentT, child: scopedChild),
          ],
        );
      },
    );
  }
}
