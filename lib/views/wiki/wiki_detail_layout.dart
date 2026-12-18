import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class WikiHeroBadge {
  final String label;
  final String? iconAsset;

  const WikiHeroBadge(this.label, {this.iconAsset});
}

class WikiFact {
  final String label;
  final String value;

  const WikiFact(this.label, this.value);
}

class WikiSectionData {
  final String id;
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;

  const WikiSectionData({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon = Icons.notes_rounded,
    required this.child,
  });
}

/// Shared, responsive shell for every wiki detail page.
///
/// Wide layouts keep the hero on top and pair a readable content column with
/// a sticky reference rail. Narrow layouts stack everything in one scroll and
/// expose key facts and section jumps directly beneath the hero.
class WikiDetailScaffold extends StatefulWidget {
  final PreferredSizeWidget appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final List<WikiSectionData> sections;
  final List<WikiFact> facts;
  final List<WikiHeroBadge> badges;
  final String? categoryLabel;
  final String? parentContext;
  final String? iconAsset;
  final bool showRelated;
  final bool stripTrailingSource;

  /// Optional entry/category used only when the page is mounted outside the
  /// normal wiki navigation host (for example direct widget tests).
  final dynamic entry;
  final WikiCategory? category;

  const WikiDetailScaffold({
    super.key,
    required this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    required this.sections,
    this.facts = const [],
    this.badges = const [],
    this.categoryLabel,
    this.parentContext,
    this.iconAsset,
    this.showRelated = true,
    this.stripTrailingSource = true,
    this.entry,
    this.category,
  });

  @override
  State<WikiDetailScaffold> createState() => _WikiDetailScaffoldState();
}

class _WikiDetailScaffoldState extends State<WikiDetailScaffold> {
  final Map<String, GlobalKey> _sectionKeys = {};

  GlobalKey _keyFor(String id) {
    return _sectionKeys.putIfAbsent(id, () => GlobalKey());
  }

