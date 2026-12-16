import 'package:dnd/configs/colours.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_category_view.dart';
import 'package:dnd/views/wiki/wiki_navigation.dart';
import 'package:dnd/views/wiki/wiki_search_view.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';
import 'package:dnd/views/wiki/wiki_editor/background_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/class_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/creature_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/feat_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/item_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/race_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/spell_editor_view.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xml/xml.dart' as xml;

class WikiPage extends StatefulWidget {
  final WikiParser wikiParser;
  final bool importFeat;

  const WikiPage({
    super.key,
    required this.wikiParser,
    this.importFeat = false,
  });

  @override
  WikiPageState createState() => WikiPageState();
}

class _ResolvedSavedEntry {
  final WikiCategory category;
  final dynamic entry;

  const _ResolvedSavedEntry(this.category, this.entry);
}

class WikiPageState extends State<WikiPage> {
  late final WikiCatalog _catalog;
  late final WikiUserState _userState;
  final TextEditingController _hubSearchController = TextEditingController();

  bool _loading = true;
  bool _error = false;
  Map<WikiCategory, int> _counts = {};
  List<_ResolvedSavedEntry> _recentEntries = [];
  List<_ResolvedSavedEntry> _favoriteEntries = [];

  static const List<WikiCategory> _importModeCategories = [
    WikiCategory.classes,
    WikiCategory.races,
    WikiCategory.backgrounds,
    WikiCategory.feats,
    WikiCategory.creatures,
  ];

  List<WikiCategory> get _visibleCategories =>
      widget.importFeat ? _importModeCategories : WikiCategory.values;

  @override
  void initState() {
    super.initState();
    _catalog = WikiCatalog(widget.wikiParser);
    _userState = WikiUserState();
    _catalog.addListener(_onCatalogChanged);
    _userState.addListener(_onUserStateChanged);
    _initialize();
  }

  @override
  void dispose() {
    _catalog.removeListener(_onCatalogChanged);
    _userState.removeListener(_onUserStateChanged);
    _catalog.dispose();
    _userState.dispose();
    _hubSearchController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    await _userState.load();
    await _loadHub(showLoading: true);
  }

  Future<List<_ResolvedSavedEntry>> _resolveSaved(
    List<WikiSavedRef> refs,
  ) async {
    final resolved = await Future.wait(
      refs.map((ref) async {
        try {
          final entry = await _catalog.findByRef(ref.category, ref.name);
          if (entry == null) return null;
          return _ResolvedSavedEntry(ref.category, entry);
        } catch (_) {
          return null;
        }
      }),
    );
    return resolved.whereType<_ResolvedSavedEntry>().toList();
  }

