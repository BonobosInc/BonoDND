import 'package:material_ui/material_ui.dart';

import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_stepper_button.dart';
import 'package:dnd/widgets/dnd_unsaved_guard.dart';

class TrackerEditorResult {
  final String name;
  final int value;
  final int max;
  final String type;
  final bool deleted;

  const TrackerEditorResult.save({
    required this.name,
    required this.value,
    required this.max,
    required this.type,
  }) : deleted = false;

  const TrackerEditorResult.delete()
    : name = '',
      value = 0,
      max = 0,
      type = 'never',
      deleted = true;
}

/// Shows the shared create/edit tracker dialog.
Future<TrackerEditorResult?> showTrackerEditorDialog(
  BuildContext context, {
  String initialName = '',
  int initialValue = 0,
  int initialMax = 0,
  String initialType = 'never',
  bool isEditing = false,
}) {
  return showDndDialog<TrackerEditorResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _TrackerEditorDialog(
      initialName: initialName,
      initialValue: initialValue,
      initialMax: initialMax,
      initialType: initialType,
      isEditing: isEditing,
    ),
  );
}

class TrackerCard extends StatelessWidget {
  final String name;
  final int value;
  final int? max;
  final String? type;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const TrackerCard({
    super.key,
    required this.name,
    required this.value,
    this.max,
    this.type,
    required this.onEdit,
    required this.onDelete,
    required this.onIncrement,
    required this.onDecrement,
  });

  int get _maxValue => max ?? 0;

  bool get _hasMax => _maxValue > 0;

  bool get _atMax => _hasMax && value >= _maxValue;

  bool get _isOverMax => _hasMax && value > _maxValue;

  String? get _restIconAsset => switch (type) {
    'long' => DndIcons.camp,
    'short' => DndIcons.rest,
    _ => null,
  };

  String? _restLabel(AppLocalizations loc) => switch (type) {
    'long' => loc.resetsOnLongRest,
    'short' => loc.resetsOnShortRest,
    _ => null,
  };

