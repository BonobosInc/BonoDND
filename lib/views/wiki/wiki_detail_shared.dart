import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_links.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Context shared by every category detail page.
class WikiDetailScope extends InheritedWidget {
  final WikiCategory category;
  final dynamic entry;
  final WikiCatalog? catalog;
  final WikiUserState? userState;
  final WikiPickerSession? picker;
  final void Function(WikiCategory category, dynamic entry)? onOpenEntry;
  final void Function(dynamic entry)? onSwitchEntry;

  const WikiDetailScope({
    super.key,
    required this.category,
    required this.entry,
    required this.catalog,
    required this.userState,
    this.picker,
    required this.onOpenEntry,
    required this.onSwitchEntry,
    required super.child,
  });

  static WikiDetailScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WikiDetailScope>();
  }

  static WikiDetailScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'WikiDetailScope missing');
    return scope!;
  }

  @override
  bool updateShouldNotify(WikiDetailScope oldWidget) {
    return oldWidget.entry != entry ||
        oldWidget.category != category ||
        oldWidget.catalog != catalog ||
        oldWidget.userState != userState ||
        oldWidget.picker != picker;
  }
}

/// Bottom action bar for picker detail pages. Returns null outside pickers or
/// when the entry is not eligible for the active picker (for example a linked
/// non-weapon item opened from a weapon detail page).
Widget? buildWikiPickerBottomBar(BuildContext context) {
  final scope = WikiDetailScope.maybeOf(context);
  final session = scope?.picker;
  if (scope == null || session == null || !session.acceptsEntry(scope.entry)) {
    return null;
  }
  return _WikiPickerDetailBar(scope: scope, session: session);
}

class _WikiPickerDetailBar extends StatelessWidget {
  final WikiDetailScope scope;
  final WikiPickerSession session;