  Future<void> _jumpTo(String id) async {
    final target = _sectionKeys[id]?.currentContext;
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: 0.03,
    );
  }

  Widget _buildSections(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final section in widget.sections)
          KeyedSubtree(
            key: _keyFor(section.id),
            child: _WikiSectionView(section: section),
          ),
        if (widget.showRelated) const WikiRelatedSection(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = WikiDetailScope.maybeOf(context);
    if (scope == null) {
      final entry = widget.entry;
      final category = widget.category ?? wikiCategoryOfEntry(entry);
      if (entry == null || category == null) {
        return Scaffold(
          appBar: widget.appBar,
          bottomNavigationBar: widget.bottomNavigationBar,
          body: const SizedBox.shrink(),
        );
      }
      return WikiDetailScope(
        category: category,
        entry: entry,
        catalog: null,
        userState: null,
        onOpenEntry: null,
        onSwitchEntry: null,
        child: Builder(builder: _buildWithScope),
      );
    }
    return _buildWithScope(context);
  }

  Widget _buildWithScope(BuildContext context) {
    final hero = WikiDetailHero(
      categoryLabel: widget.categoryLabel,
      parentContext: widget.parentContext,
      iconAsset: widget.iconAsset,
      badges: widget.badges,
    );

    return Scaffold(
      appBar: widget.appBar,
      bottomNavigationBar: widget.bottomNavigationBar,
      floatingActionButton: widget.floatingActionButton,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1040;
          if (wide) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      hero,
                      const SizedBox(height: 16),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(
                                  right: 4,
                                  bottom: 32,
                                ),
                                child: _buildSections(context),
                              ),
                            ),
                            const SizedBox(width: 24),
                            SizedBox(
                              width: 286,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(bottom: 32),
                                child: _WikiReferenceRail(
                                  facts: widget.facts,
                                  sections: widget.sections,
                                  onJump: _jumpTo,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final horizontal = constraints.maxWidth < 520 ? 12.0 : 20.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(horizontal, 12, horizontal, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                hero,
                if (widget.facts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _WikiFactsPanel(facts: widget.facts, compact: true),
                ],
                if (widget.sections.length >= 3) ...[
                  const SizedBox(height: 12),
                  _HorizontalContents(
                    sections: widget.sections,
                    onJump: _jumpTo,
                  ),
                ],
                const SizedBox(height: 18),
                _buildSections(context),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WikiStaticBadge extends StatelessWidget {
  final String label;
  final String? iconAsset;

  const _WikiStaticBadge(this.label, {this.iconAsset});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: p.isDark ? 0.72 : 0.9),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconAsset != null) ...[
            DndIcon(iconAsset!, size: 12, color: p.textSecondary),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              height: 1.2,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class WikiDetailHero extends StatefulWidget {
  final String? categoryLabel;
  final String? parentContext;
  final String? iconAsset;
  final List<WikiHeroBadge> badges;

  const WikiDetailHero({
    super.key,
    this.categoryLabel,
    this.parentContext,
    this.iconAsset,
    this.badges = const [],
  });

  @override
  State<WikiDetailHero> createState() => _WikiDetailHeroState();
}

class _WikiDetailHeroState extends State<WikiDetailHero> {
  WikiDetailScope? _scope;
  bool _loading = false;
  List<dynamic> _siblings = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = WikiDetailScope.maybeOf(context);
    if (!identical(scope, _scope)) {
      _scope = scope;
      _loadSiblings();
    }
  }

  Future<void> _loadSiblings() async {
    final scope = _scope;
    final catalog = scope?.catalog;
    if (scope == null || catalog == null || _loading) return;
    _loading = true;
    try {
      final allEntries = await catalog.entries(scope.category);
      var siblings = wikiVersionCandidates(
        category: scope.category,
        allEntries: allEntries,
        currentEntry: scope.entry,
      );
      final picker = scope.picker;
      if (picker != null) {
        siblings = siblings.where(picker.acceptsEntry).toList();
      }
      if (!mounted) return;
      setState(() => _siblings = siblings);
    } catch (_) {
      // History/version switching is optional; keep the entry usable.
    } finally {
      _loading = false;
    }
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

  String _versionSubtitle(dynamic entry, AppLocalizations loc) {
    final meta = wikiEntryMeta(entry);
    if (meta == null) return loc.wikiUnspecified;
    final parts = <String>[];
    if (meta.primary.source.trim().isNotEmpty) {
      parts.add(meta.primary.source.trim());
    }
    if (meta.page.trim().isNotEmpty) {
      parts.add('p. ${meta.page.trim()}');
    }
    final extra = meta.extraSources.length;
    if (extra > 0) parts.add('+$extra');
    return parts.isEmpty ? loc.wikiUnspecified : parts.join(' · ');
  }

  Future<void> _showVersionChooser(
    WikiDetailScope scope,
    List<dynamic> versions,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DndRadius.xl)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.68,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              loc.wikiVersionsTitle,
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .titleLarge,
                            ),
                            Text(
                              loc.wikiVersionsHint,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: loc.close,
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: Icon(Icons.close_rounded, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.divider),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 14),
                    itemCount: versions.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, indent: 14, color: p.divider),
                    itemBuilder: (context, index) {
                      final version = versions[index];
                      final selected = _isCurrentEntry(version, scope.entry);
                      return ListTile(
                        key: ValueKey(
                          'wiki-version-choice-${wikiEntryId(version) ?? _versionLabel(version, loc)}',
                        ),
                        selected: selected,
                        leading: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 20,
                          color: selected ? p.gold : p.textMuted,
                        ),
                        title: Text(
                          _versionLabel(version, loc),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: p.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          _versionSubtitle(version, loc),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                        trailing: selected
                            ? Text(
                                loc.wikiCurrentVersion,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: p.gold,
                                ),
                              )
                            : null,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          if (!selected) scope.onSwitchEntry?.call(version);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metaRow({
    required Key key,
    required String label,
    required Widget value,
  }) {
    final p = DndPalette.of(context);
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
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
          Expanded(child: value),
        ],
      ),
    );
  }

  Widget _metaText(String text, DndPalette p) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: p.textPrimary,
      ),
    );
  }

  Widget _provenance(BuildContext context, WikiDetailScope scope) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final entry = scope.entry;
    final meta = wikiEntryMeta(entry);
    final showUnspecifiedSource = meta == null || meta.allSources.isEmpty;
    final sourceText = showUnspecifiedSource
        ? (meta?.isUser == true ? loc.wikiCustomSource : loc.wikiUnspecified)
        : (meta.primaryLabel.trim().isEmpty
              ? loc.wikiUnspecified
              : meta.primaryLabel.trim());
    final page = meta?.page.trim() ?? '';
    final editionLabel = wikiEditionLabel(entry, loc);
    final extraSources = meta?.extraSources ?? const <WikiSourceRef>[];
    final orderedVersions = sortWikiVersionCandidates(
      _siblings,
      preference:
          scope.userState?.duplicateEditionPreference ??
          WikiDuplicateEditionPreference.off,
    );
    final otherVersions = orderedVersions
        .where((sibling) => !_isCurrentEntry(sibling, entry))
        .toList();
    final canSwitchVersions =
        orderedVersions.length > 1 && scope.onSwitchEntry != null;

    final sourceValue = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 2,
      children: [
        _metaText(sourceText, p),
        if (page.isNotEmpty)
          Text(
            '· p. $page',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: p.textSecondary,
            ),
          ),
        if (meta?.modified == true)
          Text(
            '· ${loc.wikiModified}',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: p.textSecondary,
            ),
          ),
      ],
    );
    final sourceField = canSwitchVersions
        ? Tooltip(
            key: const ValueKey('wiki-source-version-trigger'),
            message: loc.wikiSwitchVersionTooltip,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(DndRadius.pill),
                onTap: () => _showVersionChooser(scope, orderedVersions),
                child: Ink(
                  padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(DndRadius.pill),
                    border: Border.all(color: p.gold.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: sourceValue),
                      const SizedBox(width: 4),
                      Icon(Icons.expand_more_rounded, size: 16, color: p.gold),
                    ],
                  ),
                ),
              ),
            ),
          )
        : sourceValue;

    final rows = <Widget>[
      _metaRow(
        key: const ValueKey('wiki-meta-source'),
        label: loc.wikiSource,
        value: sourceField,
      ),
      _metaRow(
        key: const ValueKey('wiki-meta-edition'),
        label: loc.wikiEdition,
        value: _metaText(editionLabel, p),
      ),
      if (extraSources.isNotEmpty)
        _metaRow(
          key: const ValueKey('wiki-meta-additional-sources'),
          label: loc.wikiImportAdditionalSources,
          value: _metaText(
            extraSources
                .map((ref) => ref.displayLabel)
                .where((label) => label.trim().isNotEmpty)
                .join(', '),
            p,
          ),
        ),
    ];

    final versions = otherVersions.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [...rows, versions],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = _scope ?? WikiDetailScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final accent = scope.category.accent(p);
    final entry = scope.entry;
    final title = wikiEntryName(entry);
    final categoryLabel = widget.categoryLabel ?? scope.category.label(loc);
    final iconAsset =
        widget.iconAsset ??
        (entry is ItemData && isWikiWeaponItemEntry(entry)
            ? DndIcons.weaponIcon(entry.name)
            : scope.category.iconAsset);
    final badges = <Widget>[
      for (final badge in widget.badges)
        _WikiStaticBadge(badge.label, iconAsset: badge.iconAsset),
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: p.isDark ? 0.13 : 0.08),
              p.surfaceAlt,
            ),
            p.surfaceAlt,
          ],
        ),
        borderRadius: BorderRadius.circular(DndRadius.xl),
        border: Border.all(color: p.border.withValues(alpha: 0.9)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.parentContext != null &&
              widget.parentContext!.trim().isNotEmpty) ...[
            Text(
              widget.parentContext!.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.75,
                color: accent,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DndIconBadge(
                asset: iconAsset,
                size: 58,
                iconSize: 31,
                color: accent,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      categoryLabel.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.85,
                        color: p.gold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(fontSize: 28, height: 1.15),
                    ),
                    if (badges.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(spacing: 6, runSpacing: 6, children: badges),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: p.border.withValues(alpha: 0.75)),
          const SizedBox(height: 10),
          _provenance(context, scope),
        ],
      ),
    );
  }
}

