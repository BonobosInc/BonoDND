import 'dart:async';
import 'dart:math' as math;

import 'package:animations/animations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Central Material 3 motion tokens and transition helpers.
///
/// All animation durations and curves should come from here so the app keeps
/// a consistent, restrained Material 3 motion language. Decorative motion is
/// automatically skipped when the platform requests reduced motion.
class DndMotion {
  const DndMotion._();

  static const Duration micro = Duration(milliseconds: 90);
  static const Duration short = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 250);
  static const Duration standard = Duration(milliseconds: 300);
  static const Duration emphasized = Duration(milliseconds: 400);
  static const Duration long = Duration(milliseconds: 500);

  static const Duration pageForward = Duration(milliseconds: 300);
  static const Duration pageReverse = Duration(milliseconds: 250);
  static const Duration containerTransform = Duration(milliseconds: 420);
  static const Duration expansion = Duration(milliseconds: 260);
  static const Duration number = Duration(milliseconds: 320);
  static const Duration diceSettle = Duration(milliseconds: 380);

  static const Curve standardCurve = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve emphasizedCurve = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
  static const Curve decelerate = Cubic(0.0, 0.0, 0.0, 1.0);
  static const Curve accelerate = Cubic(0.3, 0.0, 1.0, 1.0);

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  static Duration durationFor(BuildContext context, Duration base) =>
      reduceMotion(context) ? Duration.zero : base;

  static Curve curveFor(BuildContext context, Curve base) =>
      reduceMotion(context) ? Curves.linear : base;

  static AnimationStyle expansionStyle(BuildContext context) => AnimationStyle(
    duration: durationFor(context, expansion),
    curve: curveFor(context, standardCurve),
  );

  /// Anchored menus and dropdown panels: 250ms open / 150ms close.
  static AnimationStyle menuAnimationStyle(BuildContext context) =>
      reduceMotion(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: medium,
          reverseDuration: short,
          curve: emphasizedCurve,
          reverseCurve: emphasizedAccelerate,
        );

  /// Native modal bottom sheets: 300ms open / 250ms close.
  static AnimationStyle sheetAnimationStyle(BuildContext context) =>
      reduceMotion(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: standard,
          reverseDuration: medium,
          curve: emphasizedCurve,
          reverseCurve: emphasizedAccelerate,
        );
}

/// Default app page transition using Material 3 Shared Axis X.
class DndSharedAxisPageTransitionsBuilder extends PageTransitionsBuilder {
  const DndSharedAxisPageTransitionsBuilder();

  @override
  Duration get transitionDuration => DndMotion.pageForward;

  @override
  Duration get reverseTransitionDuration => DndMotion.pageReverse;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (DndMotion.reduceMotion(context)) return child;
    return SharedAxisTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      transitionType: SharedAxisTransitionType.horizontal,
      fillColor: Theme.of(context).colorScheme.surface,
      child: child,
    );
  }
}

/// Central navigation helpers with a rapid-tap guard.
class DndNavigator {
  const DndNavigator._();

  static bool _canPush(BuildContext context) {
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  static Future<T?> push<T>(
    BuildContext context,
    WidgetBuilder builder, {
    bool useRootNavigator = false,
    bool fullscreenDialog = false,
    RouteSettings? settings,
  }) {
    if (!_canPush(context)) return Future<T?>.value(null);
    return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
      MaterialPageRoute<T>(
        builder: builder,
        fullscreenDialog: fullscreenDialog,
        settings: settings,
      ),
    );
  }

  static Future<T?> pushReplacement<T, TO>(
    BuildContext context,
    WidgetBuilder builder, {
    TO? result,
    bool useRootNavigator = false,
    bool fullscreenDialog = false,
    RouteSettings? settings,
  }) {
    if (!_canPush(context)) return Future<T?>.value(null);
    return Navigator.of(
      context,
      rootNavigator: useRootNavigator,
    ).pushReplacement<T, TO>(
      MaterialPageRoute<T>(
        builder: builder,
        fullscreenDialog: fullscreenDialog,
        settings: settings,
      ),
      result: result,
    );
  }

