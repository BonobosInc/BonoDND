import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_navigation.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class WikiCategoryPage extends StatefulWidget {
  final WikiCategory category;
  final WikiCatalog catalog;
  final WikiUserState userState;
  final WikiEntryCallbacks callbacks;

  const WikiCategoryPage({
    super.key,
    required this.category,
    required this.catalog,
    required this.userState,
    required this.callbacks,
  });

  @override
  State<WikiCategoryPage> createState() => _WikiCategoryPageState();
}

class _WikiCategoryPageState extends State<WikiCategoryPage> {
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _entries = [];
  bool _loading = true;
  bool _error = false;
  String _query = '';
  int _loadGeneration = 0;

  String? _levelFilter;
  String? _schoolFilter;
  String? _classFilter;
  bool _ritualOnly = false;
  String? _crFilter;
  String? _monsterTypeFilter;
  String? _sizeFilter;
  String? _itemTypeFilter;
  String? _editionFilter;
  String? _sourceFilter;

  @override
  void initState() {
    super.initState();
    widget.catalog.addListener(_onCatalogChanged);
    widget.userState.addListener(_onUserChanged);
    _loadEntries();
    _searchController.addListener(() {
      if (_searchController.text == _query) return;
      setState(() => _query = _searchController.text);
    });
  }

  @override
  void dispose() {
    widget.catalog.removeListener(_onCatalogChanged);
    widget.userState.removeListener(_onUserChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onCatalogChanged() {
    _loadEntries();
  }

  void _onUserChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadEntries() async {
    final generation = ++_loadGeneration;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }
    try {
      final entries = await widget.catalog.entries(widget.category);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _entries = List<dynamic>.of(entries);
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  bool _isRitual(SpellData spell) {
    final value = spell.ritual.trim().toUpperCase();
    return value == 'YES' || value == 'TRUE' || value == '1';
  }

  bool get _hasActiveFilters {
    if (_editionFilter != null || _sourceFilter != null) return true;
    switch (widget.category) {
      case WikiCategory.spells:
        return _levelFilter != null ||
            _schoolFilter != null ||
            _classFilter != null ||
            _ritualOnly;
      case WikiCategory.creatures:
        return _crFilter != null ||
            _monsterTypeFilter != null ||
            _sizeFilter != null;
      case WikiCategory.items:
        return _itemTypeFilter != null;
      default:
        return false;
    }
  }

  void _clearFilters() {
    setState(() {
      _levelFilter = null;
      _schoolFilter = null;
      _classFilter = null;
      _ritualOnly = false;
      _crFilter = null;
      _monsterTypeFilter = null;
      _sizeFilter = null;
      _itemTypeFilter = null;
      _editionFilter = null;
      _sourceFilter = null;
    });
  }

  double _crValue(String cr) {
    final normalized = cr.trim();
    if (normalized.contains('/')) {
      final parts = normalized.split('/');
      if (parts.length == 2) {
        final numerator = double.tryParse(parts[0]);
        final denominator = double.tryParse(parts[1]);
        if (numerator != null && denominator != null && denominator != 0) {
          return numerator / denominator;
        }
      }
    }
    return double.tryParse(normalized) ?? 0;
  }

  List<dynamic> _applyFilters(List<dynamic> entries) {
    final query = _query.trim().toLowerCase();
    final filtered = entries.where((entry) {
      if (!wikiEntryMatchesProvenance(
        entry,
        editions: _editionFilter == null ? null : {_editionFilter!},
        sourceKey: _sourceFilter,
      )) {
        return false;
      }
      if (query.isNotEmpty) {
        final name = wikiEntryName(entry).toLowerCase();
        final text = wikiEntryText(entry).toLowerCase();
        if (!name.contains(query) && !text.contains(query)) return false;
      }
      if (entry is SpellData) {
        if (_levelFilter != null && entry.level != _levelFilter) return false;
        if (_schoolFilter != null &&
            entry.school.trim().toUpperCase() != _schoolFilter) {
          return false;
        }
        if (_classFilter != null &&
            !entry.classes.any(
              (value) => value.trim().toLowerCase() == _classFilter,
            )) {
          return false;
        }
        if (_ritualOnly && !_isRitual(entry)) return false;
      } else if (entry is Creature) {
        if (_crFilter != null && entry.cr != _crFilter) return false;
        if (_monsterTypeFilter != null &&
            entry.type.trim().toLowerCase() != _monsterTypeFilter) {
          return false;
        }
        if (_sizeFilter != null &&
            entry.size.trim().toLowerCase() != _sizeFilter) {
          return false;
        }
      } else if (entry is ItemData) {
        if (_itemTypeFilter != null && entry.type != _itemTypeFilter) {
          return false;
        }
      }
      return true;
    }).toList();
    filtered.sort(
      (a, b) =>
          wikiEntryName(a)
              .toLowerCase()
              .compareTo(wikiEntryName(b).toLowerCase()),
    );
    return filtered;
  }

  Future<void> _pickOption({
    required String title,
    required List<MapEntry<String, String>> options,
    required String? current,
    required ValueChanged<String?> onSelected,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: p.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DndRadius.xl)),
      ),
      builder: (context) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.65,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: p.textSecondary),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.divider),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      _optionTile(
                        context: context,
                        label: loc.allCategories,
                        selected: current == null,
                        onTap: () => Navigator.of(context).pop(''),
                      ),
                      for (final option in options)
                        _optionTile(
                          context: context,
                          label: option.value,
                          selected: current == option.key,
                          onTap: () => Navigator.of(context).pop(option.key),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (result == null || !mounted) return;
    onSelected(result.isEmpty ? null : result);
  }

