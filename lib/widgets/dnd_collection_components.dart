import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/weapon_property_codes.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

export 'package:dnd/widgets/dnd_dropdown.dart';

const List<String> dndStandardWeaponProperties = [
  'Ammunition',
  'Finesse',
  'Heavy',
  'Light',
  'Loading',
  'Range',
  'Reach',
  'Special',
  'Thrown',
  'Two-Handed',
  'Versatile',
];

/// Splits a stored comma-separated property field into clean unique labels.
/// Known source-qualified wiki codes (for example `F|XPHB`) are normalized.
List<String> parseDndProperties(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final seen = <String>{};
  final result = <String>[];
  for (final token in raw.split(RegExp(r'[,\n]'))) {
    final label = normalizeWeaponPropertyToken(token);
    if (label.isEmpty) continue;
    if (seen.add(label.toLowerCase())) result.add(label);
  }
  return result;
}

String joinDndProperties(Iterable<String> properties) {
  final seen = <String>{};
  final result = <String>[];
  for (final raw in properties) {
    final label = raw.trim();
    if (label.isEmpty) continue;
    if (seen.add(label.toLowerCase())) result.add(label);
  }
  return result.join(', ');
}

String? formatDndWeight(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  return '$value lb';
}

String? formatDndValue(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  return '$value gp';
}

/// Text field with a compact uppercase label used inside shared editors.
class DndLabeledTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? errorText;
  final int maxLines;
  final int? minLines;
  final bool autofocus;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  const DndLabeledTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.errorText,
    this.maxLines = 1,
    this.minLines,
    this.autofocus = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          autofocus: autofocus,
          enabled: enabled,
          maxLines: maxLines,
          minLines: minLines,
          keyboardType:
              keyboardType ??
              (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
          textInputAction: textInputAction,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.35,
            color: p.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            errorText: errorText,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            suffixIcon: suffixIcon,
          ),
        ),
      ],
    );
  }
}

/// Labeled dropdown field used inside shared editors.
class DndLabeledDropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final bool enabled;

  const DndLabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        DndDropdownButtonFormField<T>(
          // ignore: deprecated_member_use
          value: value,
          items: items,
          onChanged: enabled ? onChanged : null,
          isExpanded: true,
          isDense: true,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            color: p.textPrimary,
          ),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }
}

/// Lays out form fields in two columns when horizontal space allows.
class DndResponsiveFieldWrap extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final double runSpacing;
  final double minColumnWidth;

  const DndResponsiveFieldWrap({
    super.key,
    required this.children,
    this.spacing = 12,
    this.runSpacing = 12,
    this.minColumnWidth = 400,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= minColumnWidth;
        if (!twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: runSpacing),
                children[i],
              ],
            ],
          );
        }
        final width = (constraints.maxWidth - spacing) / 2;
        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}

/// Shared summary header with a labeled primary add action.
class DndCollectionHeader extends StatelessWidget {
  final String summary;
  final String summaryIconAsset;
  final String addLabel;
  final String addIconAsset;
  final VoidCallback? onAdd;
  final Widget? secondaryAction;

  const DndCollectionHeader({
    super.key,
    required this.summary,
    this.summaryIconAsset = DndIcons.star,
    required this.addLabel,
    this.addIconAsset = DndIcons.inspiration,
    required this.onAdd,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final summaryRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DndIcon(summaryIconAsset, size: 17, color: p.gold),
        const SizedBox(width: 8),
        Flexible(
          child: DndFadeSwitcher(
            child: Text(
              summary,
              key: ValueKey(summary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: p.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              summaryRow,
              if (onAdd != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (secondaryAction != null) ...[
                      secondaryAction!,
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: DndPrimaryButton(
                        label: addLabel,
                        iconAsset: addIconAsset,
                        onPressed: onAdd,
                        expand: true,
                      ),
                    ),
                  ],
                ),
              ] else if (secondaryAction != null) ...[
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: secondaryAction),
              ],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: summaryRow),
            if (secondaryAction != null) ...[
              secondaryAction!,
              const SizedBox(width: 10),
            ],
            if (onAdd != null)
              DndPrimaryButton(
                label: addLabel,
                iconAsset: addIconAsset,
                onPressed: onAdd,
              ),
          ],
        );
      },
    );
  }
}

