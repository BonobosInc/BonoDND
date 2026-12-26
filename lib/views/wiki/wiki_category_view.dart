import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/classes/wiki_weapon.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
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

  /// Optional overrides used by direct wiki picker flows.
  final String? pickerTitle;
  final String? pickerIconAsset;
  final Widget? pickerBanner;
  final String Function(int count, AppLocalizations loc)? pickerConfirmLabel;
  final bool weaponPicker;

  const WikiCategoryPage({
    super.key,
    required this.category,
    required this.catalog,
    required this.userState,
    required this.callbacks,
    this.pickerTitle,
    this.pickerIconAsset,
    this.pickerBanner,
    this.pickerConfirmLabel,
    this.weaponPicker = false,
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
  bool _descriptionFallback = false;
  int _loadGeneration = 0;

  String? _levelFilter;
  String? _schoolFilter;
  String? _classFilter;
  bool _ritualOnly = false;
  String? _crFilter;
  String? _monsterTypeFilter;
  String? _sizeFilter;
  String? _itemTypeFilter;
  String? _weaponTypeFilter;
  String? _damageTypeFilter;
  String? _editionFilter;
  String? _sourceFilter;

  WikiPickerSession? get _picker => widget.callbacks.picker;
  bool get _isPicker => _picker != null;
  bool get _isMultiPicker => _picker?.mode == WikiPickerMode.multi;

  @override
  void initState() {
    super.initState();
    widget.catalog.addListener(_onCatalogChanged);
    widget.userState.addListener(_onUserChanged);
    _picker?.addListener(_onPickerChanged);
    unawaited(widget.userState.load());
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
    _picker?.removeListener(_onPickerChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onCatalogChanged() {
    _loadEntries();
  }

  void _onUserChanged() {
    if (mounted) setState(() {});
  }

  void _onPickerChanged() {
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
      final rawEntries = await widget.catalog.entries(widget.category);
      final picker = _picker;
      final entries = picker == null
          ? rawEntries
          : rawEntries.where(picker.acceptsEntry).toList();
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
    if (_editionFilter != null ||
        _sourceFilter != null ||
        _weaponTypeFilter != null ||
        _damageTypeFilter != null) {
      return true;
    }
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
      _weaponTypeFilter = null;
      _damageTypeFilter = null;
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

  String _metadataText(dynamic entry) {
    final parts = <String>[];
    final meta = wikiEntryMeta(entry);
    if (meta != null) {
      parts.add(meta.source);
      parts.add(meta.sourceName);
      parts.add(meta.edition);
    }
    if (entry is SpellData) {
      parts.addAll(entry.classes);
      parts.add(entry.level);
      parts.add(entry.school);
      parts.add(entry.ritual);
    } else if (entry is Creature) {
      parts.addAll([entry.type, entry.size, entry.cr, entry.alignment]);
    } else if (entry is ItemData) {
      parts.addAll([entry.type, entry.dmgType, entry.property, entry.detail]);
    } else if (entry is ClassData) {
      parts.addAll([
        entry.spellAbility,
        entry.armor,
        entry.weapons,
        entry.tools,
      ]);
    } else if (entry is RaceData) {
      parts.addAll([entry.size, entry.ability, entry.proficiency]);
    } else if (entry is BackgroundData) {
      parts.add(entry.proficiency);
    } else if (entry is FeatData) {
      parts.add(entry.prerequisite ?? '');
    }
    return parts.join(' ').toLowerCase();
  }

  int _nameRank(String nameLower, String query) {
    if (nameLower == query) return 0;
    if (nameLower.startsWith(query)) return 1;
    final tokens = nameLower.split(RegExp(r'[^a-z0-9]+'));
    if (tokens.any((t) => t.isNotEmpty && t.startsWith(query))) return 2;
    if (nameLower.contains(query)) return 3;
    return 99;
  }

  List<dynamic> _applyFilters(List<dynamic> entries) {
    final query = _query.trim().toLowerCase();
    _descriptionFallback = false;
    final filtered = entries.where((entry) {
      if (!wikiEntryMatchesProvenance(
        entry,
        editions: _editionFilter == null ? null : {_editionFilter!},
        sourceKey: _sourceFilter,
      )) {
        return false;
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
        if (widget.weaponPicker) {
          if (_weaponTypeFilter != null &&
              wikiWeaponTypeCode(entry) != _weaponTypeFilter) {
            return false;
          }
          if (_damageTypeFilter != null &&
              wikiWeaponDamageTypeName(entry.dmgType) != _damageTypeFilter) {
            return false;
          }
        } else if (_itemTypeFilter != null && entry.type != _itemTypeFilter) {
          return false;
        }
      }
      return true;
    }).toList();
    if (query.isEmpty) {
      filtered.sort(
        (a, b) =>
            wikiEntryName(a)
                .toLowerCase()
                .compareTo(wikiEntryName(b).toLowerCase()),
      );
      return filtered;
    }

    if (_isPicker) {
      // Pickers prioritize name and compact structured metadata. Full-text
      // matches are only used when there is no primary match, avoiding noisy
      // results such as searching "Wizard" and receiving every class that
      // merely mentions a Wizard in its description.
      final tokens = query
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty)
          .toList();
      bool matchesAll(String text) => tokens.every(text.contains);
      final primary = <(int, dynamic)>[];
      for (final entry in filtered) {
        final nameLower = wikiEntryName(entry).toLowerCase();
        final metadata = _metadataText(entry);
        var rank = _nameRank(nameLower, query);
        if (rank == 99 && tokens.length > 1 && matchesAll(nameLower)) {
          rank = 4;
        }
        if (rank == 99 && matchesAll('$nameLower $metadata')) rank = 5;
        if (rank != 99) primary.add((rank, entry));
      }
      if (primary.isNotEmpty) {
        primary.sort((a, b) {
          final byRank = a.$1.compareTo(b.$1);
          if (byRank != 0) return byRank;
          return wikiEntryName(a.$2)
              .toLowerCase()
              .compareTo(wikiEntryName(b.$2).toLowerCase());
        });
        return primary.map((e) => e.$2).toList();
      }
      _descriptionFallback = true;
      final textMatches =
          filtered.where((entry) {
            final name = wikiEntryName(entry).toLowerCase();
            final text = wikiEntryText(entry).toLowerCase();
            return matchesAll('$name $text');
          }).toList()..sort(
            (a, b) =>
                wikiEntryName(a)
                    .toLowerCase()
                    .compareTo(wikiEntryName(b).toLowerCase()),
          );
      return textMatches;
    }

    // General Compendium browsing keeps full-text search behavior.
    final tokens = query
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final textMatches =
        filtered.where((entry) {
          final name = wikiEntryName(entry).toLowerCase();
          final text = wikiEntryText(entry).toLowerCase();
          final combined = '$name $text';
          return tokens.every(combined.contains);
        }).toList()..sort(
          (a, b) =>
              wikiEntryName(a)
                  .toLowerCase()
                  .compareTo(wikiEntryName(b).toLowerCase()),
        );
    return textMatches;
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
      sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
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
        if (widget.weaponPicker) {
          final damageTypes = <String>{};
          for (final entry in entries) {
            if (entry is! ItemData) continue;
            final damage = wikiWeaponDamageTypeName(entry.dmgType);
            if (damage.isNotEmpty) damageTypes.add(damage);
          }
          final sortedDamageTypes = damageTypes.toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
          chips.add(
            WikiFilterChip(
              label: _weaponTypeFilter == null
                  ? loc.wikiWeaponType
                  : '${loc.wikiWeaponType}: ${_weaponTypeFilter == 'R' ? loc.wikiRanged : loc.wikiMelee}',
              selected: _weaponTypeFilter != null,
              onTap: () => _pickOption(
                title: loc.wikiWeaponType,
                options: [
                  MapEntry('M', loc.wikiMelee),
                  MapEntry('R', loc.wikiRanged),
                ],
                current: _weaponTypeFilter,
                onSelected: (value) =>
                    setState(() => _weaponTypeFilter = value),
              ),
            ),
          );
          if (sortedDamageTypes.isNotEmpty) {
            chips.add(
              WikiFilterChip(
                label: _damageTypeFilter == null
                    ? loc.damagetype
                    : '${loc.damagetype}: $_damageTypeFilter',
                selected: _damageTypeFilter != null,
                onTap: () => _pickOption(
                  title: loc.damagetype,
                  options: [
                    for (final damage in sortedDamageTypes)
                      MapEntry(damage, damage),
                  ],
                  current: _damageTypeFilter,
                  onSelected: (value) =>
                      setState(() => _damageTypeFilter = value),
                ),
              ),
            );
          }
          break;
        }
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
                  : (_editionFilter!.isEmpty ? unspecifiedKey : _editionFilter),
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
                  : (_sourceFilter!.isEmpty ? unspecifiedKey : _sourceFilter),
              onSelected: (value) => setState(
                () => _sourceFilter = value == unspecifiedKey ? '' : value,
              ),
            ),
          ),
        );
      }
    }
    final preference = widget.userState.duplicateEditionPreference;
    chips.add(
      WikiFilterChip(
        key: const ValueKey('wiki-filter-version-preference'),
        label: wikiVersionPreferenceChipLabel(preference, loc),
        selected: preference != WikiDuplicateEditionPreference.off,
        onTap: () => _pickOption(
          title: loc.wikiVersionPreference,
          options: [
            for (final option in WikiDuplicateEditionPreference.values)
              MapEntry(option.name, wikiVersionPreferenceLabel(option, loc)),
          ],
          current: preference.name,
          onSelected: (value) {
            final selected = WikiDuplicateEditionPreference.values.firstWhere(
              (option) => option.name == value,
              orElse: () => WikiDuplicateEditionPreference.off,
            );
            widget.userState.setDuplicateEditionPreference(selected);
          },
        ),
      ),
    );
    return chips;
  }

  Future<bool> _prepareEntry(dynamic entry) async {
    final picker = _picker;
    await (picker == null ? widget.userState : null)?.recordRecent(
      widget.category,
      entry,
    );
    return mounted;
  }

  Widget _buildEntryPage(dynamic entry) {
    final picker = _picker;
    return buildWikiDetailPage(
      entry,
      category: widget.category,
      callbacks: widget.callbacks,
      userState: picker == null ? widget.userState : null,
    );
  }

  void _handleEntryClosed(dynamic result) {
    if (!mounted) return;
    final picker = _picker;
    if (picker != null) {
      if (picker.mode == WikiPickerMode.single &&
          result != null &&
          picker.acceptsEntry(result)) {
        Navigator.of(context).pop(result);
      }
      return;
    }
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  String? _pickerRowSubtitle(dynamic entry, AppLocalizations loc) {
    if (!widget.weaponPicker || entry is! ItemData) return null;
    final parts = <String>[];
    if (entry.dmg1.trim().isNotEmpty) parts.add(entry.dmg1.trim());
    if (entry.dmg2.trim().isNotEmpty) parts.add('(${entry.dmg2.trim()})');
    final damageType = wikiWeaponDamageTypeName(entry.dmgType);
    if (damageType.isNotEmpty) parts.add(damageType);
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  Widget _buildPickerBottomBar(AppLocalizations loc, DndPalette p) {
    final picker = _picker!;
    final count = picker.selectedCount;
    final countLabel = loc.wikiSelectedCount('$count');
    final actionLabel =
        widget.pickerConfirmLabel?.call(count, loc) ??
        loc.wikiImportCount('$count', '');

    final clearButton = TextButton(
      onPressed: count == 0 ? null : picker.clear,
      style: TextButton.styleFrom(
        foregroundColor: p.gold,
        visualDensity: VisualDensity.compact,
      ),
      child: Text(loc.wikiClearSelection),
    );
    final confirmButton = FilledButton(
      key: const ValueKey('wiki-picker-confirm'),
      onPressed: picker.canConfirm
          ? () =>
                Navigator.of(context)
                    .pop(List<dynamic>.of(picker.selectedEntries))
          : null,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(actionLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    final countText = Text(
      countLabel,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: count == 0 ? p.textMuted : p.textPrimary,
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 430) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(child: countText),
                            clearButton,
                          ],
                        ),
                        const SizedBox(height: 8),
                        confirmButton,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: countText),
                      clearButton,
                      const SizedBox(width: 8),
                      confirmButton,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildPickerBanner() {
    if (!_isPicker) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: widget.pickerBanner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final filtered = _applyFilters(_entries);
    final preference = widget.userState.duplicateEditionPreference;
    final groups = groupWikiEntries(
      category: widget.category,
      entries: filtered,
      preference: preference,
      sourceFilter: _sourceFilter,
    );
    final picker = _picker;
    final displayEntries = <dynamic>[];
    for (final group in groups) {
      var shown = group.representative;
      if (picker != null) {
        for (final entry in group.entries) {
          if (picker.isSelected(entry)) {
            shown = entry;
            break;
          }
        }
      }
      displayEntries.add(shown);
    }
    final filteredCardCount = displayEntries.length;
    final totalCardCount = wikiGroupedEntryCount(
      category: widget.category,
      entries: _entries,
    );
    final chips = _buildFilterChips(loc, _entries);
    final isMultiPicker = _isMultiPicker;
    final banner = _buildPickerBanner();

    return Scaffold(
      appBar: DndAppBar(
        title: widget.pickerTitle ?? widget.category.label(loc),
        iconAsset: widget.pickerIconAsset ?? widget.category.iconAsset,
      ),
      body: DndBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_isPicker)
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
                ?banner,
                Padding(
                  padding: EdgeInsets.fromLTRB(16, _isPicker ? 12 : 12, 16, 0),
                  child: WikiSearchField(
                    controller: _searchController,
                    hint: loc.searchCompendium,
                  ),
                ),
                if (chips.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Wrap(spacing: 8, runSpacing: 8, children: chips),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          loc.showingResults(
                            '$filteredCardCount',
                            '$totalCardCount',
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
                if (_descriptionFallback && _query.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Text(
                      loc.wikiDescriptionMatches,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                Expanded(
                  child: DndStateSwitcher(
                    child: _loading
                        ? const DndLoadingState(
                            key: ValueKey('wiki-category-loading'),
                          )
                        : _error
                        ? DndErrorState(
                            key: const ValueKey('wiki-category-error'),
                            message: loc.operationFailed,
                            onRetry: _loadEntries,
                          )
                        : displayEntries.isEmpty
                        ? SingleChildScrollView(
                            key: const ValueKey('wiki-category-empty'),
                            child: DndEmptyState(
                              iconAsset: DndIcons.search,
                              title: loc.noresultfound,
                              message: loc.noSearchResultsHint,
                              actionLabel:
                                  _hasActiveFilters || _query.isNotEmpty
                                  ? (_hasActiveFilters
                                        ? loc.clearFilters
                                        : loc.clearSearch)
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
                            key: const ValueKey('wiki-category-list'),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                            itemCount: displayEntries.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final entry = displayEntries[index];
                              final group = groups[index];
                              final groupEntries = group.entries;
                              final selected =
                                  isMultiPicker &&
                                  picker != null &&
                                  picker.isSelected(entry);
                              return DndEntrance(
                                key: ValueKey(
                                  'wiki-row-${wikiPickerEntryKey(entry)}',
                                ),
                                travel: 6,
                                child: WikiEntryRow(
                                  key: ValueKey(
                                    'wiki-entry-${wikiPickerEntryKey(entry)}',
                                  ),
                                  category: widget.category,
                                  entry: entry,
                                  subtitle: _pickerRowSubtitle(entry, loc),
                                  iconAsset:
                                      widget.weaponPicker && entry is ItemData
                                      ? DndIcons.weaponIcon(entry.name)
                                      : null,
                                  isFavorite: _isPicker
                                      ? widget.userState.isFavorite(
                                          widget.category,
                                          entry,
                                        )
                                      : widget.userState.isFavoriteGroup(
                                          widget.category,
                                          groupEntries,
                                        ),
                                  versionCount: group.versionCount,
                                  onToggleFavorite: picker != null
                                      ? null
                                      : () => widget.userState
                                            .toggleFavoriteGroup(
                                              widget.category,
                                              groupEntries,
                                              representative: entry,
                                            ),
                                  selected: selected,
                                  onSelectionChanged:
                                      isMultiPicker && picker != null
                                      ? (value) {
                                          final accepted = picker.setSelected(
                                            entry,
                                            value,
                                          );
                                          if (!accepted &&
                                              value &&
                                              picker.maxSelection != null &&
                                              mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  loc.creatorPickerLimitReached(
                                                    picker.maxSelection!,
                                                  ),
                                                ),
                                              ),
                                            );
                                          }
                                        }
                                      : null,
                                  onTap: () {},
                                  openBuilder: (_) => _buildEntryPage(entry),
                                  onBeforeOpen: () => _prepareEntry(entry),
                                  onClosed: _handleEntryClosed,
                                ),
                              );
                            },
                          ),
                  ),
                ),
                if (isMultiPicker && picker != null)
                  _buildPickerBottomBar(loc, p),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