bool isWikiWeaponItemEntry(ItemData item) {
  final type = item.type.trim().toUpperCase();
  return type == 'M' ||
      type == 'R' ||
      item.dmg1.trim().isNotEmpty ||
      item.dmg2.trim().isNotEmpty;
}

class _WikiSectionView extends StatelessWidget {
  final WikiSectionData section;

  const _WikiSectionView({required this.section});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 3,
                height: 19,
                decoration: BoxDecoration(
                  color: p.gold.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 9),
              Icon(section.icon, size: 17, color: p.gold),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  section.title,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 18.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (section.subtitle != null &&
              section.subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 19),
              child: Text(
                section.subtitle!,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.4,
                  color: p.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 11),
          section.child,
        ],
      ),
    );
  }
}

class _WikiReferenceRail extends StatelessWidget {
  final List<WikiFact> facts;
  final List<WikiSectionData> sections;
  final Future<void> Function(String id) onJump;

  const _WikiReferenceRail({
    required this.facts,
    required this.sections,
    required this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final showContents = sections.length > 1;
    if (facts.isEmpty && !showContents) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          p.surfaceAlt.withValues(alpha: p.isDark ? 0.88 : 0.96),
          p.surface,
        ),
        borderRadius: BorderRadius.circular(DndRadius.lg),
        border: Border.all(color: p.border.withValues(alpha: 0.8)),
      ),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (facts.isNotEmpty) ...[
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 14, color: p.gold),
                const SizedBox(width: 6),
                Text(
                  loc.wikiAtAGlance.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: p.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _FactsList(facts: facts),
          ],
          if (facts.isNotEmpty && showContents) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: p.divider),
            const SizedBox(height: 12),
          ],
          if (showContents) ...[
            Text(
              loc.wikiContents.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 5),
            for (final section in sections)
              InkWell(
                key: ValueKey('wiki-content-${section.id}'),
                borderRadius: BorderRadius.circular(7),
                onTap: () => onJump(section.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: p.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          section.title,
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
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FactsList extends StatelessWidget {
  final List<WikiFact> facts;

  const _FactsList({required this.facts});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final fact in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fact.label.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.45,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fact.value,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WikiFactsPanel extends StatelessWidget {
  final List<WikiFact> facts;
  final bool compact;

  const _WikiFactsPanel({required this.facts, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(DndRadius.lg),
        border: Border.all(color: p.border.withValues(alpha: 0.8)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 14, color: p.gold),
              const SizedBox(width: 6),
              Text(
                loc.wikiAtAGlance.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: p.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              if (!compact && constraints.maxWidth >= 720) {
                final half = (constraints.maxWidth - 18) / 2;
                return Wrap(
                  spacing: 18,
                  runSpacing: 10,
                  children: [
                    for (final fact in facts)
                      SizedBox(
                        width: half,
                        child: _FactTile(fact: fact),
                      ),
                  ],
                );
              }
              return _FactsGrid(facts: facts);
            },
          ),
        ],
      ),
    );
  }
}

class _FactsGrid extends StatelessWidget {
  final List<WikiFact> facts;

  const _FactsGrid({required this.facts});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 520;
        final width = twoColumns
            ? (constraints.maxWidth - 16) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 16,
          runSpacing: 10,
          children: [
            for (final fact in facts)
              SizedBox(
                width: width,
                child: _FactTile(fact: fact),
              ),
          ],
        );
      },
    );
  }
}

