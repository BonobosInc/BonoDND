import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_navigation.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

enum _SearchItemKind { header, hit }

class _SearchListItem {
  final _SearchItemKind kind;
  final String? title;
  final int? count;
  final WikiSearchHit? hit;
  final List<dynamic> groupEntries;

  const _SearchListItem.header(this.title, this.count)
    : kind = _SearchItemKind.header,
      hit = null,
      groupEntries = const [];

  const _SearchListItem.hit(this.hit, {this.groupEntries = const []})
    : kind = _SearchItemKind.hit,
      title = null,
      count = null;
}

class WikiSearchPage extends StatefulWidget {
  final WikiCatalog catalog;
  final WikiUserState userState;
  final WikiEntryCallbacks callbacks;

  const WikiSearchPage({
    super.key,
    required this.catalog,
    required this.userState,
    required this.callbacks,
  });

  @override
  State<WikiSearchPage> createState() => _WikiSearchPageState();
}

class _WikiSearchPageState extends State<WikiSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  Timer? _debounce;
  int _searchGeneration = 0;
  String _query = '';
  WikiCategory? _categoryFilter;
  String? _editionFilter;
  String? _sourceFilter;
  String? _sourceFilterLabel;
  List<WikiSearchHit> _hits = [];
  bool _loading = false;
  bool _pendingSearch = false;
  bool _error = false;

  bool get _importMode => widget.callbacks.importFeat;

  List<WikiCategory> get _availableCategories {
    if (_importMode) {
      return const [
        WikiCategory.classes,
        WikiCategory.races,
        WikiCategory.backgrounds,
        WikiCategory.feats,
        WikiCategory.creatures,
      ];
    }
    return WikiCategory.values;
  }

  @override
  void initState() {
    super.initState();
    widget.catalog.addListener(_onCatalogChanged);
    widget.userState.addListener(_onUserChanged);
    _searchController.addListener(() {
      if (_searchController.text == _query) return;
      _onQueryChanged(_searchController.text);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.catalog.removeListener(_onCatalogChanged);
    widget.userState.removeListener(_onUserChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onCatalogChanged() {
    if (_query.trim().isNotEmpty) _runSearch();
  }

  void _onUserChanged() {
    if (mounted) setState(() {});
  }

  void _onQueryChanged(String value) {
    final trimmed = value.trim();
    setState(() {
      _query = value;
      if (trimmed.isEmpty) {
        _searchGeneration++;
        _hits = [];
        _loading = false;
        _pendingSearch = false;
        _error = false;
      } else {
        _pendingSearch = true;
        _error = false;
      }
    });
    _debounce?.cancel();
    if (trimmed.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 180), _runSearch);
  }

  Future<void> _runSearch() async {
    final query = _query.trim();
    if (query.isEmpty) return;
    final generation = ++_searchGeneration;
    setState(() {
      _pendingSearch = false;
      _loading = _hits.isEmpty;
      _error = false;
    });
    try {
      final categories = _categoryFilter == null
          ? _availableCategories.toSet()
          : {_categoryFilter!};
      final hits = await widget.catalog.search(
        query,
        categories: categories,
        editions: _editionFilter == null ? null : {_editionFilter!},
        sourceKey: _sourceFilter,
      );
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _hits = hits;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  Future<void> _openProvenanceFilters() async {
    try {
      final entries = await widget.catalog.allEntries();
      if (!mounted) return;
      await _showProvenanceFilters(entries);
    } catch (_) {}
  }

  Future<void> _showProvenanceFilters(List<dynamic> sampleEntries) async {
    final loc = AppLocalizations.of(context)!;
    final editions = wikiEditionFilterOptions(sampleEntries, loc);
    final sources = wikiSourceFilterOptions(sampleEntries, loc);
    final showPreference = widget.callbacks.picker == null;
    if (!showPreference && editions.isEmpty && sources.isEmpty) return;
    final p = DndPalette.of(context);
    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
      backgroundColor: p.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DndRadius.xl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            loc.wikiSource,
                            style: TextStyle(
                              fontFamily: 'Cinzel',
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: p.textSecondary,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (showPreference) ...[
                      Text(
                        loc.wikiVersionPreference,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final option
                              in WikiDuplicateEditionPreference.values)
                            WikiFilterChip(
                              label: wikiVersionPreferenceLabel(option, loc),
                              selected:
                                  widget.userState.duplicateEditionPreference ==
                                  option,
                              showChevron: false,
                              onTap: () async {
                                await widget.userState
                                    .setDuplicateEditionPreference(option);
                                if (sheetContext.mounted) {
                                  setSheetState(() {});
                                }
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (editions.isNotEmpty) ...[
                      Text(
                        loc.wikiEdition,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final option in editions)
                            WikiFilterChip(
                              label: option.label,
                              selected: _editionFilter == option.key,
                              showChevron: false,
                              onTap: () {
                                setState(() {
                                  _editionFilter = _editionFilter == option.key
                                      ? null
                                      : option.key;
                                });
                                Navigator.of(context).pop();
                                _runSearch();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (sources.isNotEmpty) ...[
                      Text(
                        loc.wikiSource,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.35,
                        ),
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              for (final option in sources)
                                WikiFilterChip(
                                  label: option.label,
                                  selected: _sourceFilter == option.key,
                                  showChevron: false,
                                  onTap: () {
                                    setState(() {
                                      if (_sourceFilter == option.key) {
                                        _sourceFilter = null;
                                        _sourceFilterLabel = null;
                                      } else {
                                        _sourceFilter = option.key;
                                        _sourceFilterLabel = option.label;
                                      }
                                    });
                                    Navigator.of(context).pop();
                                    _runSearch();
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _descriptionMatchTerm(WikiSearchHit hit, String query) {
    final raw = hit.snippet.toLowerCase();
    final trimmed = query.trim();
    if (trimmed.isEmpty) return trimmed;
    if (raw.contains(trimmed.toLowerCase())) return trimmed;
    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
    for (final token in tokens) {
      if (raw.contains(token.toLowerCase())) return token;
    }
    return tokens.isEmpty ? trimmed : tokens.first;
  }

  String _descriptionSnippet(WikiSearchHit hit, String query) {
    final normalized = query.trim().toLowerCase();
    final raw = hit.snippet.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (raw.isEmpty) return '';
    final idx = raw.toLowerCase().indexOf(normalized);
    if (idx < 0) {
      return raw.length > 140 ? '${raw.substring(0, 140)}…' : raw;
    }
    var start = (idx - 45).clamp(0, raw.length);
    var end = (idx + normalized.length + 85).clamp(0, raw.length);
    if (start > 0) {
      final space = raw.lastIndexOf(' ', start);
      if (space >= 0) start = space + 1;
    }
    if (end < raw.length) {
      final space = raw.indexOf(' ', end);
      if (space >= 0) end = space;
    }
    final excerpt = raw.substring(start, end).trim();
    return '${start > 0 ? '…' : ''}$excerpt${end < raw.length ? '…' : ''}';
  }

  List<_SearchListItem> _buildSearchItems(AppLocalizations loc) {
    final items = <_SearchListItem>[];
    final useGrouping = widget.callbacks.picker == null;
    final hits = useGrouping
        ? groupWikiSearchHits(
            _hits,
            preference: widget.userState.duplicateEditionPreference,
          )
        : _hits;
    final titleHits = hits.where((hit) => hit.titleMatch).toList();
    final descriptionHits = hits.where((hit) => !hit.titleMatch).toList();

    _SearchListItem hitItem(WikiSearchHit hit) => _SearchListItem.hit(
      hit,
      groupEntries: useGrouping
          ? wikiSearchGroupEntries(_hits, hit)
          : [hit.entry],
    );

    if (titleHits.isNotEmpty) {
      items.add(_SearchListItem.header(loc.titleMatches, titleHits.length));
      for (final hit in titleHits) {
        items.add(hitItem(hit));
      }
    }

    if (descriptionHits.isNotEmpty) {
      for (final category in _availableCategories) {
        final group = descriptionHits
            .where((hit) => hit.category == category)
            .toList();
        if (group.isEmpty) continue;
        items.add(_SearchListItem.header(category.label(loc), group.length));
        for (final hit in group) {
          items.add(hitItem(hit));
        }
      }
    }

    return items;
  }

  Future<bool> _prepareHit(WikiSearchHit hit) async {
    await widget.userState.recordRecent(hit.category, hit.entry);
    return mounted;
  }

  Widget _buildHitPage(WikiSearchHit hit) {
    return buildWikiDetailPage(
      hit.entry,
      category: hit.category,
      callbacks: widget.callbacks,
      userState: widget.userState,
    );
  }

  void _handleHitClosed(dynamic result) {
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final items = _buildSearchItems(loc);
    final trimmedQuery = _query.trim();
    final preference = widget.userState.duplicateEditionPreference;
    final preferenceApplies =
        widget.callbacks.picker == null &&
        preference != WikiDuplicateEditionPreference.off;
    final filterLabels = <String>[
      if (_editionFilter != null)
        _editionFilter!.isEmpty ? loc.wikiUnspecified : _editionFilter!,
      if (_sourceFilter != null)
        _sourceFilter!.isEmpty
            ? loc.wikiUnspecified
            : (_sourceFilterLabel ?? _sourceFilter!),
      if (preferenceApplies) wikiVersionPreferenceLabel(preference, loc),
    ];

    return Scaffold(
      appBar: DndAppBar(title: loc.search, iconAsset: DndIcons.search),
      body: DndBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: WikiSearchField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    hint: loc.searchCompendium,
                    autofocus: true,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      WikiFilterChip(
                        label: loc.allCategories,
                        selected: _categoryFilter == null,
                        showChevron: false,
                        onTap: () {
                          setState(() {
                            _categoryFilter = null;
                          });
                          _runSearch();
                        },
                      ),
                      for (final category in _availableCategories)
                        WikiFilterChip(
                          label: category.label(loc),
                          selected: _categoryFilter == category,
                          showChevron: false,
                          onTap: () {
                            setState(() {
                              _categoryFilter = category;
                            });
                            _runSearch();
                          },
                        ),
                      WikiFilterChip(
                        label: filterLabels.isEmpty
                            ? loc.wikiSource
                            : filterLabels.join(' ? '),
                        selected: filterLabels.isNotEmpty,
                        icon: Icons.tune_rounded,
                        onTap: _openProvenanceFilters,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: DndStateSwitcher(
                    child: trimmedQuery.isEmpty
                        ? SingleChildScrollView(
                            key: const ValueKey('wiki-search-start'),
                            padding: DndInsets.resolve(
                              context,
                              EdgeInsets.zero,
                            ),
                            child: DndEmptyState(
                              iconAsset: DndIcons.search,
                              title: loc.searchCompendium,
                              message: loc.startTypingSearch,
                            ),
                          )
                        : _error
                        ? DndErrorState(
                            key: const ValueKey('wiki-search-error'),
                            message: loc.operationFailed,
                            onRetry: _runSearch,
                          )
                        : (_pendingSearch || _loading) && items.isEmpty
                        ? const DndLoadingState(
                            key: ValueKey('wiki-search-loading'),
                          )
                        : items.isEmpty
                        ? SingleChildScrollView(
                            key: const ValueKey('wiki-search-empty'),
                            padding: DndInsets.resolve(
                              context,
                              EdgeInsets.zero,
                            ),
                            child: DndEmptyState(
                              iconAsset: DndIcons.search,
                              title: loc.noresultfound,
                              message: loc.noSearchResultsHint,
                              actionLabel: loc.clearSearch,
                              onAction: () {
                                _searchController.clear();
                              },
                            ),
                          )
                        : ListView.builder(
                            key: const ValueKey('wiki-search-list'),
                            padding: DndInsets.scrollPadding(
                              context,
                              const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            ),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final item = items[index];
                              if (item.kind == _SearchItemKind.header) {
                                return Padding(
                                  padding: EdgeInsets.only(
                                    top: index == 0 ? 6 : 16,
                                    bottom: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title ?? '',
                                          style: TextStyle(
                                            fontFamily: 'Cinzel',
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${item.count ?? 0}',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              final hit = item.hit!;
                              final groupEntries = item.groupEntries.isEmpty
                                  ? [hit.entry]
                                  : item.groupEntries;
                              final useGrouping =
                                  widget.callbacks.picker == null;
                              final hitKey =
                                  '${hit.category.name}-${wikiEntryName(hit.entry)}';
                              return DndEntrance(
                                key: ValueKey('wiki-search-row-$hitKey'),
                                travel: 6,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: WikiEntryRow(
                                    key: ValueKey('wiki-search-entry-$hitKey'),
                                    category: hit.category,
                                    entry: hit.entry,
                                    subtitle: hit.titleMatch
                                        ? wikiEntrySubtitle(hit.entry, loc)
                                        : _descriptionSnippet(
                                            hit,
                                            _descriptionMatchTerm(
                                              hit,
                                              trimmedQuery,
                                            ),
                                          ),
                                    highlight: hit.titleMatch
                                        ? null
                                        : _descriptionMatchTerm(
                                            hit,
                                            trimmedQuery,
                                          ),
                                    versionCount: groupEntries.length,
                                    isFavorite: useGrouping
                                        ? widget.userState.isFavoriteGroup(
                                            hit.category,
                                            groupEntries,
                                          )
                                        : widget.userState.isFavorite(
                                            hit.category,
                                            hit.entry,
                                          ),
                                    onToggleFavorite: useGrouping
                                        ? () => widget.userState
                                              .toggleFavoriteGroup(
                                                hit.category,
                                                groupEntries,
                                                representative: hit.entry,
                                              )
                                        : () => widget.userState.toggleFavorite(
                                            hit.category,
                                            hit.entry,
                                          ),
                                    onTap: () {},
                                    openBuilder: (_) => _buildHitPage(hit),
                                    onBeforeOpen: () => _prepareHit(hit),
                                    onClosed: _handleHitClosed,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
