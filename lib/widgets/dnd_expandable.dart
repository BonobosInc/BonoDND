import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';

/// Shared Material 3 expandable section used instead of raw [ExpansionTile].
///
/// Animates size and opacity of the content and rotates the chevron with the
/// centralized motion tokens. Reduced-motion users get an instant toggle.
class DndExpansionSection extends StatefulWidget {
  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final List<Widget> children;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onExpansionChanged;
  final EdgeInsetsGeometry tilePadding;
  final EdgeInsetsGeometry childrenPadding;
  final Color? iconColor;
  final Color? collapsedIconColor;
  final Color? backgroundColor;
  final Color? collapsedBackgroundColor;
  final ShapeBorder? shape;
  final ShapeBorder? collapsedShape;
  final bool maintainState;
  final Key? headerKey;

  const DndExpansionSection({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    required this.children,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
    this.tilePadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    this.childrenPadding = const EdgeInsets.fromLTRB(12, 0, 12, 12),
    this.iconColor,
    this.collapsedIconColor,
    this.backgroundColor,
    this.collapsedBackgroundColor,
    this.shape,
    this.collapsedShape,
    this.maintainState = false,
    this.headerKey,
  });

  @override
  State<DndExpansionSection> createState() => _DndExpansionSectionState();
}

class _DndExpansionSectionState extends State<DndExpansionSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant DndExpansionSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initiallyExpanded != widget.initiallyExpanded && !_expanded) {
      _expanded = widget.initiallyExpanded;
    }
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    widget.onExpansionChanged?.call(_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final reduced = DndMotion.reduceMotion(context);
    final duration = DndMotion.durationFor(context, DndMotion.expansion);
    final accent =
        (_expanded ? widget.iconColor : widget.collapsedIconColor) ?? p.gold;
    final shape = _expanded ? widget.shape : widget.collapsedShape;
    final header = Material(
      color: Colors.transparent,
      shape: shape,
      child: InkWell(
        key: widget.headerKey,
        onTap: _toggle,
        borderRadius: shape is RoundedRectangleBorder
            ? shape.borderRadius.resolve(Directionality.of(context))
            : null,
        child: Padding(
          padding: widget.tilePadding,
          child: Row(
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    widget.title,
                    if (widget.subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: widget.subtitle,
                      ),
                  ],
                ),
              ),
              if (widget.trailing != null) widget.trailing!,
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: _expanded ? 0.5 : 0,
                duration: duration,
                curve: DndMotion.standardCurve,
                child: Icon(Icons.keyboard_arrow_down_rounded, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
    if (reduced) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          if (_expanded)
            Padding(padding: widget.childrenPadding, child: _buildChildren()),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        ClipRect(
          child: AnimatedSize(
            duration: duration,
            curve: DndMotion.standardCurve,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: widget.childrenPadding,
                    child: DndEntrance(
                      duration: DndMotion.short,
                      travel: 6,
                      child: _buildChildren(),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }

  Widget _buildChildren() {
    return Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: widget.children,
      ),
    );
  }
}