  static Future<T?> pushContainerTransform<T>(
    BuildContext context,
    WidgetBuilder builder, {
    bool useRootNavigator = false,
    RouteSettings? settings,
  }) {
    if (!_canPush(context)) return Future<T?>.value(null);
    return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
      PageRouteBuilder<T>(
        settings: settings,
        transitionDuration: DndMotion.pageForward,
        reverseTransitionDuration: DndMotion.pageReverse,
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (DndMotion.reduceMotion(context)) return child;
          return SharedAxisTransition(
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            transitionType: SharedAxisTransitionType.horizontal,
            fillColor: Theme.of(context).colorScheme.surface,
            child: child,
          );
        },
      ),
    );
  }
}

/// Shared Axis switcher for related content inside the same screen.
class DndSharedAxisSwitcher extends StatelessWidget {
  final Widget child;
  final bool reverse;
  final Axis axis;
  final Duration? duration;

  const DndSharedAxisSwitcher({
    super.key,
    required this.child,
    this.reverse = false,
    this.axis = Axis.horizontal,
    this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = DndMotion.reduceMotion(context);
    if (reduce) return child;
    return PageTransitionSwitcher(
      duration: DndMotion.durationFor(context, duration ?? DndMotion.standard),
      reverse: reverse,
      transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
        return SharedAxisTransition(
          animation: primaryAnimation,
          secondaryAnimation: secondaryAnimation,
          transitionType: axis == Axis.horizontal
              ? SharedAxisTransitionType.horizontal
              : SharedAxisTransitionType.vertical,
          fillColor: Colors.transparent,
          child: child,
        );
      },
      child: child,
    );
  }
}

/// Material 3 Fade Through switcher for unrelated content replacement.
class DndFadeThroughSwitcher extends StatelessWidget {
  final Widget child;
  final Duration? duration;

  const DndFadeThroughSwitcher({super.key, required this.child, this.duration});

  @override
  Widget build(BuildContext context) {
    final reduce = DndMotion.reduceMotion(context);
    if (reduce) return child;
    return PageTransitionSwitcher(
      duration: DndMotion.durationFor(context, duration ?? DndMotion.standard),
      transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
        return FadeThroughTransition(
          animation: primaryAnimation,
          secondaryAnimation: secondaryAnimation,
          fillColor: Colors.transparent,
          child: child,
        );
      },
      child: child,
    );
  }
}

/// Material 3 Fade switcher for overlays and contextual elements.
class DndFadeSwitcher extends StatelessWidget {
  final Widget child;
  final Duration? duration;

  const DndFadeSwitcher({super.key, required this.child, this.duration});

  @override
  Widget build(BuildContext context) {
    final reduce = DndMotion.reduceMotion(context);
    if (reduce) return child;
    final total = duration ?? DndMotion.medium;
    return AnimatedSwitcher(
      duration: total,
      switchInCurve: DndMotion.standardCurve,
      switchOutCurve: DndMotion.emphasizedCurve,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (child, animation) {
        final fade = CurvedAnimation(
          parent: animation,
          curve: DndMotion.standardCurve,
        );
        final scale = Tween<double>(begin: 0.98, end: 1.0).animate(fade);
        return FadeTransition(
          opacity: fade,
          child: ScaleTransition(scale: scale, child: child),
        );
      },
      child: child,
    );
  }
}

/// Subtle fade + slide entrance for states and content cards.
class DndEntrance extends StatefulWidget {
  final Widget child;
  final Axis axis;
  final double travel;
  final Duration duration;
  final bool animateOnMount;

  const DndEntrance({
    super.key,
    required this.child,
    this.axis = Axis.vertical,
    this.travel = 10,
    this.duration = DndMotion.standard,
    this.animateOnMount = true,
  });

  @override
  State<DndEntrance> createState() => _DndEntranceState();
}