  Widget _guardedControl({required Widget child, required bool enabled}) {
    // Keep card edit/delete gestures from winning on the control area. Enabled
    // buttons still receive their own taps and long-press repeats; disabled
    // controls absorb the gesture so it does not fall through to the card.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? null : () {},
      onLongPress: () {},
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final restIcon = _restIconAsset;
    final restLabel = _restLabel(loc);
    final incrementEnabled = !_atMax;

    return DndCard(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      onTap: onEdit,
      onLongPress: onDelete,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: p.textSecondary,
                  ),
                ),
              ),
              if (restIcon != null && restLabel != null) ...[
                const SizedBox(width: 4),
                Semantics(
                  label: restLabel,
                  child: ExcludeSemantics(
                    child: Tooltip(
                      message: restLabel,
                      child: DndIcon(
                        restIcon,
                        size: 14,
                        color: p.gold.withValues(alpha: p.isDark ? 0.78 : 0.85),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _guardedControl(
                enabled: value > 0,
                child: DndStepButton(
                  icon: Icons.remove_rounded,
                  color: p.damage,
                  semanticLabel: loc.decreaseTrackerValue,
                  onStep: value > 0 ? onDecrement : null,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        DndAnimatedNumber(
                          value: value,
                          pulse: true,
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            height: 1.05,
                            color: p.textPrimary,
                          ),
                        ),
                        if (_hasMax) ...[
                          const SizedBox(width: 4),
                          if (_isOverMax)
                            Tooltip(
                              message: loc.trackerValueExceedsMaximum,
                              child: Semantics(
                                label: loc.trackerValueExceedsMaximum,
                                child: ExcludeSemantics(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.warning_amber_rounded,
                                        size: 12,
                                        color: p.warning,
                                      ),
                                      const SizedBox(width: 2),
                                      _maxLabel(p, warning: true),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            _maxLabel(p),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              _guardedControl(
                enabled: incrementEnabled,
                child: DndStepButton(
                  icon: Icons.add_rounded,
                  color: p.success,
                  semanticLabel: incrementEnabled
                      ? loc.increaseTrackerValue
                      : loc.trackerValueAtMaximum,
                  onStep: incrementEnabled ? onIncrement : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _maxLabel(DndPalette p, {bool warning = false}) {
    return Text(
      '/ $_maxValue',
      style: TextStyle(
        fontFamily: 'Cinzel',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.1,
        color: warning ? p.warning : p.textSecondary,
      ),
    );
  }
}

class _TrackerEditorDialog extends StatefulWidget {
  final String initialName;
  final int initialValue;
  final int initialMax;
  final String initialType;
  final bool isEditing;

  const _TrackerEditorDialog({
    required this.initialName,
    required this.initialValue,
    required this.initialMax,
    required this.initialType,
    required this.isEditing,
  });

  @override
  State<_TrackerEditorDialog> createState() => _TrackerEditorDialogState();
}

class _TrackerEditorDialogState extends State<_TrackerEditorDialog> {
  late final TextEditingController _nameController;
  late int _value;
  late int _max;
  late String _type;
  late final String _initialType;
  bool _nameTouched = false;

  bool get _isDirty =>
      _nameController.text != widget.initialName ||
      _value != widget.initialValue ||
      _max != widget.initialMax ||
      _type != _initialType;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _value = widget.initialValue;
    _max = widget.initialMax;
    _type = ['never', 'long', 'short'].contains(widget.initialType)
        ? widget.initialType
        : 'never';
    _initialType = _type;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _nameIsEmpty => _nameController.text.trim().isEmpty;

  bool get _hasMax => _max > 0;

  bool get _isOverMax => _hasMax && _value > _max;

  void _stepCurrent(int delta) {
    setState(() {
      final next = _value + delta;
      if (delta > 0 && _max > 0 && next > _max) return;
      _value = next < 0 ? 0 : next;
    });
  }

  void _stepMax(int delta) {
    setState(() {
      final next = _max + delta;
      _max = next < 0 ? 0 : next;
    });
  }

  void _save() {
    if (_nameIsEmpty) {
      setState(() => _nameTouched = true);
      return;
    }
    Navigator.of(context).pop(
      TrackerEditorResult.save(
        name: _nameController.text.trim(),
        value: _value,
        max: _max,
        type: _type,
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deletetracker,
      message: loc.confirmItemDelete(_nameController.text.trim()),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.time,
      destructive: true,
    );
    if (confirmed && mounted) {
      Navigator.of(context).pop(const TrackerEditorResult.delete());
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final nameError = _nameTouched && _nameIsEmpty
        ? loc.entertrackername
        : null;
    final canIncrementCurrent = _max <= 0 || _value < _max;

    return DndUnsavedGuard(
      isDirty: () => _isDirty,
      child: AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 18, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        title: Row(
          children: [
            Expanded(
              child: Text(widget.isEditing ? loc.edittracker : loc.addtracker),
            ),
            if (widget.isEditing)
              IconButton(
                key: const ValueKey('tracker-delete-button'),
                onPressed: _confirmDelete,
                tooltip: loc.deletetracker,
                style: IconButton.styleFrom(
                  foregroundColor: p.error,
                  backgroundColor: p.error.withValues(alpha: 0.08),
                  hoverColor: p.error.withValues(alpha: 0.12),
                  highlightColor: p.error.withValues(alpha: 0.18),
                  focusColor: p.error.withValues(alpha: 0.12),
                  side: BorderSide(color: p.error.withValues(alpha: 0.28)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(DndRadius.sm),
                  ),
                  minimumSize: const Size(44, 44),
                ),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: p.error,
                ),
              ),
          ],
        ),
        content: SizedBox(
          width: 340,
          child: DndDropdownBounds(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const ValueKey('tracker-name-field'),
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      setState(() => _nameTouched = true);
                    },
                    decoration: InputDecoration(
                      labelText: loc.trackername,
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DndDropdownButtonFormField<String>(
                    key: const ValueKey('tracker-reset-dropdown'),
                    initialValue: _type,
                    isExpanded: true,
                    dropdownColor: p.cardElevated,
                    borderRadius: BorderRadius.circular(DndRadius.md),
                    itemHeight: 48,
                    items: [
                      DropdownMenuItem(value: 'never', child: Text(loc.never)),
                      DropdownMenuItem(
                        value: 'long',
                        child: Text(loc.longrest),
                      ),
                      DropdownMenuItem(
                        value: 'short',
                        child: Text(loc.shortrest),
                      ),
                    ],
                    decoration: InputDecoration(labelText: loc.reset),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _type = value);
                      }
                    },
                  ),
                  const SizedBox(height: 18),
                  Divider(height: 1, color: p.divider),
                  const SizedBox(height: 16),
                  _TrackerValueRow(
                    key: const ValueKey('tracker-current-row'),
                    label: loc.currentvalue,
                    value: _value,
                    decrementTooltip: loc.decreaseTrackerValue,
                    incrementTooltip: canIncrementCurrent
                        ? loc.increaseTrackerValue
                        : loc.trackerValueAtMaximum,
                    onDecrement: _value > 0 ? () => _stepCurrent(-1) : null,
                    onIncrement: canIncrementCurrent
                        ? () => _stepCurrent(1)
                        : null,
                  ),
                  if (_isOverMax)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: p.warning,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              loc.trackerValueExceedsMaximum,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                                color: p.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  _TrackerValueRow(
                    key: const ValueKey('tracker-max-row'),
                    label: loc.maximumvalue,
                    value: _max,
                    decrementTooltip: loc.decreaseTrackerValue,
                    incrementTooltip: loc.increaseTrackerValue,
                    onDecrement: _max > 0 ? () => _stepMax(-1) : null,
                    onIncrement: () => _stepMax(1),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => closeDndEditor(context, () => _isDirty),
            child: Text(loc.abort),
          ),
          FilledButton(
            key: const ValueKey('tracker-save-button'),
            onPressed: _nameIsEmpty ? null : _save,
            child: Text(loc.save),
          ),
        ],
      ),
    );
  }
}

class _TrackerValueRow extends StatelessWidget {
  final String label;
  final int value;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final String decrementTooltip;
  final String incrementTooltip;

  const _TrackerValueRow({
    super.key,
    required this.label,
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
    required this.decrementTooltip,
    required this.incrementTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: p.textSecondary,
            ),
          ),
        ),
        DndStepButton(
          icon: Icons.remove_rounded,
          color: p.damage,
          semanticLabel: decrementTooltip,
          onStep: onDecrement,
        ),
        SizedBox(
          width: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                key: const ValueKey('tracker-value-display'),
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
        ),
        DndStepButton(
          icon: Icons.add_rounded,
          color: p.success,
          semanticLabel: incrementTooltip,
          onStep: onIncrement,
        ),
      ],
    );
  }
}