class _FactTile extends StatelessWidget {
  final WikiFact fact;

  const _FactTile({required this.fact});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          fact.label.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.45,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          fact.value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            height: 1.35,
            color: p.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _HorizontalContents extends StatelessWidget {
  final List<WikiSectionData> sections;
  final Future<void> Function(String id) onJump;

  const _HorizontalContents({required this.sections, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final section in sections)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                key: ValueKey('wiki-content-${section.id}'),
                avatar: Icon(section.icon, size: 15, color: p.gold),
                label: Text(section.title),
                onPressed: () => onJump(section.id),
                backgroundColor: p.surfaceAlt,
                side: BorderSide(color: p.border),
                labelStyle: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: p.textPrimary,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

/// Subtle inset surface for structured facts/stat blocks (not a section card).
class WikiInfoPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const WikiInfoPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border.withValues(alpha: 0.8)),
      ),
      padding: padding,
      child: child,
    );
  }
}

/// Two-column friendly fact grid used inside structured sections.
class WikiFactGrid extends StatelessWidget {
  final List<WikiFact> facts;
  final int minItemWidth;

  const WikiFactGrid({super.key, required this.facts, this.minItemWidth = 180});

  @override
  Widget build(BuildContext context) {
    if (facts.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= minItemWidth * 3 + 32
            ? 3
            : (width >= minItemWidth * 2 + 16 ? 2 : 1);
        final tileWidth = (width - (columns - 1) * 16) / columns;
        return Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            for (final fact in facts)
              SizedBox(
                width: tileWidth,
                child: _FactTile(fact: fact),
              ),
          ],
        );
      },
    );
  }
}