  const _WikiPickerDetailBar({required this.scope, required this.session});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final entry = scope.entry;
    final selected =
        session.mode == WikiPickerMode.multi && session.isSelected(entry);
    final buttonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(46)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    final Widget action;
    if (session.mode == WikiPickerMode.single) {
      action = FilledButton.icon(
        key: const ValueKey('wiki-picker-detail-action'),
        style: buttonStyle,
        onPressed: () => Navigator.of(context).pop(entry),
        icon: const Icon(Icons.check_rounded, size: 19),
        label: Text(loc.wikiSelect),
      );
    } else if (selected) {
      action = OutlinedButton.icon(
        key: const ValueKey('wiki-picker-detail-action'),
        style: buttonStyle,
        onPressed: () {
          session.setSelected(entry, false);
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.check_circle_rounded, size: 19),
        label: Text(loc.wikiSelected),
      );
    } else {
      action = FilledButton.icon(
        key: const ValueKey('wiki-picker-detail-action'),
        style: buttonStyle,
        onPressed: () {
          session.setSelected(entry, true);
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.add_rounded, size: 19),
        label: Text(loc.wikiSelect),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: SizedBox(width: double.infinity, child: action),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps a secondary route (e.g. trait/feature detail) in the surrounding
/// detail scope so inline links still resolve when navigated from a wiki entry.
Widget wrapWithWikiDetailScope(BuildContext context, Widget child) {
  final scope = WikiDetailScope.maybeOf(context);
  if (scope == null) return child;
  return WikiDetailScope(
    category: scope.category,
    entry: scope.entry,
    catalog: scope.catalog,
    userState: scope.userState,
    picker: scope.picker,
    onOpenEntry: scope.onOpenEntry,
    onSwitchEntry: scope.onSwitchEntry,
    child: child,
  );
}

class _WikiRelatedLink {
  final WikiCategory category;
  final dynamic entry;
  final String label;

  const _WikiRelatedLink(this.category, this.entry, this.label);
}

class WikiDetailHeader extends StatefulWidget {
  const WikiDetailHeader({super.key});

  @override
  State<WikiDetailHeader> createState() => _WikiDetailHeaderState();
}

class _WikiDetailHeaderState extends State<WikiDetailHeader> {
  WikiDetailScope? _scope;
  bool _loading = false;
  List<dynamic> _siblings = const [];
  List<_WikiRelatedLink> _related = const [];
  List<_WikiRelatedLink> _classSpells = const [];
  String? _classSpellName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = WikiDetailScope.maybeOf(context);
    if (!identical(scope, _scope)) {
      _scope = scope;
      _load();
    }
  }

  Future<void> _load() async {
    final scope = _scope;
    final catalog = scope?.catalog;
    if (scope == null || catalog == null || _loading) return;
    _loading = true;
    try {
      final category = scope.category;
      final entry = scope.entry;
      final entryName = normalizeWikiName(wikiEntryName(entry));
      final siblings = (await catalog.entries(category))
          .where((item) => normalizeWikiName(wikiEntryName(item)) == entryName)
          .toList();
      final related = <_WikiRelatedLink>[];
      var classSpells = <_WikiRelatedLink>[];
      String? classSpellName;
      if (entry is SpellData) {
        final classEntries = await catalog.entries(WikiCategory.classes);
        final seen = <String>{};
        for (final rawClassName in entry.classes) {
          final className = rawClassName
              .replaceAll(RegExp(r'\s*\([^)]*\)\s*$'), '')
              .trim();
          if (className.isEmpty) continue;
          final normalized = normalizeWikiName(className);
          if (!seen.add(normalized)) continue;
          final candidates = classEntries
              .where(
                (item) => normalizeWikiName(wikiEntryName(item)) == normalized,
              )
              .toList();
          final match = _pickSameSource(candidates, entry);
          if (match != null) {
            related.add(
              _WikiRelatedLink(
                WikiCategory.classes,
                match,
                wikiEntryName(match),
              ),
            );
          }
        }
      } else if (entry is ClassData) {
        final className = normalizeWikiName(entry.name);
        final spells = await catalog.entries(WikiCategory.spells);
        final matches = <_WikiRelatedLink>[];
        for (final spell in spells) {
          if (spell is! SpellData) continue;
          final hasClass = spell.classes.any((raw) {
            final base = raw.replaceAll(RegExp(r'\s*\([^)]*\)\s*$'), '').trim();
            return normalizeWikiName(base) == className;
          });
          if (hasClass) {
            matches.add(
              _WikiRelatedLink(WikiCategory.spells, spell, spell.name),
            );
          }
        }
        matches.sort(
          (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
        );
        classSpells = matches;
        classSpellName = entry.name;
      }
      if (!mounted) return;
      setState(() {
        _siblings = siblings;
        _related = related;
        _classSpells = classSpells;
        _classSpellName = classSpellName;
      });
    } catch (_) {
      // Keep the header usable even if auxiliary lookups fail.
    } finally {
      _loading = false;
    }
  }

  dynamic _pickSameSource(List<dynamic> candidates, dynamic current) {
    if (candidates.isEmpty) return null;
    if (candidates.length == 1) return candidates.first;
    final source = wikiEntryMetaOrDefault(current).sourceKey;
    if (source.isNotEmpty) {
      final same = candidates
          .where(
            (candidate) =>
                wikiEntryMetaOrDefault(candidate).hasSourceKey(source),
          )
          .toList();
      if (same.length == 1) return same.first;
    }
    return null;
  }

  Widget _metaRow(Key key, String label, String value) {
    final p = DndPalette.of(context);
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                height: 1.3,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _versionLabel(dynamic entry, AppLocalizations loc) {
    final meta = wikiEntryMeta(entry);
    if (meta == null) return wikiSourceBadgeLabel(entry, loc);
    final base = meta.primaryLabel.trim();
    var label = base.isEmpty
        ? (meta.isUser ? loc.wikiCustomSource : loc.wikiUnspecified)
        : base;
    final edition = meta.edition.trim();
    if (edition.isNotEmpty && !label.contains(edition)) {
      label = '$label ($edition)';
    }
    if (meta.modified) label = '$label — ${loc.wikiModified}';
    return label;
  }

  bool _isCurrentEntry(dynamic sibling, dynamic entry) {
    if (identical(sibling, entry)) return true;
    final siblingId = wikiEntryId(sibling);
    return siblingId != null && siblingId == wikiEntryId(entry);
  }

  @override
  Widget build(BuildContext context) {
    final scope = _scope ?? WikiDetailScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final entry = scope.entry;
    final meta = wikiEntryMeta(entry);
    final showUnspecifiedSource = meta == null || meta.allSources.isEmpty;
    var sourceLabel = showUnspecifiedSource
        ? (meta?.isUser == true ? loc.wikiCustomSource : loc.wikiUnspecified)
        : meta.primaryLabel.trim();
    if (sourceLabel.isEmpty) sourceLabel = loc.wikiUnspecified;
    if (meta?.modified == true) {
      sourceLabel = '$sourceLabel — ${loc.wikiModified}';
    }
    final editionLabel = wikiEditionLabel(entry, loc);
    final extraSources = meta?.extraSources ?? const <WikiSourceRef>[];
    final otherVersions = _siblings
        .where((sibling) => !_isCurrentEntry(sibling, entry))
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: DndCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _metaRow(
              const ValueKey('wiki-meta-source'),
              loc.wikiSource,
              sourceLabel,
            ),
            _metaRow(
              const ValueKey('wiki-meta-edition'),
              loc.wikiEdition,
              editionLabel,
            ),
            if (extraSources.isNotEmpty)
              _metaRow(
                const ValueKey('wiki-meta-additional-sources'),
                loc.wikiImportAdditionalSources,
                extraSources
                    .map((ref) => ref.displayLabel)
                    .where((label) => label.trim().isNotEmpty)
                    .join(', '),
              ),
            if (otherVersions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                loc.wikiOtherVersions,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final sibling in otherVersions)
                    _VersionChip(
                      key: ValueKey(
                        'wiki-version-${wikiEntryId(sibling) ?? _versionLabel(sibling, loc)}',
                      ),
                      label: _versionLabel(sibling, loc),
                      onTap: () => scope.onSwitchEntry?.call(sibling),
                    ),
                ],
              ),
            ],
            if (_related.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.link_rounded, size: 16, color: p.gold),
                  const SizedBox(width: 6),
                  Text(
                    loc.wikiRelated,
                    style: TextStyle(
                      fontFamily: 'Cinzel',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final link in _related)
                    ActionChip(
                      label: Text(link.label),
                      avatar: Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: p.gold,
                      ),
                      onPressed: () =>
                          scope.onOpenEntry?.call(link.category, link.entry),
                      backgroundColor: p.surfaceAlt,
                      side: BorderSide(color: p.border),
                      labelStyle: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: p.textPrimary,
                      ),
                    ),
                ],
              ),
            ],
            if (_classSpells.isNotEmpty) ...[
              const SizedBox(height: 8),
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 6),
                  leading: Icon(
                    Icons.auto_fix_high_rounded,
                    size: 18,
                    color: p.gold,
                  ),
                  title: Text(
                    '${loc.wikiSpellsForClass} · $_classSpellName (${_classSpells.length})',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final link in _classSpells)
                            ActionChip(
                              label: Text(link.label),
                              onPressed: () => scope.onOpenEntry?.call(
                                link.category,
                                link.entry,
                              ),
                              backgroundColor: p.surfaceAlt,
                              side: BorderSide(color: p.border),
                              labelStyle: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VersionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _VersionChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Semantics(
      button: true,
      child: Material(
        color: p.surfaceAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.pill),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.swap_horiz_rounded, size: 14, color: p.gold),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded, size: 16, color: p.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders description text with conservative inline auto-links to unique
/// entries. Links prefer the same source as the current entry.
class WikiLinkedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  const WikiLinkedText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });

  @override
  State<WikiLinkedText> createState() => _WikiLinkedTextState();
}

