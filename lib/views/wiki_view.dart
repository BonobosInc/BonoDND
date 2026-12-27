import 'dart:async';
import 'dart:io';

import 'package:dnd/configs/colours.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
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
import 'package:dnd/widgets/dnd_expandable.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xml/xml.dart' as xml;
import 'package:dnd/theme/dnd_typography.dart';

class WikiPage extends StatefulWidget {
  final WikiParser wikiParser;
  final bool importFeat;
  final bool promptImportOnOpen;

  const WikiPage({
    super.key,
    required this.wikiParser,
    this.importFeat = false,
    this.promptImportOnOpen = false,
  });

  @override
  WikiPageState createState() => WikiPageState();
}

class _ResolvedSavedEntry {
  final WikiCategory category;
  final dynamic entry;
  final List<dynamic> entries;

  const _ResolvedSavedEntry(this.category, this.entry, this.entries);

  int get versionCount => entries.length;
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
    if (widget.promptImportOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(importXml());
      });
    }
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
    await _userState.reconcileWithCatalog(_catalog);
    await _loadHub(showLoading: true);
  }

  Future<List<_ResolvedSavedEntry>> _resolveSaved(
    List<WikiSavedRef> refs,
  ) async {
    final resolved = <_ResolvedSavedEntry>[];
    final seenGroups = <String>{};
    final preference = _userState.duplicateEditionPreference;
    for (final ref in refs) {
      try {
        final matches = await _catalog.findAllByName(ref.category, ref.name);
        final savedEntries = matches
            .where((entry) => ref.matchesEntry(ref.category, entry))
            .toList();
        if (savedEntries.isEmpty) continue;
        final entry = savedEntries.first;
        final groupable = wikiEntryCanGroup(entry);
        final key = groupable
            ? 'group:${ref.category.name}:${normalizeWikiName(wikiEntryName(entry))}'
            : 'single:${ref.category.name}:${wikiEntryId(entry) ?? identityHashCode(entry)}';
        if (!seenGroups.add(key)) continue;

        final allEntries = await _catalog.entries(ref.category);
        final candidates = wikiVersionCandidates(
          category: ref.category,
          allEntries: allEntries,
          currentEntry: entry,
        );
        dynamic representative = entry;
        if (groupable && preference != WikiDuplicateEditionPreference.off) {
          representative = selectWikiGroupRepresentative(
            candidates,
            preference: preference,
          );
        }
        resolved.add(
          _ResolvedSavedEntry(ref.category, representative, candidates),
        );
      } catch (_) {
        continue;
      }
    }
    return resolved;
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
    catalog: _catalog,
    onEdit: widget.importFeat ? null : _handleEdit,
    onDelete: widget.importFeat ? null : _deleteEntry,
  );

  Future<dynamic> _handleEdit(dynamic entry) async {
    if (entry is ClassData) {
      return _editClass(entry);
    } else if (entry is RaceData) {
      return _editRace(entry);
    } else if (entry is BackgroundData) {
      return _editBackground(entry);
    } else if (entry is FeatData) {
      return _editFeat(entry);
    } else if (entry is SpellData) {
      return _editSpell(entry);
    } else if (entry is Creature) {
      return _editCreature(entry);
    } else if (entry is ItemData) {
      return _editItem(entry);
    }
    return null;
  }

  Future<bool> _deleteEntry(WikiCategory category, dynamic entry) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final id = wikiEntryId(entry);
      if (id != null) {
        await widget.wikiParser.deleteEntryById(category.name, id);
      } else {
        final name = wikiEntryName(entry);
        switch (category) {
          case WikiCategory.classes:
            await _deleteFromXml(name, widget.wikiParser.deleteClassFromXml);
            break;
          case WikiCategory.races:
            await _deleteFromXml(name, widget.wikiParser.deleteRaceFromXml);
            break;
          case WikiCategory.backgrounds:
            await _deleteFromXml(
              name,
              widget.wikiParser.deleteBackgroundFromXml,
            );
            break;
          case WikiCategory.feats:
            await _deleteFromXml(name, widget.wikiParser.deleteFeatFromXml);
            break;
          case WikiCategory.spells:
            await _deleteFromXml(name, widget.wikiParser.deleteSpellFromXml);
            break;
          case WikiCategory.creatures:
            await _deleteFromXml(name, widget.wikiParser.deleteCreatureFromXml);
            break;
          case WikiCategory.items:
            await _deleteFromXml(name, widget.wikiParser.deleteItemFromXml);
            break;
        }
      }
      _catalog.invalidate();
      if (mounted) showDndSnackBar(context, loc.deleted);
      return true;
    } catch (_) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          loc.operationFailed,
          actionLabel: loc.retry,
          onAction: () {
            unawaited(_deleteEntry(category, entry));
          },
        );
      }
      return false;
    }
  }

  Future<void> _openCategory(WikiCategory category) async {
    final result = await DndNavigator.push<dynamic>(
      context,
      (_) => WikiCategoryPage(
        category: category,
        catalog: _catalog,
        userState: _userState,
        callbacks: _entryCallbacks,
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
    final result = await DndNavigator.push<dynamic>(
      context,
      (_) => WikiSearchPage(
        catalog: _catalog,
        userState: _userState,
        callbacks: _entryCallbacks,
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
      message: loc.wikiDeleteConfirmMessage,
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.close,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      final backupPath = await widget.wikiParser.deleteXml();
      _catalog.invalidate();
      try {
        await _userState.reconcileWithCatalog(_catalog, pruneMissing: true);
      } catch (_) {}
      if (mounted) {
        final message = backupPath.isEmpty
            ? loc.deleted
            : '${loc.deleted}\n${loc.wikiImportBackup(backupPath)}';
        showDndSnackBar(context, message);
      }
    } catch (_) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          loc.operationFailed,
          actionLabel: loc.retry,
          onAction: () {
            unawaited(_deleteXml());
          },
        );
      }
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

  Future<int?> _updateEntryById<T>(
    WikiCategory category,
    dynamic original,
    T updated,
    Future<void> Function(xml.XmlDocument, String, T) fallback,
  ) async {
    final id = wikiEntryId(original);
    if (id != null) {
      final newId = await widget.wikiParser.updateEntryById(
        category.name,
        id,
        updated,
      );
      _catalog.invalidate();
      return newId;
    } else {
      await _updateInXml(wikiEntryName(original), updated, fallback);
      return null;
    }
  }

  Future<dynamic> _freshEntry(
    WikiCategory category,
    int? id,
    dynamic fallback,
  ) async {
    if (id == null) return fallback;
    try {
      final entries = await _catalog.entries(category);
      for (final entry in entries) {
        if (wikiEntryId(entry) == id) return entry;
      }
    } catch (_) {
      // Fall back to the editor's saved data if the refresh fails.
    }
    return fallback;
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

  Future<dynamic> _editClass(ClassData classData) async {
    int? savedId;
    final edited = await Navigator.push<ClassData>(
      context,
      MaterialPageRoute(
        builder: (context) => AddClassPage(
          existingClass: classData,
          onSave: (updatedClass) async {
            savedId = await _updateEntryById(
              WikiCategory.classes,
              classData,
              updatedClass,
              widget.wikiParser.updateClassInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.classes, savedId, edited);
  }

  Future<dynamic> _editRace(RaceData raceData) async {
    int? savedId;
    final edited = await Navigator.push<RaceData>(
      context,
      MaterialPageRoute(
        builder: (context) => AddRacePage(
          existingRace: raceData,
          onSave: (updatedRace) async {
            savedId = await _updateEntryById(
              WikiCategory.races,
              raceData,
              updatedRace,
              widget.wikiParser.updateRaceInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.races, savedId, edited);
  }

  Future<dynamic> _editBackground(BackgroundData backgroundData) async {
    int? savedId;
    final edited = await Navigator.push<BackgroundData>(
      context,
      MaterialPageRoute(
        builder: (context) => AddBackgroundPage(
          existingBackground: backgroundData,
          onSave: (updatedBackground) async {
            savedId = await _updateEntryById(
              WikiCategory.backgrounds,
              backgroundData,
              updatedBackground,
              widget.wikiParser.updateBackgroundInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.backgrounds, savedId, edited);
  }

  Future<dynamic> _editFeat(FeatData featData) async {
    int? savedId;
    final edited = await Navigator.push<FeatData>(
      context,
      MaterialPageRoute(
        builder: (context) => AddFeatPage(
          existingFeat: featData,
          onSave: (updatedFeat) async {
            savedId = await _updateEntryById(
              WikiCategory.feats,
              featData,
              updatedFeat,
              widget.wikiParser.updateFeatInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.feats, savedId, edited);
  }

  Future<dynamic> _editSpell(SpellData spellData) async {
    int? savedId;
    final edited = await Navigator.push<SpellData>(
      context,
      MaterialPageRoute(
        builder: (context) => AddSpellPage(
          existingSpell: spellData,
          onSave: (updatedSpell) async {
            savedId = await _updateEntryById(
              WikiCategory.spells,
              spellData,
              updatedSpell,
              widget.wikiParser.updateSpellInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.spells, savedId, edited);
  }

  Future<dynamic> _editCreature(Creature creature) async {
    int? savedId;
    final edited = await Navigator.push<Creature>(
      context,
      MaterialPageRoute(
        builder: (context) => AddCreaturePage(
          existingCreature: creature,
          onSave: (updatedCreature) async {
            savedId = await _updateEntryById(
              WikiCategory.creatures,
              creature,
              updatedCreature,
              widget.wikiParser.updateCreatureInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.creatures, savedId, edited);
  }

  Future<dynamic> _editItem(ItemData item) async {
    int? savedId;
    final edited = await Navigator.push<ItemData>(
      context,
      MaterialPageRoute(
        builder: (context) => AddItemPage(
          existingItem: item,
          onSave: (updatedItem) async {
            savedId = await _updateEntryById(
              WikiCategory.items,
              item,
              updatedItem,
              widget.wikiParser.updateItemInXml,
            );
          },
        ),
      ),
    );
    if (edited == null) return null;
    return _freshEntry(WikiCategory.items, savedId, edited);
  }

  void _showAddMenu() {
    final loc = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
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
              title: Text(loc.feats),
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

  Future<T?> _runWithProgress<T>(
    String message,
    Future<T> Function() action,
  ) async {
    if (!mounted) return null;
    unawaited(
      showDndDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DndCircularProgressIndicator(size: DndSpinnerSize.medium),
                const SizedBox(width: 16),
                Flexible(child: Text(message)),
              ],
            ),
          ),
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    try {
      return await action();
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  Future<void> importXml() async {
    final loc = AppLocalizations.of(context)!;

    final pickedFile = await FilePicker.pickFile(type: FileType.any);
    final filePath = pickedFile?.path;

    if (filePath == null || filePath.isEmpty) {
      // Cancelling the picker is not an error.
      return;
    }
    if (!filePath.toLowerCase().endsWith('.xml')) {
      if (mounted) {
        showDndErrorSnackBar(context, loc.onlyxmlallowed);
      }
      return;
    }
    final fileName = filePath.replaceAll('\\', '/').split('/').last;
    int fileSize = 0;
    try {
      fileSize = await File(filePath).length();
    } catch (_) {}

    WikiImportPlan? plan;
    try {
      plan = await _runWithProgress(
        loc.wikiImportPreparing,
        () => widget.wikiParser.prepareImportFile(filePath, fileName: fileName),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Import parse error: $e');
      }
      if (mounted) {
        showDndErrorSnackBar(context, loc.importbad);
      }
      return;
    }
    if (!mounted || plan == null) return;

    final replaceAll = await _showImportPreview(
      plan,
      fileName: fileName,
      fileSize: fileSize,
    );
    if (!mounted || replaceAll == null) return;

    if (replaceAll) {
      final confirmed = await showDndConfirmDialog(
        context,
        title: loc.wikiImportReplaceConfirmTitle,
        message: loc.wikiImportReplaceConfirmMessage,
        confirmLabel: loc.wikiImportReplaceAll,
        cancelLabel: loc.wikiImportCancel,
        iconAsset: DndIcons.close,
        destructive: true,
      );
      if (confirmed != true || !mounted) return;
    }

    try {
      final result = await _runWithProgress(
        loc.wikiImportApplying,
        () => widget.wikiParser.applyImportPlan(
          plan!,
          replaceAll: replaceAll,
          fileName: fileName,
        ),
      );
      if (result == null) return;
      _catalog.invalidate();
      try {
        await _userState.reconcileWithCatalog(
          _catalog,
          pruneMissing: replaceAll,
        );
      } catch (_) {}
      if (!mounted) return;
      _loadHub();
      final counts = result.counts;
      var message = loc.wikiImportSuccess(
        '${counts.added}',
        '${counts.updated}',
        '${counts.conflicts}',
      );
      if ((result.backupPath ?? '').isNotEmpty) {
        message = '$message\n${loc.wikiImportBackup(result.backupPath!)}';
      }
      showDndSnackBar(context, message);
    } catch (e) {
      if (kDebugMode) {
        print('Import error: $e');
      }
      if (mounted) {
        showDndErrorSnackBar(context, loc.importbad);
      }
    }
  }

  Widget _previewCountRow(String label, int value, Color color, DndPalette p) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                color: p.textSecondary,
              ),
            ),
          ),
          Text(
            '$value',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showImportPreview(
    WikiImportPlan plan, {
    String? fileName,
    int fileSize = 0,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    _previewReplaceAll = false;
    return showModalBottomSheet<bool>(
      context: context,
      sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
      isScrollControlled: true,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(DndRadius.xl)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) => _buildImportPreviewSheet(
            plan,
            loc,
            p,
            sheetContext,
            (value) => setSheetState(() {
              _previewReplaceAll = value;
            }),
            fileName: fileName,
            fileSize: fileSize,
          ),
        );
      },
    );
  }

  bool _previewReplaceAll = false;

  Widget _buildImportPreviewSheet(
    WikiImportPlan plan,
    AppLocalizations loc,
    DndPalette p,
    BuildContext sheetContext,
    ValueChanged<bool> onModeChanged, {
    String? fileName,
    int fileSize = 0,
  }) {
    final replaceAll = _previewReplaceAll;
    final counts = plan.countsFor(replaceAll: replaceAll);
    final categoryLabel = {
      for (final category in WikiCategory.values)
        category.name: category.label(loc),
    };
    Widget sourceChip(WikiImportDetectedSource source) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(DndRadius.pill),
          border: Border.all(color: p.border),
        ),
        child: Text(
          [
            source.label.isEmpty ? source.sourceKey : source.label,
            if (source.edition.isNotEmpty) source.edition,
            '${source.count}',
          ].join(' · '),
          style: DndTypography.caption.copyWith(color: p.textSecondary),
        ),
      );
    }

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Cinzel',
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      loc.wikiImportPreviewTitle,
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: p.textSecondary),
                    onPressed: () => Navigator.of(sheetContext).pop(null),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.divider),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (fileName != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        loc.wikiImportFileInfo(
                          fileName,
                          _formatFileSize(fileSize),
                          plan.incomingTotal,
                        ),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: Text(loc.wikiImportMerge),
                          selected: !replaceAll,
                          onSelected: (_) {
                            onModeChanged(false);
                          },
                        ),
                        ChoiceChip(
                          label: Text(loc.wikiImportReplaceAll),
                          selected: replaceAll,
                          onSelected: (_) {
                            onModeChanged(true);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      replaceAll
                          ? loc.wikiImportReplaceHint
                          : loc.wikiImportMergeHint,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.35,
                        color: replaceAll ? p.error : p.textSecondary,
                      ),
                    ),
                    sectionTitle(loc.wikiImportPreviewTitle),
                    _previewCountRow(
                      loc.wikiImportNew,
                      counts.added,
                      p.health,
                      p,
                    ),
                    _previewCountRow(
                      loc.wikiImportUpdated,
                      counts.updated,
                      p.gold,
                      p,
                    ),
                    _previewCountRow(
                      loc.wikiImportUnchanged,
                      counts.unchanged,
                      p.textSecondary,
                      p,
                    ),
                    if (!replaceAll)
                      _previewCountRow(
                        loc.wikiImportProtected,
                        counts.conflicts,
                        p.error,
                        p,
                      ),
                    if (counts.skipped > 0)
                      _previewCountRow(
                        loc.wikiImportSkipped,
                        counts.skipped,
                        p.textMuted,
                        p,
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final entry in counts.perCategory.entries)
                          if (entry.value > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.surfaceAlt,
                                borderRadius: BorderRadius.circular(
                                  DndRadius.pill,
                                ),
                                border: Border.all(color: p.border),
                              ),
                              child: Text(
                                '${categoryLabel[entry.key] ?? entry.key}: ${entry.value}',
                                style: DndTypography.caption.copyWith(
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                      ],
                    ),
                    if (plan.detectedSources.isNotEmpty) ...[
                      sectionTitle(loc.wikiImportSources),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final source in plan.detectedSources)
                            sourceChip(source),
                        ],
                      ),
                    ],
                    if (plan.additionalSources.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      DndExpansionSection(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        title: Text(
                          '${loc.wikiImportAdditionalSources} (${plan.additionalSources.length})',
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 15,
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
                                for (final source in plan.additionalSources)
                                  sourceChip(source),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ],
                    if (plan.conflicts.isNotEmpty && !replaceAll) ...[
                      const SizedBox(height: 8),
                      DndExpansionSection(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        title: Text(
                          '${loc.wikiImportProtected} (${plan.conflicts.length})',
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        children: [
                          for (final conflict in plan.conflicts.take(100))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.shield_outlined,
                                    size: 16,
                                    color: p.error,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${conflict.name} · ${conflict.category}'
                                      '${conflict.incomingLabel.isEmpty ? '' : ' (${conflict.incomingLabel})'}',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (plan.conflicts.length > 100)
                            Text(
                              '… +${plan.conflicts.length - 100}',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (plan.warnings.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      DndExpansionSection(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        title: Text(
                          '${loc.wikiImportWarnings} (${plan.warnings.length})',
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        children: [
                          for (final warning in plan.warnings.take(100))
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  warning,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: p.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          if (plan.warnings.length > 100)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '… +${plan.warnings.length - 100}',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: p.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(null),
                    child: Text(loc.wikiImportCancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed:
                        counts.added +
                                counts.updated +
                                counts.unchanged +
                                counts.conflicts ==
                            0
                        ? null
                        : () => Navigator.of(sheetContext).pop(replaceAll),
                    child: Text(loc.wikiImportApply),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes <= 0) return '?';
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  Future<void> exportXml() async {
    final loc = AppLocalizations.of(context)!;
    try {
      final exported = await widget.wikiParser.exportXml(
        dialogTitle: loc.wikiSaveDialogTitle,
      );
      if (!mounted) return;
      if (exported) {
        showDndSnackBar(context, loc.exportgood);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Export error: $e');
      }
      if (mounted) {
        showDndErrorSnackBar(context, loc.exportbad);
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
            popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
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
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: entries.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final saved = entries[index];
              return WikiSavedEntryCard(
                category: saved.category,
                entry: saved.entry,
                versionCount: saved.versionCount,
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
            padding: DndInsets.scrollPadding(
              context,
              const EdgeInsets.fromLTRB(16, 18, 16, 96),
              clearFloatingActionButton: !widget.importFeat,
            ),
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