/// Shared search input used by the character collection tabs.
class DndCollectionSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String clearTooltip;

  const DndCollectionSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    required this.clearTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: hintText,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.all(13),
            child: DndIcon(DndIcons.search, size: 18, color: p.textMuted),
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: clearTooltip,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: p.textSecondary,
                  ),
                  onPressed: onClear,
                ),
        ),
      ),
    );
  }
}

class DndFilterOption<T> {
  final T value;
  final String label;

  const DndFilterOption({required this.value, required this.label});
}

class DndFilterChips<T> extends StatelessWidget {
  final List<DndFilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const DndFilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          _DndFilterPill<T>(
            option: option,
            selected: option.value == selected,
            onSelected: onSelected,
          ),
      ],
    );
  }
}

class _DndFilterPill<T> extends StatelessWidget {
  final DndFilterOption<T> option;
  final bool selected;
  final ValueChanged<T> onSelected;

  const _DndFilterPill({
    required this.option,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tint = p.isDark ? p.goldBright : p.gold;
    final radius = BorderRadius.circular(DndRadius.pill);
    final reduceMotion = DndMotion.reduceMotion(context);
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.5,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      height: 1.2,
      color: selected ? tint : p.textSecondary,
    );
    return Semantics(
      button: true,
      selected: selected,
      child: DndPressable(
        pressedScale: 0.96,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onSelected(option.value),
            child: AnimatedContainer(
              duration: DndMotion.durationFor(context, DndMotion.short),
              curve: DndMotion.standardCurve,
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? tint.withValues(alpha: p.isDark ? 0.20 : 0.14)
                    : Color.alphaBlend(
                        p.card.withValues(alpha: p.isDark ? 0.35 : 0.5),
                        p.surfaceAlt,
                      ),
                borderRadius: radius,
                border: Border.all(
                  color: selected ? tint.withValues(alpha: 0.7) : p.border,
                ),
              ),
              child: reduceMotion
                  ? Text(option.label, style: style)
                  : AnimatedDefaultTextStyle(
                      duration: DndMotion.short,
                      curve: DndMotion.standardCurve,
                      style: style,
                      child: Text(option.label),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact icon + text stat chip used on cards and details.
class DndStatChip extends StatelessWidget {
  final String iconAsset;
  final String label;
  final Color? color;
  final bool emphasized;

  const DndStatChip({
    super.key,
    required this.iconAsset,
    required this.label,
    this.color,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tint = color ?? p.gold;
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          tint.withValues(
            alpha: emphasized
                ? (p.isDark ? 0.18 : 0.12)
                : (p.isDark ? 0.08 : 0.05),
          ),
          p.surfaceAlt,
        ),
        borderRadius: BorderRadius.circular(DndRadius.sm),
        border: Border.all(
          color: tint.withValues(alpha: emphasized ? 0.5 : 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DndIcon(iconAsset, size: 14, color: tint),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
                height: 1.25,
                color: emphasized ? p.textPrimary : p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral display chip for weapon properties and similar tags.
class DndTagChip extends StatelessWidget {
  final String label;
  final Color? color;

  const DndTagChip({super.key, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tint = color ?? p.gold;
    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: p.isDark ? 0.10 : 0.07),
        borderRadius: BorderRadius.circular(DndRadius.pill),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
          color: p.isDark
              ? tint
              : Color.alphaBlend(tint.withValues(alpha: 0.85), p.textPrimary),
        ),
      ),
    );
  }
}

/// Shared card layout for weapons, spells and equipment entries.
class DndCollectionCard extends StatelessWidget {
  final String iconAsset;
  final Color accentColor;
  final String title;
  final List<Widget> badges;
  final List<Widget> stats;
  final String description;
  final VoidCallback onTap;
  final Widget? quickAction;
  final Widget? menu;

  const DndCollectionCard({
    super.key,
    required this.iconAsset,
    required this.accentColor,
    required this.title,
    this.badges = const [],
    this.stats = const [],
    this.description = '',
    required this.onTap,
    this.quickAction,
    this.menu,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return DndCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      accentColor: accentColor,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DndIconBadge(
            asset: iconAsset,
            size: 46,
            iconSize: 25,
            color: accentColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cinzel',
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                      height: 1.22,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 6, children: badges),
                ],
                if (stats.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, runSpacing: 6, children: stats),
                ],
                if (description.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    description.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (quickAction != null || menu != null) ...[
            const SizedBox(width: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [?quickAction, ?menu],
            ),
          ],
        ],
      ),
    );
  }
}

class DndMenuItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final String? iconAsset;
  final bool destructive;

  const DndMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.iconAsset,
    this.destructive = false,
  });
}

