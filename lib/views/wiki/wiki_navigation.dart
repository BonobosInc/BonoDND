import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/views/wiki/background_view.dart';
import 'package:dnd/views/wiki/classes_view.dart';
import 'package:dnd/views/wiki/creatures_view.dart';
import 'package:dnd/views/wiki/feat_view.dart';
import 'package:dnd/views/wiki/items_view.dart';
import 'package:dnd/views/wiki/races_view.dart';
import 'package:dnd/views/wiki/spellwiki_view.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class WikiEntryCallbacks {
  final bool importFeat;
  final WikiCatalog? catalog;
  final WikiPickerSession? picker;
  final Future<dynamic> Function(dynamic entry)? onEdit;
  final Future<bool> Function(WikiCategory category, dynamic entry)? onDelete;

  const WikiEntryCallbacks({
    this.importFeat = false,
    this.catalog,
    this.picker,
    this.onEdit,
    this.onDelete,
  });

  WikiEntryCallbacks withoutPicker() {
    return WikiEntryCallbacks(
      importFeat: importFeat,
      catalog: catalog,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

Widget _buildDetailBody(dynamic entry, WikiEntryCallbacks callbacks) {
  if (entry is ClassData) {
    return ClassDetailPage(
      classData: entry,
      importFeat: callbacks.importFeat,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.classes, entry),
    );
  }
  if (entry is RaceData) {
    return RaceDetailPage(
      raceData: entry,
      importFeat: callbacks.importFeat,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.races, entry),
    );
  }
  if (entry is BackgroundData) {
    return BackgroundDetailPage(
      backgroundData: entry,
      importFeat: callbacks.importFeat,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.backgrounds, entry),
    );
  }
  if (entry is FeatData) {
    return FeatDetailPage(
      featData: entry,
      importFeat: callbacks.importFeat,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.feats, entry),
    );
  }
  if (entry is SpellData) {
    return SpellDetailPage(
      spellData: entry,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.spells, entry),
    );
  }
  if (entry is ItemData) {
    return ItemDetailPage(
      item: entry,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (value) => callbacks.onDelete!(WikiCategory.items, entry),
    );
  }
  if (entry is Creature) {
    return CreatureDetailPage(
      creature: entry,
      importCreature: callbacks.importFeat,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.creatures, entry),
    );
  }
  return const SizedBox.shrink();
}

class _WikiDetailHost extends StatefulWidget {
  final WikiCategory category;
  final dynamic entry;
  final WikiEntryCallbacks callbacks;
  final WikiUserState? userState;

  const _WikiDetailHost({
    required this.category,
    required this.entry,
    required this.callbacks,
    required this.userState,
  });

  @override
  State<_WikiDetailHost> createState() => _WikiDetailHostState();
}

class _WikiDetailHostState extends State<_WikiDetailHost> {
  late dynamic _entry;

  @override
  void initState() {
    super.initState();
    _entry = widget.entry;
  }

  @override
  void didUpdateWidget(covariant _WikiDetailHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entry, widget.entry)) {
      _entry = widget.entry;
    }
  }

  void _switchEntry(dynamic targetEntry) {
    if (widget.userState != null && widget.callbacks.picker == null) {
      widget.userState!.recordRecent(widget.category, targetEntry);
    }
    setState(() => _entry = targetEntry);
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final entry = _entry;
    final callbacks = widget.callbacks;
    final userState = widget.userState;
    return WikiDetailScope(
      category: category,
      entry: entry,
      catalog: callbacks.catalog,
      userState: userState,
      picker: callbacks.picker,
      onOpenEntry: (targetCategory, targetEntry) {
        final picker = callbacks.picker;
        final effectiveCallbacks =
            picker != null && targetCategory != picker.category
            ? callbacks.withoutPicker()
            : callbacks;
        openWikiEntry(
          context,
          category: targetCategory,
          entry: targetEntry,
          callbacks: effectiveCallbacks,
          userState: picker == null ? userState : null,
        );
      },
      onSwitchEntry: _switchEntry,
      child: _buildDetailBody(entry, callbacks),
    );
  }
}

Widget buildWikiDetailPage(
  dynamic entry, {
  required WikiEntryCallbacks callbacks,
  WikiCategory? category,
  WikiUserState? userState,
}) {
  final resolvedCategory = category ?? wikiCategoryOfEntry(entry);
  if (resolvedCategory == null) return const SizedBox.shrink();
  return _WikiDetailHost(
    category: resolvedCategory,
    entry: entry,
    callbacks: callbacks,
    userState: userState,
  );
}

Future<dynamic> openWikiEntry(
  BuildContext context, {
  required WikiCategory category,
  required dynamic entry,
  required WikiEntryCallbacks callbacks,
  WikiUserState? userState,
}) async {
  await userState?.recordRecent(category, entry);
  if (!context.mounted) return null;
  return DndNavigator.push<dynamic>(
    context,
    (_) => buildWikiDetailPage(
      entry,
      callbacks: callbacks,
      category: category,
      userState: userState,
    ),
  );
}
