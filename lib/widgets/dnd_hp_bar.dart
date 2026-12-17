import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_palette.dart';

/// Returns the semantic HP color for a clamped current/max HP ratio.
///
/// Green (healthy) at 100–60%, amber (warning) below 60% down to 30%, and red
/// (damage) below 30%.
Color hpZoneColor(double ratio, DndPalette p) {
  if (ratio >= 0.6) return p.health;
  if (ratio >= 0.3) return p.warning;
  return p.damage;
}

/// Themed HP bar with threshold-colored fill and an optional temp HP sliver.
///
/// The fill width animates (default 300 ms), while the zone color eases over
/// 300 ms when HP crosses a threshold. Temp HP is rendered as a thin opaque
/// strip along the inside bottom edge of the bar without covering the HP fill
/// above it and its width updates immediately.
class DndHpBar extends StatefulWidget {
  static const Key fillKey = ValueKey('dnd-hp-bar-fill');
  static const Key fillPositionedKey = ValueKey('dnd-hp-bar-fill-positioned');
  static const Key fillGlintKey = ValueKey('dnd-hp-bar-fill-glint');
  static const Key trailKey = ValueKey('dnd-hp-bar-trail');
  static const Key trailPositionedKey = ValueKey('dnd-hp-bar-trail-positioned');
  static const Key tempKey = ValueKey('dnd-hp-bar-temp');
  static const Key trackKey = ValueKey('dnd-hp-bar-track');
  static const Key glowKey = ValueKey('dnd-hp-bar-glow');

  final int current;
  final int max;
  final double height;
  final double borderRadius;
  final int tempHp;
  final double tempSliverHeight;
  final Duration widthDuration;

  const DndHpBar({
    super.key,
    required this.current,
    required this.max,
    required this.height,
    required this.borderRadius,
    this.tempHp = 0,
    this.tempSliverHeight = 6,
    this.widthDuration = const Duration(milliseconds: 300),
  });

  @override
  State<DndHpBar> createState() => _DndHpBarState();
}