class _DndEntranceState extends State<DndEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.animateOnMount ? 0 : 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (DndMotion.reduceMotion(context) || !widget.animateOnMount) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animation = CurvedAnimation(
      parent: _controller,
      curve: DndMotion.emphasizedCurve,
    );
    final offset = widget.axis == Axis.horizontal
        ? Offset(widget.travel / 400, 0)
        : Offset(0, widget.travel / 400);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: offset,
          end: Offset.zero,
        ).animate(animation),
        child: widget.child,
      ),
    );
  }
}

/// Animated numeric value for HP, trackers, slots and other changing counts.
class DndAnimatedNumber extends StatefulWidget {
  final int value;
  final String Function(int value)? formatter;
  final TextStyle? style;
  final Duration duration;
  final bool pulse;
  final Color? pulseGlowColor;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final Key? textKey;

  const DndAnimatedNumber({
    super.key,
    required this.value,
    this.formatter,
    this.style,
    this.duration = DndMotion.number,
    this.pulse = false,
    this.pulseGlowColor,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.textKey,
  });

  @override
  State<DndAnimatedNumber> createState() => _DndAnimatedNumberState();
}

class _DndAnimatedNumberState extends State<DndAnimatedNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _from;
  late double _to;
  bool _animateChange = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _from = widget.value.toDouble();
    _to = _from;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = DndMotion.reduceMotion(context);
    if (_reduceMotion) {
      _controller.value = 1;
      _from = widget.value.toDouble();
      _to = _from;
      _animateChange = false;
    }
  }

  @override
  void didUpdateWidget(covariant DndAnimatedNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    if (_reduceMotion) {
      _from = widget.value.toDouble();
      _to = _from;
      _controller.value = 1;
      _animateChange = false;
      return;
    }
    final currentT = DndMotion.emphasizedCurve.transform(_controller.value);
    _from = _from + (_to - _from) * currentT;
    _to = widget.value.toDouble();
    _controller.duration = widget.duration;
    _animateChange = widget.pulse && widget.value > oldWidget.value;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formatter = widget.formatter ?? (value) => value.toString();
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = DndMotion.emphasizedCurve.transform(_controller.value);
        final value = (_from + (_to - _from) * t).round();
        final pulsing = _animateChange && widget.pulse && _controller.value < 1;
        final pulse = pulsing
            ? math.sin(math.pi * _controller.value).clamp(0.0, 1.0)
            : 0.0;
        var style = widget.style;
        if (pulsing && widget.pulseGlowColor != null) {
          style = style?.copyWith(
            shadows: [
              Shadow(
                color: widget.pulseGlowColor!.withValues(alpha: 0.5 * pulse),
                blurRadius: 10,
              ),
            ],
          );
        }
        Widget text = Text(
          key: widget.textKey,
          formatter(value),
          maxLines: widget.maxLines,
          overflow: widget.overflow,
          textAlign: widget.textAlign,
          style: style,
        );
        if (pulsing) {
          text = Transform.scale(scale: 1 + 0.08 * pulse, child: text);
        }
        return text;
      },
    );
  }
}

/// Shared container transform for primary card -> detail page flows.
///
/// Uses the official `animations` package OpenContainer with app motion
/// tokens, a duplicate-tap guard and reduced-motion fallback.
class DndOpenContainer<T> extends StatefulWidget {
  final Widget closedChild;
  final WidgetBuilder openBuilder;
  final ValueChanged<T?>? onClosed;
  final FutureOr<bool> Function()? onBeforeOpen;
  final bool useRootNavigator;
  final double radius;
  final RouteSettings? routeSettings;

  const DndOpenContainer({
    super.key,
    required this.closedChild,
    required this.openBuilder,
    this.onClosed,
    this.onBeforeOpen,
    this.useRootNavigator = false,
    this.radius = 20,
    this.routeSettings,
  });

  @override
  State<DndOpenContainer<T>> createState() => _DndOpenContainerState<T>();
}

class _DndOpenContainerState<T> extends State<DndOpenContainer<T>> {
  bool _opening = false;

