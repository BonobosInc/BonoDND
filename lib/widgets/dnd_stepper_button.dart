import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_palette.dart';

int stepCountValue(int current, int delta, {bool allowNegative = false}) {
  final next = current + delta;
  return allowNegative || next >= 0 ? next : 0;
}

/// Bordered +/- stepper button matching the ability-stats dialog.
///
/// Single tap steps once; press-and-hold repeats at [repeatInterval]. Passing a
/// null [onStep] renders the same button in its disabled state.
class DndStepButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onStep;
  final Duration repeatInterval;

  /// Gesture-free accessible label for buttons that must keep press-and-hold.
  ///
  /// Unlike [tooltip], this does not install a tooltip long-press recognizer,
  /// so the stepper's repeat gesture stays available.
  final String? semanticLabel;

  /// Standard button tooltip. Long-press tooltips can claim the hold gesture,
  /// so press-and-hold controls should use [semanticLabel] instead.
  final String? tooltip;

  const DndStepButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onStep,
    this.repeatInterval = const Duration(milliseconds: 100),
    this.semanticLabel,
    this.tooltip,
  });

  @override
  State<DndStepButton> createState() => _DndStepButtonState();
}

class _DndStepButtonState extends State<DndStepButton> {
  Timer? _repeatTimer;

  bool get _enabled => widget.onStep != null;

  void _startRepeating() {
    if (!_enabled) return;
    _stopRepeating();
    widget.onStep!();
    _repeatTimer = Timer.periodic(widget.repeatInterval, (_) {
      if (!mounted) return;
      widget.onStep?.call();
    });
  }

  void _stopRepeating() {
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  @override
  void didUpdateWidget(covariant DndStepButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) _stopRepeating();
  }

  @override
  void dispose() {
    _stopRepeating();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final iconColor = _enabled
        ? widget.color
        : widget.color.withValues(alpha: p.isDark ? 0.32 : 0.36);
    Widget button = IconButton(
      tooltip: widget.semanticLabel == null ? widget.tooltip : null,
      style: IconButton.styleFrom(
        backgroundColor: p.surfaceAlt,
        disabledBackgroundColor: p.surfaceAlt.withValues(alpha: 0.55),
        side: BorderSide(
          color: _enabled
              ? p.border
              : p.border.withValues(alpha: p.isDark ? 0.45 : 0.55),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.sm),
        ),
        minimumSize: const Size(44, 44),
      ),
      icon: Icon(widget.icon, color: iconColor),
      onPressed: widget.onStep,
    );
    if (widget.semanticLabel != null) {
      button = Semantics(
        label: widget.semanticLabel,
        button: true,
        enabled: _enabled,
        child: ExcludeSemantics(child: button),
      );
    }
    return GestureDetector(
      onLongPressStart: _enabled ? (_) => _startRepeating() : null,
      onLongPressEnd: _enabled ? (_) => _stopRepeating() : null,
      onLongPressCancel: _enabled ? _stopRepeating : null,
      child: button,
    );
  }
}