class DndOverflowMenu<T> extends StatelessWidget {
  final String tooltip;
  final List<DndMenuItem<T>> items;
  final ValueChanged<T>? onSelected;
  final void Function(T value, DndDialogOrigin origin)? onSelectedWithOrigin;

  const DndOverflowMenu({
    super.key,
    required this.tooltip,
    required this.items,
    this.onSelected,
    this.onSelectedWithOrigin,
  }) : assert(onSelected != null || onSelectedWithOrigin != null);

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Builder(
      builder: (anchorContext) => PopupMenuButton<T>(
        popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: Icon(Icons.more_vert_rounded, size: 21, color: p.textSecondary),
        onSelected: (value) {
          if (onSelectedWithOrigin != null) {
            onSelectedWithOrigin!(
              value,
              DndDialogOrigin.fromContext(anchorContext),
            );
          } else {
            onSelected!(value);
          }
        },
        itemBuilder: (context) => [
          for (final item in items)
            PopupMenuItem<T>(
              value: item.value,
              child: Row(
                children: [
                  if (item.iconAsset != null)
                    DndIcon(
                      item.iconAsset!,
                      size: 18,
                      color: item.destructive ? p.error : p.gold,
                    )
                  else if (item.icon != null)
                    Icon(
                      item.icon,
                      size: 18,
                      color: item.destructive ? p.error : p.gold,
                    ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      item.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: item.destructive ? p.error : p.textPrimary,
                      ),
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

/// Responsive detail/form sheet: bottom sheet on compact widths, centered
/// dialog on wider screens.
Future<T?> showDndSheet<T>(
  BuildContext context, {
  required Widget Function(BuildContext context, bool isWide) builder,
}) {
  final isWide = MediaQuery.sizeOf(context).width >= 700;
  if (isWide) {
    return showDndDialog<T>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: builder(dialogContext, true),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (sheetContext) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.92,
          ),
          child: builder(sheetContext, false),
        ),
      );
    },
  );
}

class DndSheetFrame extends StatelessWidget {
  final bool isWide;
  final String title;
  final String? subtitle;
  final String? iconAsset;
  final Color? iconColor;
  final Widget body;
  final List<Widget> actions;

  const DndSheetFrame({
    super.key,
    required this.isWide,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.iconColor,
    required this.body,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final theme = Theme.of(context);
    final radius = isWide
        ? BorderRadius.circular(DndRadius.xl)
        : const BorderRadius.vertical(top: Radius.circular(DndRadius.xxl));
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: p.surfaceGradient,
        borderRadius: radius,
        border: Border.all(color: p.gold.withValues(alpha: 0.32), width: 1),
        boxShadow: [
          BoxShadow(
            color: p.shadowSoft,
            blurRadius: isWide ? 32 : 24,
            offset: Offset(0, isWide ? 14 : -4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isWide)
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      color: p.textMuted.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, isWide ? 20 : 14, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (iconAsset != null) ...[
                      DndIconBadge(
                        asset: iconAsset!,
                        size: 42,
                        iconSize: 23,
                        color: iconColor ?? p.gold,
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontSize: 19,
                                height: 1.2,
                              ),
                            ),
                          ),
                          if (subtitle != null && subtitle!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      icon: DndIcon(
                        DndIcons.close,
                        size: 18,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: DndEntrance(
                    duration: DndMotion.short,
                    travel: 6,
                    child: body,
                  ),
                ),
              ),
              if (actions.isNotEmpty) ...[
                Divider(height: 1, color: p.divider),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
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
    );
  }
}

/// Grouped section inside sheets (uppercase gold label + content).
class DndSheetSection extends StatelessWidget {
  final String title;
  final String? iconAsset;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const DndSheetSection({
    super.key,
    required this.title,
    this.iconAsset,
    required this.child,
    this.padding = const EdgeInsets.only(bottom: 18),
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (iconAsset != null) ...[
                DndIcon(iconAsset!, size: 15, color: p.gold),
                const SizedBox(width: 7),
              ],
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: p.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    );
  }
}

/// Editable chips for weapon properties with standard suggestions and custom
/// entries.
class DndPropertyEditor extends StatefulWidget {
  final List<String> value;
  final ValueChanged<List<String>> onChanged;
  final String hintText;
  final String suggestedLabel;
  final String Function(String property)? removeTooltipBuilder;

  const DndPropertyEditor({
    super.key,
    required this.value,
    required this.onChanged,
    required this.hintText,
    required this.suggestedLabel,
    this.removeTooltipBuilder,
  });

  @override
  State<DndPropertyEditor> createState() => _DndPropertyEditorState();
}

class _DndPropertyEditorState extends State<DndPropertyEditor> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final additions = parseDndProperties(raw);
    if (additions.isEmpty) return;
    final next = [...widget.value];
    for (final addition in additions) {
      final exists = next.any(
        (item) => item.toLowerCase() == addition.toLowerCase(),
      );
      if (!exists) next.add(addition);
    }
    widget.onChanged(next);
    _controller.clear();
  }

  void _remove(String property) {
    widget.onChanged(widget.value.where((item) => item != property).toList());
  }

  void _toggleSuggestion(String property) {
    final exists = widget.value.any(
      (item) => item.toLowerCase() == property.toLowerCase(),
    );
    if (exists) {
      widget.onChanged(
        widget.value
            .where((item) => item.toLowerCase() != property.toLowerCase())
            .toList(),
      );
    } else {
      widget.onChanged([...widget.value, property]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final selectedLower = widget.value.map((e) => e.toLowerCase()).toSet();
    final suggestions = dndStandardWeaponProperties
        .where((property) => !selectedLower.contains(property.toLowerCase()))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.value.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final property in widget.value)
                Container(
                  constraints: const BoxConstraints(minHeight: 34),
                  padding: const EdgeInsets.only(left: 11, right: 4),
                  decoration: BoxDecoration(
                    color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(DndRadius.pill),
                    border: Border.all(color: p.gold.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          property,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      Tooltip(
                        message:
                            widget.removeTooltipBuilder?.call(property) ??
                            MaterialLocalizations.of(context)
                                .deleteButtonTooltip,
                        child: Semantics(
                          button: true,
                          label:
                              widget.removeTooltipBuilder?.call(property) ??
                              MaterialLocalizations.of(context)
                                  .deleteButtonTooltip,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(DndRadius.pill),
                            onTap: () => _remove(property),
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Icon(
                                Icons.close_rounded,
                                size: 15,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (widget.value.isNotEmpty) const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.done,
                onSubmitted: _add,
                decoration: InputDecoration(
                  hintText: widget.hintText,
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: MaterialLocalizations.of(context).okButtonLabel,
              onPressed: () => _add(_controller.text),
              icon: const Icon(Icons.add_rounded, size: 20),
            ),
          ],
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            widget.suggestedLabel.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final suggestion in suggestions)
                DndTappableTagChip(
                  label: suggestion,
                  color: p.textSecondary,
                  onTap: () => _toggleSuggestion(suggestion),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// Keep the suggestion chips tappable without duplicating chip styling.
class DndTappableTagChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const DndTappableTagChip({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(DndRadius.pill),
          onTap: onTap,
          child: DndTagChip(label: label, color: color),
        ),
      ),
    );
  }
}

/// Opens the shared New/Import options sheet.
Future<void> showDndAddOptionsSheet(
  BuildContext context, {
  required String title,
  required String newLabel,
  required String importLabel,
  required VoidCallback onNew,
  required VoidCallback onImport,
  bool canImport = true,
}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
    showDragHandle: true,
    builder: (sheetContext) {
      final p = DndPalette.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              DndActionTile(
                title: newLabel,
                iconAsset: DndIcons.inspiration,
                accentColor: p.gold,
                onTap: () => Navigator.of(sheetContext).pop('new'),
              ),
              if (canImport) ...[
                const SizedBox(height: 10),
                DndActionTile(
                  title: importLabel,
                  iconAsset: DndIcons.book,
                  accentColor: p.accentTeal,
                  onTap: () => Navigator.of(sheetContext).pop('wiki'),
                ),
              ],
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (choice == 'new') {
    onNew();
  } else if (choice == 'wiki' && canImport) {
    onImport();
  }
}