class _DndHpBarState extends State<DndHpBar>
    with SingleTickerProviderStateMixin {
  static const Duration _trailDuration = Duration(milliseconds: 680);
  static const Curve _trailCurve = Interval(
    0.18,
    1,
    curve: Curves.easeOutCubic,
  );

  late final AnimationController _healController;
  bool _reduceMotion = false;
  bool _trailVisible = false;
  Duration _trailAnimationDuration = Duration.zero;
  Curve _trailAnimationCurve = Curves.linear;

  double _ratioFor(int current, int max) =>
      max > 0 ? (current / max).clamp(0.0, 1.0).toDouble() : 0.0;

  @override
  void initState() {
    super.initState();
    _healController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion) {
      _healController.stop();
    }
  }

  @override
  void didUpdateWidget(covariant DndHpBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldRatio = _ratioFor(oldWidget.current, oldWidget.max);
    final newRatio = _ratioFor(widget.current, widget.max);
    if (newRatio < oldRatio) {
      _trailVisible = true;
      _trailAnimationDuration = _reduceMotion ? Duration.zero : _trailDuration;
      _trailAnimationCurve = _reduceMotion ? Curves.linear : _trailCurve;
    } else if (newRatio > oldRatio) {
      _trailVisible = false;
      _trailAnimationDuration = Duration.zero;
      _trailAnimationCurve = Curves.linear;
      if (!_reduceMotion) {
        _healController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _healController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final current = widget.current;
    final max = widget.max;
    final tempHp = widget.tempHp;
    final tempSliverHeight = widget.tempSliverHeight;
    final borderRadius = widget.borderRadius;
    final height = widget.height;
    final widthDuration = widget.widthDuration;
    final ratio = _ratioFor(current, max);
    final tempRatio = max > 0 ? (tempHp / max).clamp(0.0, 1.0).toDouble() : 0.0;
    final zoneColor = hpZoneColor(ratio, p);
    final critical = ratio < 0.3;
    final duration = _reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300);
    final radius = BorderRadius.circular(borderRadius);
    final outlineColor = critical
        ? p.damage.withValues(alpha: p.isDark ? 0.62 : 0.55)
        : p.borderStrong.withValues(alpha: p.isDark ? 0.62 : 0.68);
    final trackTop = Color.alphaBlend(
      Colors.black.withValues(alpha: p.isDark ? 0.18 : 0.06),
      p.surfaceAlt,
    );
    final tempColor = Color.lerp(
      p.tempHealth,
      Colors.white,
      p.isDark ? 0.22 : 0.14,
    )!;
    final tempRadius = BorderRadius.circular(tempSliverHeight / 2);

    return AnimatedBuilder(
      animation: _healController,
      builder: (context, _) {
        final healPulse = _reduceMotion
            ? 0.0
            : math.sin(math.pi * _healController.value).clamp(0.0, 1.0);
        final pulseActive = healPulse > 0.01;
        final shadows = <BoxShadow>[
          if (critical)
            BoxShadow(
              color: p.damage.withValues(alpha: p.isDark ? 0.34 : 0.24),
              blurRadius: 10,
              spreadRadius: 0.5,
            ),
          if (pulseActive)
            BoxShadow(
              color: p.health.withValues(
                alpha: (p.isDark ? 0.54 : 0.38) * healPulse,
              ),
              blurRadius: 12,
              spreadRadius: 1.0,
            ),
        ];

        return AnimatedContainer(
          key: DndHpBar.glowKey,
          duration: pulseActive ? Duration.zero : duration,
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: shadows.isEmpty ? null : shadows,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: outlineColor),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: SizedBox(
              width: double.infinity,
              height: height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final barWidth = constraints.maxWidth;
                  final availableTempWidth = barWidth > 4 ? barWidth - 4 : 0.0;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        key: DndHpBar.trackKey,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [trackTop, p.surfaceAlt],
                          ),
                        ),
                      ),
                      AnimatedPositioned(
                        key: DndHpBar.trailPositionedKey,
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: barWidth * ratio,
                        duration: _trailAnimationDuration,
                        curve: _trailAnimationCurve,
                        child: IgnorePointer(
                          child: Opacity(
                            key: DndHpBar.trailKey,
                            opacity: _trailVisible ? 1 : 0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    p.damage.withValues(
                                      alpha: p.isDark ? 0.62 : 0.48,
                                    ),
                                    Color.lerp(p.damage, p.gold, 0.18)!
                                        .withValues(
                                          alpha: p.isDark ? 0.55 : 0.42,
                                        ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      AnimatedPositioned(
                        key: DndHpBar.fillPositionedKey,
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: barWidth * ratio,
                        duration: _reduceMotion ? Duration.zero : widthDuration,
                        curve: Curves.easeOutCubic,
                        child: AnimatedContainer(
                          key: DndHpBar.fillKey,
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                zoneColor,
                                Color.lerp(zoneColor, p.gold, 0.22)!,
                              ],
                            ),
                          ),
                          foregroundDecoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withValues(
                                  alpha: p.isDark ? 0.16 : 0.24,
                                ),
                                Colors.transparent,
                                Colors.black.withValues(
                                  alpha: p.isDark ? 0.16 : 0.08,
                                ),
                              ],
                              stops: const [0, 0.42, 1],
                            ),
                          ),
                          child: ratio > 0
                              ? Align(
                                  alignment: Alignment.centerRight,
                                  child: SizedBox(
                                    key: DndHpBar.fillGlintKey,
                                    width: 2,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.white.withValues(
                                              alpha: p.isDark ? 0.42 : 0.55,
                                            ),
                                            Colors.white.withValues(
                                              alpha: p.isDark ? 0.14 : 0.22,
                                            ),
                                            Colors.transparent,
                                          ],
                                          stops: const [0, 0.45, 1],
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ),
                      if (tempHp > 0)
                        Positioned(
                          key: DndHpBar.tempKey,
                          left: 2,
                          bottom: 2,
                          width: availableTempWidth * tempRatio,
                          height: tempSliverHeight,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: tempRadius,
                              boxShadow: [
                                BoxShadow(
                                  color: tempColor.withValues(alpha: 0.62),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: tempRadius,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ColoredBox(color: tempColor),
                                  CustomPaint(
                                    painter: _TempStripePainter(
                                      color: Colors.white.withValues(
                                        alpha: p.isDark ? 0.24 : 0.30,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TempStripePainter extends CustomPainter {
  static const double _spacing = 4;
  static const double _strokeWidth = 1.4;

  final Color color;

  const _TempStripePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (
      double x = -size.height;
      x < size.width + size.height;
      x += _spacing
    ) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TempStripePainter oldDelegate) =>
      oldDelegate.color != color;
}