  Widget _optionTile({
    required BuildContext context,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final p = DndPalette.of(context);
    return ListTile(
      dense: true,
      title: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: p.textPrimary,
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_rounded, size: 19, color: p.gold)
          : null,
      onTap: onTap,
    );
  }

  List<Widget> _buildFilterChips(AppLocalizations loc, List<dynamic> entries) {
    final chips = <Widget>[];
    switch (widget.category) {
      case WikiCategory.spells:
        final levels = <String>{};
        final schools = <String>{};
        final classes = <String>{};
        for (final entry in entries) {
          if (entry is! SpellData) continue;
          if (entry.level.trim().isNotEmpty) levels.add(entry.level);
          if (entry.school.trim().isNotEmpty) {
            schools.add(entry.school.trim().toUpperCase());
          }
          for (final className in entry.classes) {
            if (className.trim().isNotEmpty) classes.add(className.trim());
          }
        }
        final sortedLevels = levels.toList()
          ..sort(
            (a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0),
          );
        final sortedSchools = schools.toList()
          ..sort(
            (a, b) =>
                spellSchoolLabel(loc, a).compareTo(spellSchoolLabel(loc, b)),
          );
        final sortedClasses = classes.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

        chips.add(
          WikiFilterChip(
            label: _levelFilter == null
                ? loc.level
                : '${loc.level}: ${spellLevelLabel(loc, _levelFilter!)}',
            selected: _levelFilter != null,
            onTap: () => _pickOption(
              title: loc.level,
              options: [
                for (final level in sortedLevels)
                  MapEntry(level, spellLevelLabel(loc, level)),
              ],
              current: _levelFilter,
              onSelected: (value) => setState(() => _levelFilter = value),
            ),
          ),
        );
        chips.add(
          WikiFilterChip(
            label: _schoolFilter == null
                ? loc.school
                : '${loc.school}: ${spellSchoolLabel(loc, _schoolFilter!)}',
            selected: _schoolFilter != null,
            onTap: () => _pickOption(
              title: loc.school,
              options: [
                for (final school in sortedSchools)
                  MapEntry(school, spellSchoolLabel(loc, school)),
              ],
              current: _schoolFilter,
              onSelected: (value) => setState(() => _schoolFilter = value),
            ),
          ),
        );
        chips.add(
          WikiFilterChip(
            label: _classFilter == null
                ? loc.classesKey
                : '${loc.classesKey}: $_classFilter',
            selected: _classFilter != null,
            onTap: () => _pickOption(
              title: loc.classesKey,
              options: [
                for (final className in sortedClasses)
                  MapEntry(className.toLowerCase(), className),
              ],
              current: _classFilter,
              onSelected: (value) => setState(() => _classFilter = value),
            ),
          ),
        );
        chips.add(
          WikiFilterChip(
            label: loc.ritual,
            selected: _ritualOnly,
            showChevron: false,
            onTap: () => setState(() => _ritualOnly = !_ritualOnly),
          ),
        );
        break;
      case WikiCategory.creatures:
        final crs = <String>{};
        final types = <String>{};
        final sizes = <String>{};
        for (final entry in entries) {
          if (entry is! Creature) continue;
          if (entry.cr.trim().isNotEmpty) crs.add(entry.cr.trim());
          if (entry.type.trim().isNotEmpty) types.add(entry.type.trim());
          if (entry.size.trim().isNotEmpty) sizes.add(entry.size.trim());
        }
        final sortedCrs = crs.toList()
          ..sort((a, b) => _crValue(a).compareTo(_crValue(b)));
        final sortedTypes = types.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        final sortedSizes = sizes.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

        chips.add(
          WikiFilterChip(
            label: _crFilter == null ? loc.cr : '${loc.cr}: $_crFilter',
            selected: _crFilter != null,
            onTap: () => _pickOption(
              title: loc.cr,
              options: [for (final cr in sortedCrs) MapEntry(cr, cr)],
              current: _crFilter,
              onSelected: (value) => setState(() => _crFilter = value),
            ),
          ),
        );
        chips.add(
          WikiFilterChip(
            label: _monsterTypeFilter == null
                ? loc.type
                : '${loc.type}: $_monsterTypeFilter',
            selected: _monsterTypeFilter != null,
            onTap: () => _pickOption(
              title: loc.type,
              options: [
                for (final type in sortedTypes)
                  MapEntry(type.toLowerCase(), type),
              ],
              current: _monsterTypeFilter,
              onSelected: (value) => setState(() => _monsterTypeFilter = value),
            ),
          ),
        );
        chips.add(
          WikiFilterChip(
            label: _sizeFilter == null ? loc.size : '${loc.size}: $_sizeFilter',
            selected: _sizeFilter != null,
            onTap: () => _pickOption(
              title: loc.size,
              options: [
                for (final size in sortedSizes)
                  MapEntry(size.toLowerCase(), size),
              ],
              current: _sizeFilter,
              onSelected: (value) => setState(() => _sizeFilter = value),
            ),
          ),
        );
        break;
      case WikiCategory.items:
        final itemTypes = <String>{};
        for (final entry in entries) {
          if (entry is! ItemData) continue;
          if (entry.type.trim().isNotEmpty) itemTypes.add(entry.type.trim());
        }
        final sortedTypes = itemTypes.toList()
          ..sort(
            (a, b) => itemTypeLabel(loc, a).compareTo(itemTypeLabel(loc, b)),
          );
        chips.add(
          WikiFilterChip(
            label: _itemTypeFilter == null
                ? loc.type
                : '${loc.type}: ${itemTypeLabel(loc, _itemTypeFilter!)}',
            selected: _itemTypeFilter != null,
            onTap: () => _pickOption(
              title: loc.type,
              options: [
                for (final type in sortedTypes)
                  MapEntry(type, itemTypeLabel(loc, type)),
              ],
              current: _itemTypeFilter,
              onSelected: (value) => setState(() => _itemTypeFilter = value),
            ),
          ),
        );
        break;
      default:
        break;
    }
    final hasProvenanceMetadata = entries.any(
      (entry) => wikiEntryMeta(entry) != null,
    );
    if (hasProvenanceMetadata) {
      const unspecifiedKey = '__unspecified__';
      final editionOptions = wikiEditionFilterOptions(entries, loc);
      final sourceOptions = wikiSourceFilterOptions(entries, loc);
      if (editionOptions.isNotEmpty) {
        chips.add(
          WikiFilterChip(
            label: _editionFilter == null
                ? loc.wikiEdition
                : '${loc.wikiEdition}: ${_editionFilter!.isEmpty ? loc.wikiUnspecified : _editionFilter}',
            selected: _editionFilter != null,
            onTap: () => _pickOption(
              title: loc.wikiEdition,
              options: [
                for (final option in editionOptions)
                  MapEntry(
                    option.key.isEmpty ? unspecifiedKey : option.key,
                    option.label,
                  ),
              ],
              current: _editionFilter == null
                  ? null
                  : (_editionFilter!.isEmpty
                        ? unspecifiedKey
                        : _editionFilter),
              onSelected: (value) => setState(
                () => _editionFilter = value == unspecifiedKey ? '' : value,
              ),
            ),
          ),
        );
      }
      if (sourceOptions.isNotEmpty) {
        String? selectedLabel;
        for (final option in sourceOptions) {
          if (option.key == (_sourceFilter ?? '')) {
            selectedLabel = option.label;
            break;
          }
        }
        chips.add(
          WikiFilterChip(
            label: _sourceFilter == null
                ? loc.wikiSource
                : '${loc.wikiSource}: ${selectedLabel ?? loc.wikiUnspecified}',
            selected: _sourceFilter != null,
            onTap: () => _pickOption(
              title: loc.wikiSource,
              options: [
                for (final option in sourceOptions)
                  MapEntry(
                    option.key.isEmpty ? unspecifiedKey : option.key,
                    option.label,
                  ),
              ],
              current: _sourceFilter == null
                  ? null
                  : (_sourceFilter!.isEmpty
                        ? unspecifiedKey
                        : _sourceFilter),
              onSelected: (value) => setState(
                () => _sourceFilter = value == unspecifiedKey ? '' : value,
              ),
            ),
          ),
        );
      }
    }
    return chips;
  }