/// Grouped list panel with subtle dividers and tappable rows.
class WikiListPanel extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  const WikiListPanel({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.symmetric(vertical: 3),
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final visible = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        visible.add(Divider(height: 1, color: p.divider, indent: 14));
      }
      visible.add(children[i]);
    }
    return WikiInfoPanel(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: visible,
      ),
    );
  }
}

class WikiListRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  const WikiListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                    color: p.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.35,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ] else if (onTap != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 19, color: p.textMuted),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: content,
    );
  }
}

class _WikiRelatedLink {
  final WikiCategory category;
  final dynamic entry;
  final String label;

  const _WikiRelatedLink(this.category, this.entry, this.label);
}

class WikiRelatedSection extends StatefulWidget {
  const WikiRelatedSection({super.key});

  @override
  State<WikiRelatedSection> createState() => _WikiRelatedSectionState();
}

class _WikiRelatedSectionState extends State<WikiRelatedSection> {
  WikiDetailScope? _scope;
  bool _loading = false;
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
      final entry = scope.entry;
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
        _related = related;
        _classSpells = classSpells;
        _classSpellName = classSpellName;
      });
    } catch (_) {
      // Related links are auxiliary; keep the page usable if lookup fails.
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

  @override
  Widget build(BuildContext context) {
    final scope = _scope ?? WikiDetailScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    if (_related.isEmpty && _classSpells.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_related.isNotEmpty)
          _WikiSectionView(
            section: WikiSectionData(
              id: 'related',
              title: loc.wikiRelated,
              icon: Icons.link_rounded,
              child: Wrap(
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
            ),
          ),
        if (_classSpells.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 4),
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
          ),
      ],
    );
  }
}

class _VersionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _VersionChip({super.key, required this.label, required this.onTap});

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final labelWidget = Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 14, color: p.gold),
                    const SizedBox(width: 6),
                    if (constraints.hasBoundedWidth)
                      Flexible(child: labelWidget)
                    else
                      labelWidget,
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: p.textMuted,
                    ),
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
