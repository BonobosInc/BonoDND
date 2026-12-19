import 'package:animations/animations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:material_ui/material_ui.dart';

/// Shows a modal dialog with the app's Material 3 Fade Through transition.
///
/// Barrier, back, focus, inset and result behavior match [showDialog].
/// Under reduced motion the dialog appears instantly.
Future<T?> showDndDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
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
  final dialogTheme = DialogTheme.of(context);
  final effectiveBarrierColor =
      barrierColor ?? dialogTheme.barrierColor ?? Colors.black54;
  final effectiveBarrierLabel =
      barrierLabel ??
      MaterialLocalizations.of(context).modalBarrierDismissLabel;
  final route = _DndDialogRoute<T>(
    builder: builder,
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
    required WidgetBuilder builder,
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
           final page = Builder(builder: builder);
           return useSafeArea ? SafeArea(child: page) : page;
         },
         transitionBuilder: (context, animation, secondaryAnimation, child) {
           if (DndMotion.reduceMotion(context)) return child;
           return FadeThroughTransition(
             animation: animation,
             secondaryAnimation: secondaryAnimation,
             fillColor: Colors.transparent,
             child: child,
           );
         },
       );

  @override
  final Duration reverseTransitionDuration;

  @override
  Curve get barrierCurve => DndMotion.standardCurve;
}