  Future<void> _openEntry(dynamic entry) async {
    final result = await openWikiEntry(
      context,
      category: widget.category,
      entry: entry,
      callbacks: widget.callbacks,
      userState: widget.userState,
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final filtered = _applyFilters(_entries);
    final chips = _buildFilterChips(loc, _entries);

    return Scaffold(
      appBar: DndAppBar(
        title: widget.category.label(loc),
        iconAsset: widget.category.iconAsset,
      ),
      body: DndBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: WikiBreadcrumbs(
                    items: [
                      WikiBreadcrumbItem(
                        label: loc.compendium,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      WikiBreadcrumbItem(label: widget.category.label(loc)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: WikiSearchField(
                    controller: _searchController,
                    hint: loc.searchCompendium,
                  ),
                ),
                if (chips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          for (var i = 0; i < chips.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            chips[i],
                          ],
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          loc.showingResults(
                            '${filtered.length}',
                            '${_entries.length}',
                          ),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: p.textMuted,
                          ),
                        ),
                      ),
                      if (_hasActiveFilters)
                        TextButton(
                          onPressed: _clearFilters,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: p.gold,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 32),
                          ),
                          child: Text(
                            loc.clearFilters,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const DndLoadingState()
                      : _error
                      ? DndErrorState(
                          message: loc.operationFailed,
                          onRetry: _loadEntries,
                        )
                      : filtered.isEmpty
                      ? SingleChildScrollView(
                          child: DndEmptyState(
                            iconAsset: DndIcons.search,
                            title: loc.noresultfound,
                            message: loc.noSearchResultsHint,
                            actionLabel: _hasActiveFilters || _query.isNotEmpty
                                ? loc.clearFilters
                                : null,
                            onAction: _hasActiveFilters || _query.isNotEmpty
                                ? () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                    _clearFilters();
                                  }
                                : null,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final entry = filtered[index];
                            return WikiEntryRow(
                              category: widget.category,
                              entry: entry,
                              isFavorite: widget.userState.isFavorite(
                                widget.category,
                                entry,
                              ),
                              onToggleFavorite: () => widget.userState
                                  .toggleFavorite(widget.category, entry),
                              onTap: () => _openEntry(entry),
                            );
                          },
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