class _WikiLinkedTextState extends State<WikiLinkedText> {
  final List<TapGestureRecognizer> _recognizers = [];
  WikiLinkIndex? _index;
  WikiCatalog? _loadingCatalog;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catalog = WikiDetailScope.maybeOf(context)?.catalog;
    if (catalog == null ||
        identical(catalog, _loadingCatalog) ||
        _index != null) {
      return;
    }
    _loadingCatalog = catalog;
    catalog
        .allEntries()
        .then((entries) {
          if (!mounted) return;
          setState(() {
            _index = WikiLinkIndex.fromEntries(entries);
          });
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final scope = WikiDetailScope.maybeOf(context);
    final baseStyle =
        widget.style ??
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          height: 1.45,
          color: p.textPrimary,
        );
    final index = _index;
    if (index == null || scope == null || widget.text.isEmpty) {
      return Text(
        widget.text,
        style: baseStyle,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
      );
    }
    final parts = index.tokenize(widget.text, currentEntry: scope.entry);
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    final spans = <InlineSpan>[];
    for (final part in parts) {
      if (!part.isLink) {
        spans.add(TextSpan(text: part.text));
        continue;
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          if (!mounted) return;
          scope.onOpenEntry?.call(part.category!, part.entry);
        };
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(
          text: part.text,
          recognizer: recognizer,
          style: TextStyle(
            color: p.gold,
            decoration: TextDecoration.underline,
            decorationColor: p.gold.withValues(alpha: 0.6),
          ),
        ),
      );
    }
    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}