  Future<void> _loadHub({bool showLoading = false}) async {
    if (!mounted) return;
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }
    try {
      final counts = await _catalog.counts();
      final recents = await _resolveSaved(_userState.recents);
      final favorites = await _resolveSaved(_userState.favorites);
      if (!mounted) return;
      setState(() {
        _counts = counts;
        _recentEntries = recents;
        _favoriteEntries = favorites;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  void _onCatalogChanged() {
    _loadHub();
  }

  Future<void> _onUserStateChanged() async {
    if (!mounted) return;
    final recents = await _resolveSaved(_userState.recents);
    final favorites = await _resolveSaved(_userState.favorites);
    if (!mounted) return;
    setState(() {
      _recentEntries = recents;
      _favoriteEntries = favorites;
    });
  }

  WikiEntryCallbacks get _entryCallbacks => WikiEntryCallbacks(
    importFeat: widget.importFeat,
    onEdit: widget.importFeat ? null : _handleEdit,
    onDelete: widget.importFeat ? null : _deleteEntry,
  );

  void _handleEdit(dynamic entry) {
    if (entry is ClassData) {
      _editClass(entry);
    } else if (entry is RaceData) {
      _editRace(entry);
    } else if (entry is BackgroundData) {
      _editBackground(entry);
    } else if (entry is FeatData) {
      _editFeat(entry);
    } else if (entry is SpellData) {
      _editSpell(entry);
    } else if (entry is Creature) {
      _editCreature(entry);
    } else if (entry is ItemData) {
      _editItem(entry);
    }
  }

  Future<void> _deleteEntry(WikiCategory category, String name) {
    switch (category) {
      case WikiCategory.classes:
        return _deleteFromXml(name, widget.wikiParser.deleteClassFromXml);
      case WikiCategory.races:
        return _deleteFromXml(name, widget.wikiParser.deleteRaceFromXml);
      case WikiCategory.backgrounds:
        return _deleteFromXml(name, widget.wikiParser.deleteBackgroundFromXml);
      case WikiCategory.feats:
        return _deleteFromXml(name, widget.wikiParser.deleteFeatFromXml);
      case WikiCategory.spells:
        return _deleteFromXml(name, widget.wikiParser.deleteSpellFromXml);
      case WikiCategory.creatures:
        return _deleteFromXml(name, widget.wikiParser.deleteCreatureFromXml);
      case WikiCategory.items:
        return _deleteFromXml(name, widget.wikiParser.deleteItemFromXml);
    }
  }

  Future<void> _openCategory(WikiCategory category) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => WikiCategoryPage(
          category: category,
          catalog: _catalog,
          userState: _userState,
          callbacks: _entryCallbacks,
        ),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
      return;
    }
    _loadHub();
  }

  Future<void> _openSearch() async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute(
        builder: (_) => WikiSearchPage(
          catalog: _catalog,
          userState: _userState,
          callbacks: _entryCallbacks,
        ),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  Future<void> _openSavedEntry(_ResolvedSavedEntry saved) async {
    final result = await openWikiEntry(
      context,
      category: saved.category,
      entry: saved.entry,
      callbacks: _entryCallbacks,
      userState: _userState,
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    }
  }

  // ---------------------------------------------------------------------------
  // CRUD / import / export plumbing (existing behavior preserved)
  // ---------------------------------------------------------------------------

  Future<void> _deleteXml() async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deletewiki,
      message: loc.confirmItemDelete(loc.compendium),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.close,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.wikiParser.deleteXml();
      _catalog.invalidate();
      if (mounted) {
        showDndSnackBar(context, loc.deleted);
      }
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _saveToXml<T>(T data, Future<void> Function(T) addToDb) async {
    await addToDb(data);
    _catalog.invalidate();
    if (kDebugMode) {
      print("${T.toString()} added successfully to database.");
    }
  }

  Future<void> _deleteFromXml(
    String name,
    Future<void> Function(xml.XmlDocument, String) deleteFromXml,
  ) async {
    await deleteFromXml(xml.XmlDocument(), name);
    _catalog.invalidate();
  }

  Future<void> _updateInXml<T>(
    String oldName,
    T data,
    Future<void> Function(xml.XmlDocument, String, T) updateInXml,
  ) async {
    await updateInXml(xml.XmlDocument(), oldName, data);
    _catalog.invalidate();
  }

  Future<void> _addclass() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddClassPage(
          onSave: (newClass) async {
            await _saveToXml(newClass, widget.wikiParser.addClass);
          },
        ),
      ),
    );
  }

  Future<void> _addRace() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRacePage(
          onSave: (newRace) async {
            await _saveToXml(newRace, widget.wikiParser.addRace);
          },
        ),
      ),
    );
  }

  Future<void> _addBackground() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddBackgroundPage(
          onSave: (newBackground) async {
            await _saveToXml(newBackground, widget.wikiParser.addBackground);
          },
        ),
      ),
    );
  }

  Future<void> _addFeat() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFeatPage(
          onSave: (newFeat) async {
            await _saveToXml(newFeat, widget.wikiParser.addFeat);
          },
        ),
      ),
    );
  }

  Future<void> _addSpell() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSpellPage(
          onSave: (newSpell) async {
            await _saveToXml(newSpell, widget.wikiParser.addSpell);
          },
        ),
      ),
    );
  }

  Future<void> _addCreature() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCreaturePage(
          onSave: (newCreature) async {
            await _saveToXml(newCreature, widget.wikiParser.addCreature);
          },
        ),
      ),
    );
  }

  Future<void> _addItem() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddItemPage(
          onSave: (newItem) async {
            await _saveToXml(newItem, widget.wikiParser.addItem);
          },
        ),
      ),
    );
  }

  Future<void> _editClass(ClassData classData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddClassPage(
          existingClass: classData,
          onSave: (updatedClass) async {
            await _updateInXml(
              classData.name,
              updatedClass,
              widget.wikiParser.updateClassInXml,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editRace(RaceData raceData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRacePage(
          existingRace: raceData,
          onSave: (updatedRace) async {
            await _updateInXml(
              raceData.name,
              updatedRace,
              widget.wikiParser.updateRaceInXml,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editBackground(BackgroundData backgroundData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddBackgroundPage(
          existingBackground: backgroundData,
          onSave: (updatedBackground) async {
            await _updateInXml(
              backgroundData.name,
              updatedBackground,
              widget.wikiParser.updateBackgroundInXml,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editFeat(FeatData featData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFeatPage(
          existingFeat: featData,
          onSave: (updatedFeat) async {
            await _updateInXml(
              featData.name,
              updatedFeat,
              widget.wikiParser.updateFeatInXml,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editSpell(SpellData spellData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSpellPage(
          existingSpell: spellData,
          onSave: (updatedSpell) async {
            await _updateInXml(
              spellData.name,
              updatedSpell,
              widget.wikiParser.updateSpellInXml,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editCreature(Creature creature) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCreaturePage(
          existingCreature: creature,
          onSave: (updatedCreature) async {
            await _updateInXml(
              creature.name,
              updatedCreature,
              widget.wikiParser.updateCreatureInXml,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editItem(ItemData item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddItemPage(
          existingItem: item,
          onSave: (updatedItem) async {
            await _updateInXml(
              item.name,
              updatedItem,
              widget.wikiParser.updateItemInXml,
            );
          },
        ),
      ),
    );
  }

  void _showAddMenu() {
    final loc = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.school, color: AppColors.accentTeal),
              title: Text(loc.classesKey),
              onTap: () {
                Navigator.pop(context);
                _addclass();
              },
            ),
            ListTile(
              leading: Icon(Icons.people, color: AppColors.accentPurple),
              title: Text(loc.races),
              onTap: () {
                Navigator.pop(context);
                _addRace();
              },
            ),
            ListTile(
              leading: Icon(Icons.book, color: AppColors.accentTeal),
              title: Text(loc.backgrounds),
              onTap: () {
                Navigator.pop(context);
                _addBackground();
              },
            ),
            ListTile(
              leading: Icon(Icons.star, color: AppColors.accentPurple),
              title: Text(loc.talents),
              onTap: () {
                Navigator.pop(context);
                _addFeat();
              },
            ),
            ListTile(
              leading: Icon(Icons.auto_fix_high, color: AppColors.accentTeal),
              title: Text(loc.spells),
              onTap: () {
                Navigator.pop(context);
                _addSpell();
              },
            ),
            ListTile(
              leading: Icon(Icons.pets, color: AppColors.accentPurple),
              title: Text(loc.monster),
              onTap: () {
                Navigator.pop(context);
                _addCreature();
              },
            ),
            ListTile(
              leading: Icon(Icons.inventory, color: AppColors.accentTeal),
              title: Text(loc.item),
              onTap: () {
                Navigator.pop(context);
                _addItem();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> importXml() async {
    final loc = AppLocalizations.of(context)!;

    final pickedFile = await FilePicker.pickFile(type: FileType.any);
    final filePath = pickedFile?.path;

    if (filePath == null || filePath.isEmpty) {
      if (mounted) {
        showDndErrorSnackBar(context, loc.noimportfiles);
      }
      return;
    }
    if (!filePath.toLowerCase().endsWith('.xml')) {
      if (mounted) {
        showDndErrorSnackBar(context, loc.onlyxmlallowed);
      }
      return;
    }

    try {
      await widget.wikiParser.importXml(filePath);
      _catalog.invalidate();
      if (mounted) {
        showDndSnackBar(context, loc.importgood);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Import error: $e');
      }
      if (mounted) {
        showDndErrorSnackBar(context, '${loc.importbad}: $e');
      }
    }
  }

  Future<void> exportXml() async {
    final loc = AppLocalizations.of(context)!;
    try {
      await widget.wikiParser.exportXml();
      if (mounted) {
        showDndSnackBar(context, loc.exportgood);
      }
    } catch (e) {
      if (mounted) {
        showDndErrorSnackBar(context, '${loc.exportbad}: $e');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Hub UI
  // ---------------------------------------------------------------------------

  PreferredSizeWidget _buildAppBar(AppLocalizations loc, DndPalette p) {
    return DndAppBar(
      title: loc.compendium,
      iconAsset: DndIcons.book,
      actions: [
        IconButton(
          icon: DndIcon(DndIcons.search, size: 21, color: p.gold),
          tooltip: loc.search,
          onPressed: _openSearch,
        ),
        if (!widget.importFeat)
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: p.gold),
            onSelected: (value) async {
              if (value == 'import') {
                await importXml();
              } else if (value == 'export') {
                await exportXml();
              } else if (value == 'delete') {
                await _deleteXml();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'import',
                child: Row(
                  children: [
                    DndIcon(DndIcons.scroll, size: 17, color: p.textSecondary),
                    const SizedBox(width: 10),
                    Text(loc.importwiki),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'export',
                child: Row(
                  children: [
                    DndIcon(DndIcons.trade, size: 17, color: p.textSecondary),
                    const SizedBox(width: 10),
                    Text(loc.exportwiki),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    DndIcon(DndIcons.close, size: 17, color: p.error),
                    const SizedBox(width: 10),
                    Text(loc.deletewiki, style: TextStyle(color: p.error)),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildCategoryTile(
    BuildContext context,
    WikiCategory category,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final accent = category.accent(p);
    final count = _counts[category] ?? 0;
    return DndCard(
      onTap: () => _openCategory(category),
      accentColor: accent,
      radius: DndRadius.lg,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DndIconBadge(
                asset: category.iconAsset,
                size: 42,
                iconSize: 22,
                color: accent,
              ),
              const Spacer(),
              Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 21),
            ],
          ),
          const Spacer(),
          Text(
            category.label(loc),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Cinzel',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            loc.entryCount('$count'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedSection({
    required BuildContext context,
    required String title,
    required String iconAsset,
    required List<_ResolvedSavedEntry> entries,
  }) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DndSectionHeader(title: title, iconAsset: iconAsset),
        const SizedBox(height: 12),
        SizedBox(
          height: 106,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final saved = entries[index];
              return WikiSavedEntryCard(
                category: saved.category,
                entry: saved.entry,
                onTap: () => _openSavedEntry(saved),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHubBody(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    if (_loading) return const Center(child: DndLoadingState());
    if (_error) {
      return Center(
        child: DndErrorState(
          message: loc.operationFailed,
          onRetry: () => _loadHub(showLoading: true),
        ),
      );
    }

    final totalEntries = _counts.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    final visibleCategories = _visibleCategories;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: RefreshIndicator(
          onRefresh: () => _loadHub(showLoading: false),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
            children: [
              Text(
                loc.compendiumSubtitle,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  height: 1.45,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              WikiSearchField(
                controller: _hubSearchController,
                hint: loc.searchCompendium,
                readOnly: true,
                onTap: _openSearch,
              ),
              const SizedBox(height: 22),
              if (totalEntries == 0)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: DndEmptyState(
                    iconAsset: DndIcons.book,
                    title: loc.compendiumEmptyTitle,
                    message: loc.compendiumEmptyMessage,
                    actionLabel: widget.importFeat ? null : loc.importwiki,
                    onAction: widget.importFeat ? null : importXml,
                  ),
                )
              else ...[
                if (_recentEntries.isNotEmpty) ...[
                  _buildSavedSection(
                    context: context,
                    title: loc.continueReading,
                    iconAsset: DndIcons.time,
                    entries: _recentEntries,
                  ),
                  const SizedBox(height: 22),
                ],
                if (_favoriteEntries.isNotEmpty) ...[
                  _buildSavedSection(
                    context: context,
                    title: loc.favorites,
                    iconAsset: DndIcons.star,
                    entries: _favoriteEntries,
                  ),
                  const SizedBox(height: 22),
                ],
                DndSectionHeader(
                  title: loc.browseCategories,
                  iconAsset: DndIcons.book,
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width >= 900
                        ? 4
                        : width >= 560
                        ? 3
                        : 2;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleCategories.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 114,
                      ),
                      itemBuilder: (context, index) => _buildCategoryTile(
                        context,
                        visibleCategories[index],
                        loc,
                        p,
                      ),
                    );
                  },
                ),
                if (_favoriteEntries.isEmpty && _favoritesHintVisible)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.star_border_rounded,
                          size: 16,
                          color: p.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            loc.favoritesHint,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool get _favoritesHintVisible => !widget.importFeat;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: _buildAppBar(loc, p),
      floatingActionButton: widget.importFeat
          ? null
          : FloatingActionButton(
              onPressed: _showAddMenu,
              tooltip: loc.add,
              child: const Icon(Icons.add_rounded),
            ),
      body: DndBackdrop(child: _buildHubBody(context)),
    );
  }
}
