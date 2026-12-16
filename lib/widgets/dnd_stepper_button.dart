import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_palette.dart';

int stepCountValue(int current, int delta, {bool allowNegative = false}) {
  final next = current + delta;
  return allowNegative || next >= 0 ? next : 0;
}

/// Bordered +/- stepper button matching the ability-stats edit dialog.
///
/// Single tap steps once; press-and-hold repeats at [repeatInterval].
class DndStepButton extends StatefulWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onStep;
  final Duration repeatInterval;
  final String? tooltip;

  const DndStepButton({
    super.key,
    required this.icon,
    required this.color,
    required this.onStep,
    this.repeatInterval = const Duration(milliseconds: 100),
    this.tooltip,
  });

  @override
  State<DndStepButton> createState() => _DndStepButtonState();
}

class _DndStepButtonState extends State<DndStepButton> {
  Timer? _repeatTimer;

  void _startRepeating() {
    _stopRepeating();
    widget.onStep();
    _repeatTimer = Timer.periodic(widget.repeatInterval, (_) {
      widget.onStep();
    });
  }

  void _stopRepeating() {
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  @override
  void dispose() {
    _stopRepeating();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return GestureDetector(
      onLongPressStart: (_) => _startRepeating(),
      onLongPressEnd: (_) => _stopRepeating(),
      onLongPressCancel: _stopRepeating,
      child: IconButton(
        tooltip: widget.tooltip,
        style: IconButton.styleFrom(
          backgroundColor: p.surfaceAlt,
          side: BorderSide(color: p.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DndRadius.sm),
          ),
          minimumSize: const Size(44, 44),
        ),
        icon: Icon(widget.icon, color: widget.color),
        onPressed: widget.onStep,
      ),
    );
  }
}
