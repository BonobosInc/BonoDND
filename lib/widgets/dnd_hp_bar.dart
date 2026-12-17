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
class DndHpBar extends StatelessWidget {
  static const Key fillKey = ValueKey('dnd-hp-bar-fill');
  static const Key fillPositionedKey = ValueKey('dnd-hp-bar-fill-positioned');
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
    this.tempSliverHeight = 4,
    this.widthDuration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final ratio = max > 0 ? (current / max).clamp(0.0, 1.0).toDouble() : 0.0;
    final tempRatio = max > 0 ? (tempHp / max).clamp(0.0, 1.0).toDouble() : 0.0;
    final zoneColor = hpZoneColor(ratio, p);
    final critical = ratio < 0.3;
    final duration = reduceMotion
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
      p.isDark ? 0.18 : 0.10,
    )!;
    final tempRadius = BorderRadius.circular(tempSliverHeight / 2);

    return AnimatedContainer(
      key: glowKey,
      duration: duration,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: critical
            ? [
                BoxShadow(
                  color: p.damage.withValues(alpha: p.isDark ? 0.34 : 0.24),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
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
                    key: trackKey,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [trackTop, p.surfaceAlt],
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    key: fillPositionedKey,
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: barWidth * ratio,
                    duration: reduceMotion ? Duration.zero : widthDuration,
                    curve: Curves.easeOutCubic,
                    child: AnimatedContainer(
                      key: fillKey,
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
                    ),
                  ),
                  if (tempHp > 0)
                    Positioned(
                      key: tempKey,
                      left: 2,
                      bottom: 2,
                      width: availableTempWidth * tempRatio,
                      height: tempSliverHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: tempRadius,
                          boxShadow: [
                            BoxShadow(
                              color: tempColor.withValues(alpha: 0.55),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: tempRadius,
                          child: ColoredBox(color: tempColor),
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
  }
}
