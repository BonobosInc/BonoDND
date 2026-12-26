import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

String spellSchoolLabel(AppLocalizations loc, String code) {
  switch (code.trim().toUpperCase()) {
    case 'A':
      return loc.schoolAbjuration;
    case 'C':
      return loc.schoolConjuration;
    case 'D':
      return loc.schoolDivination;
    case 'E':
    case 'EN':
      return loc.schoolEnchantment;
    case 'V':
    case 'EV':
      return loc.schoolEvocation;
    case 'I':
      return loc.schoolIllusion;
    case 'N':
      return loc.schoolNecromancy;
    case 'T':
      return loc.schoolTransmutation;
    default:
      return loc.schoolNone;
  }
}

String itemTypeLabel(AppLocalizations loc, String typeCode) {
  switch (typeCode) {
    case r'$':
      return loc.itemTypeCurrency;
    case 'A':
      return loc.itemTypeAmmunition;
    case 'LA':
      return loc.itemTypeLightArmor;
    case 'MA':
      return loc.itemTypeMediumArmor;
    case 'HA':
      return loc.itemTypeHeavyArmor;
    case 'M':
      return loc.itemTypeMeleeWeapon;
    case 'P':
      return loc.itemTypePotion;
    case 'R':
      return loc.itemTypeRangedWeapon;
    case 'RD':
      return loc.itemTypeRod;
    case 'RG':
      return loc.itemTypeRing;
    case 'SC':
      return loc.itemTypeScroll;
    case 'S':
      return loc.itemTypeShield;
    case 'W':
      return loc.itemTypeWondrousItem;
    case 'G':
      return loc.itemTypeAdventuringGear;
    case 'T':
      return loc.itemTypeTools;
    case 'AF':
      return loc.itemTypeArtisanFocus;
    case 'TG':
      return loc.itemTypeTradeGoods;
    default:
      return typeCode;
  }
}

String spellLevelLabel(AppLocalizations loc, String level) {
  if (level.trim() == '0') return loc.cantrip;
  return '${loc.level} $level';
}

extension WikiCategoryUi on WikiCategory {
  String label(AppLocalizations loc) {
    switch (this) {
      case WikiCategory.classes:
        return loc.classesKey;
      case WikiCategory.races:
        return loc.races;
      case WikiCategory.backgrounds:
        return loc.backgrounds;
      case WikiCategory.feats:
        return loc.feats;
      case WikiCategory.spells:
        return loc.spells;
      case WikiCategory.creatures:
        return loc.monsters;
      case WikiCategory.items:
        return loc.items;
    }
  }

  String get iconAsset {
    switch (this) {
      case WikiCategory.classes:
        return DndIcons.spellbook;
      case WikiCategory.races:
        return DndIcons.person;
      case WikiCategory.backgrounds:
        return DndIcons.book;
      case WikiCategory.feats:
        return DndIcons.star;
      case WikiCategory.spells:
        return DndIcons.spell;
      case WikiCategory.creatures:
        return DndIcons.monster;
      case WikiCategory.items:
        return DndIcons.loot;
    }
  }

  Color accent(DndPalette p) {
    switch (this) {
      case WikiCategory.classes:
        return p.accentTeal;
      case WikiCategory.races:
        return p.health;
      case WikiCategory.backgrounds:
        return p.accentOrange;
      case WikiCategory.feats:
        return p.gold;
      case WikiCategory.spells:
        return p.accentPurple;
      case WikiCategory.creatures:
        return p.damage;
      case WikiCategory.items:
        return p.accentYellow;
    }
  }
}

WikiCategory? wikiCategoryForEntry(dynamic entry) {
  if (entry is ClassData) return WikiCategory.classes;
  if (entry is RaceData) return WikiCategory.races;
  if (entry is BackgroundData) return WikiCategory.backgrounds;
  if (entry is FeatData) return WikiCategory.feats;
  if (entry is SpellData) return WikiCategory.spells;
  if (entry is Creature) return WikiCategory.creatures;
  if (entry is ItemData) return WikiCategory.items;
  return null;
}

String wikiEntrySubtitle(dynamic entry, AppLocalizations loc) {
  if (entry is SpellData) {
    final school = spellSchoolLabel(loc, entry.school);
    return '${spellLevelLabel(loc, entry.level)} · $school';
  }
  if (entry is Creature) {
    final parts = <String>[
      if (entry.cr.isNotEmpty) '${loc.cr} ${entry.cr}',
      if (entry.type.isNotEmpty) entry.type,
      if (entry.size.isNotEmpty) entry.size,
    ];
    return parts.join(' · ');
  }
  if (entry is ItemData) {
    final parts = <String>[
      itemTypeLabel(loc, entry.type),
      if (entry.weight.isNotEmpty) formatDndWeight(entry.weight) ?? '',
      if (entry.value.isNotEmpty) '${entry.value} gp',
    ];
    return parts.join(' · ');
  }
  if (entry is RaceData) {
    return '${loc.size} ${entry.size} · ${loc.movement} ${formatDndLength('${entry.speed}')}';
  }
  if (entry is BackgroundData) {
    return entry.proficiency;
  }
  if (entry is FeatData) {
    return (entry.prerequisite ?? '').trim();
  }
  if (entry is ClassData) {
    final parts = <String>[
      '${loc.hitDie} d${entry.hd}',
      if (entry.spellAbility.trim().isNotEmpty) entry.spellAbility,
    ];
    return parts.join(' · ');
  }
  return '';
}

class WikiSearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final String hint;
  final bool readOnly;
  final bool autofocus;

  const WikiSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.onTap,
    required this.hint,
    this.readOnly = false,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          focusNode: focusNode,
          readOnly: readOnly,
          autofocus: autofocus,
          onTap: onTap,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14.5,
            color: p.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: p.textMuted,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.all(12),
              child: DndIcon(DndIcons.search, size: 19, color: p.gold),
            ),
            suffixIcon: !readOnly && value.text.isNotEmpty
                ? IconButton(
                    tooltip: AppLocalizations.of(context)!.clearSearch,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: p.textSecondary,
                    ),
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                  )
                : null,
            filled: true,
            fillColor: p.card,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(DndRadius.md),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(DndRadius.md),
              borderSide: BorderSide(color: p.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(DndRadius.md),
              borderSide: BorderSide(color: p.gold.withValues(alpha: 0.75)),
            ),
          ),
        );
      },
    );
  }
}

class WikiFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool showChevron;

  const WikiFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final background = selected
        ? Color.alphaBlend(
            p.gold.withValues(alpha: p.isDark ? 0.18 : 0.12),
            p.surfaceAlt,
          )
        : p.surfaceAlt;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.pill),
          side: BorderSide(color: selected ? p.gold : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final labelWidget = Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? p.textPrimary : p.textSecondary,
                  ),
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 15,
                        color: selected ? p.gold : p.textMuted,
                      ),
                      const SizedBox(width: 5),
                    ],
                    if (constraints.hasBoundedWidth)
                      Flexible(child: labelWidget)
                    else
                      labelWidget,
                    if (showChevron) ...[
                      const SizedBox(width: 2),
                      Icon(
                        Icons.expand_more_rounded,
                        size: 16,
                        color: selected ? p.gold : p.textMuted,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class WikiSourceBadge extends StatelessWidget {
  final dynamic entry;
  final bool compact;

  /// When true renders a single truncated chip (source + edition combined)
  /// instead of a wrap, for tight fixed-height cards.
  final bool singleLine;

  const WikiSourceBadge({
    super.key,
    required this.entry,
    this.compact = false,
    this.singleLine = false,
  });

  @override
  Widget build(BuildContext context) {
    final meta = wikiEntryMeta(entry);
    if (meta == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final sourceLabel = wikiSourceBadgeLabel(entry, loc);
    final edition = wikiEditionLabel(entry, loc);
    final showEdition =
        meta.edition.trim().isNotEmpty &&
        !sourceLabel.contains(meta.edition.trim());
    Widget badge(String text) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 8,
          vertical: compact ? 2 : 3,
        ),
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(DndRadius.pill),
          border: Border.all(color: p.border),
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: compact ? 10 : 10.5,
            fontWeight: FontWeight.w500,
            color: p.textMuted,
          ),
        ),
      );
    }

    if (singleLine) {
      final combined = showEdition ? '$sourceLabel · $edition' : sourceLabel;
      return SizedBox(width: double.infinity, child: badge(combined));
    }
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [badge(sourceLabel), if (showEdition) badge(edition)],
    );
  }
}

class WikiVersionBadge extends StatelessWidget {
  final int count;