  Future<void> _open(VoidCallback openContainer) async {
    if (_opening) return;
    _opening = true;
    try {
      if (widget.onBeforeOpen != null) {
        final allowed = await widget.onBeforeOpen!();
        if (!allowed || !mounted) {
          _opening = false;
          return;
        }
      }
      openContainer();
    } catch (_) {
      _opening = false;
      rethrow;
    }
  }

  Future<void> _openWithoutMotion() async {
    if (_opening) return;
    _opening = true;
    try {
      if (widget.onBeforeOpen != null) {
        final allowed = await widget.onBeforeOpen!();
        if (!allowed || !mounted) return;
      }
      if (!mounted) return;
      final result = await DndNavigator.push<T>(
        context,
        widget.openBuilder,
        useRootNavigator: widget.useRootNavigator,
        settings: widget.routeSettings,
      );
      if (mounted) widget.onClosed?.call(result);
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final radius = BorderRadius.circular(widget.radius);
    if (DndMotion.reduceMotion(context)) {
      return _buildClosedTrigger(onTap: _openWithoutMotion);
    }
    return OpenContainer<T>(
      transitionDuration: DndMotion.containerTransform,
      transitionType: ContainerTransitionType.fadeThrough,
      routeSettings: widget.routeSettings,
      closedColor: p.card,
      openColor: p.surface,
      middleColor: p.surface,
      closedElevation: 0,
      openElevation: 0,
      closedShape: RoundedRectangleBorder(borderRadius: radius),
      openShape: const RoundedRectangleBorder(),
      clipBehavior: Clip.antiAlias,
      useRootNavigator: widget.useRootNavigator,
      tappable: false,
      onClosed: (result) {
        _opening = false;
        widget.onClosed?.call(result);
      },
      closedBuilder: (context, openContainer) {
        return _buildClosedTrigger(onTap: () => _open(openContainer));
      },
      openBuilder: (context, closeContainer) => widget.openBuilder(context),
    );
  }

  Widget _buildClosedTrigger({required VoidCallback onTap}) {
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.radius),
          onTap: _opening ? null : onTap,
          child: _MotionPressable(
            enabled: !_opening,
            child: widget.closedChild,
          ),
        ),
      ),
    );
  }
}

class _MotionPressable extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const _MotionPressable({required this.child, this.enabled = true});

  @override
  State<_MotionPressable> createState() => _MotionPressableState();
}

class _MotionPressableState extends State<_MotionPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = DndMotion.reduceMotion(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled && !reduced
          ? (_) => _setPressed(true)
          : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: widget.enabled && _pressed && !reduced ? 0.985 : 1.0,
        duration: DndMotion.durationFor(context, DndMotion.micro),
        curve: DndMotion.standardCurve,
        child: widget.child,
      ),
    );
  }
}

/// Lightweight size animator for lists whose keyed items enter/leave.
///
/// Wrap a list/section so its height changes smoothly; individual keyed
/// children should use [DndEntrance] for their entrance. No animated-list
/// state duplication is required.
class DndAnimatedListSize extends StatelessWidget {
  final Widget child;
  final AlignmentGeometry alignment;

  const DndAnimatedListSize({
    super.key,
    required this.child,
    this.alignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = DndMotion.reduceMotion(context);
    if (reduce) return child;
    return ClipRect(
      child: AnimatedSize(
        duration: DndMotion.expansion,
        curve: DndMotion.standardCurve,
        alignment: alignment,
        child: child,
      ),
    );
  }
}

/// Crossfades between loading, empty, error and loaded content states.
///
/// Children must carry distinct keys so AnimatedSwitcher can detect changes.
class DndStateSwitcher extends StatelessWidget {
  final Widget child;

  const DndStateSwitcher({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final reduce = DndMotion.reduceMotion(context);
    if (reduce) return child;
    return AnimatedSwitcher(
      duration: DndMotion.short,
      switchInCurve: DndMotion.standardCurve,
      switchOutCurve: DndMotion.emphasizedCurve,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: DndMotion.standardCurve,
        ),
        child: child,
      ),
      child: child,
    );
  }
}