  const WikiVersionBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    if (count <= 1) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Container(
      key: const ValueKey('wiki-version-count-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: p.gold.withValues(alpha: p.isDark ? 0.12 : 0.09),
        borderRadius: BorderRadius.circular(DndRadius.pill),
        border: Border.all(color: p.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.layers_outlined, size: 12, color: p.gold),
          const SizedBox(width: 4),
          Text(
            loc.wikiVersionsCount('$count'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: p.gold,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class WikiEntryRow extends StatelessWidget {
  final WikiCategory category;
  final dynamic entry;
  final String? subtitle;
  final String? highlight;
  final String? iconAsset;
  final bool isFavorite;
  final int versionCount;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;
  final ValueChanged<bool>? onSelectionChanged;
  final WidgetBuilder? openBuilder;
  final Future<bool> Function()? onBeforeOpen;
  final ValueChanged<dynamic>? onClosed;

  const WikiEntryRow({
    super.key,
    required this.category,
    required this.entry,
    this.subtitle,
    this.highlight,
    this.iconAsset,
    this.isFavorite = false,
    this.versionCount = 1,
    this.selected = false,
    required this.onTap,
    this.onToggleFavorite,
    this.onSelectionChanged,
    this.openBuilder,
    this.onBeforeOpen,
    this.onClosed,
  });

  Widget _buildSubtitle(AppLocalizations loc, DndPalette p, String sub) {
    final style = TextStyle(
      fontFamily: 'Inter',
      fontSize: 12.5,
      height: 1.35,
      color: p.textSecondary,
    );
    final term = highlight?.trim() ?? '';
    if (term.isEmpty) {
      return Text(
        sub,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }
    final lower = sub.toLowerCase();
    final needle = term.toLowerCase();
    final spans = <TextSpan>[];
    var cursor = 0;
    while (cursor < sub.length) {
      final index = lower.indexOf(needle, cursor);
      if (index < 0) {
        spans.add(TextSpan(text: sub.substring(cursor)));
        break;
      }
      if (index > cursor) {
        spans.add(TextSpan(text: sub.substring(cursor, index)));
      }
      spans.add(
        TextSpan(
          text: sub.substring(index, index + term.length),
          style: style.copyWith(color: p.gold, fontWeight: FontWeight.w700),
        ),
      );
      cursor = index + term.length;
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final accent = category.accent(p);
    final title = wikiEntryName(entry);
    final sub = subtitle ?? wikiEntrySubtitle(entry, loc);
    final card = DndCard(
      onTap: openBuilder == null ? onTap : null,
      elevated: false,
      radius: DndRadius.md,
      accentColor: selected ? accent : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          DndIconBadge(
            asset: iconAsset ?? category.iconAsset,
            size: 40,
            iconSize: 20,
            color: accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                if (sub.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _buildSubtitle(loc, p, sub),
                  ),
                if (wikiEntryMeta(entry) != null ||
                    versionCount > 1 ||
                    selected)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (selected)
                          DndBadge(label: loc.wikiSelected, color: accent),
                        if (wikiEntryMeta(entry) != null)
                          WikiSourceBadge(entry: entry, compact: true),
                        if (versionCount > 1)
                          WikiVersionBadge(count: versionCount),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (onSelectionChanged != null)
            Semantics(
              checked: selected,
              label: '${selected ? loc.wikiSelected : loc.wikiSelect}: $title',
              child: SizedBox(
                width: 48,
                height: 48,
                child: Checkbox(
                  value: selected,
                  onChanged: (value) => onSelectionChanged!(value ?? false),
                  visualDensity: VisualDensity.standard,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
            )
          else if (onToggleFavorite != null)
            IconButton(
              tooltip: isFavorite ? loc.removeFavorite : loc.addFavorite,
              visualDensity: VisualDensity.compact,
              icon: DndAnimatedIconSwap(
                icon: Icon(
                  isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                  key: ValueKey(isFavorite),
                  size: 21,
                  color: isFavorite ? p.gold : p.textMuted,
                ),
              ),
              onPressed: onToggleFavorite,
            )
          else
            Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 22),
        ],
      ),
    );
    if (openBuilder == null) return card;
    return DndOpenContainer<dynamic>(
      radius: DndRadius.md,
      openBuilder: openBuilder!,
      onBeforeOpen: onBeforeOpen,
      onClosed: onClosed,
      closedChild: card,
    );
  }
}

class WikiSavedEntryCard extends StatelessWidget {
  final WikiCategory category;
  final dynamic entry;
  final int versionCount;
  final VoidCallback onTap;

  const WikiSavedEntryCard({
    super.key,
    required this.category,
    required this.entry,
    this.versionCount = 1,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return SizedBox(
      width: 190,
      child: DndCard(
        onTap: onTap,
        elevated: false,
        radius: DndRadius.md,
        accentColor: category.accent(p),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                DndIconBadge(
                  asset: category.iconAsset,
                  size: 28,
                  iconSize: 15,
                  color: category.accent(p),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.label(loc).toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              wikiEntryName(entry),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.25,
                color: p.textPrimary,
              ),
            ),
            if (wikiEntryMeta(entry) != null) ...[
              const SizedBox(height: 4),
              WikiSourceBadge(entry: entry, compact: true, singleLine: true),
            ],
            if (versionCount > 1) ...[
              const SizedBox(height: 4),
              WikiVersionBadge(count: versionCount),
            ],
          ],
        ),
      ),
    );
  }
}

class WikiBreadcrumbs extends StatelessWidget {
  final List<WikiBreadcrumbItem> items;

  const WikiBreadcrumbs({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: p.textMuted,
            ),
          ),
        );
      }
      final item = items[i];
      final isLast = i == items.length - 1;
      final text = Text(
        item.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          fontWeight: isLast ? FontWeight.w600 : FontWeight.w500,
          color: isLast ? p.textSecondary : p.gold,
        ),
      );
      children.add(
        item.onTap != null && !isLast
            ? InkWell(
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: text,
                ),
              )
            : text,
      );
    }
    return Row(children: children);
  }
}

class WikiBreadcrumbItem {
  final String label;
  final VoidCallback? onTap;

  const WikiBreadcrumbItem({required this.label, this.onTap});
}
