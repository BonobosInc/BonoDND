import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/views/wiki/background_view.dart';
import 'package:dnd/views/wiki/classes_view.dart';
import 'package:dnd/views/wiki/creatures_view.dart';
import 'package:dnd/views/wiki/feat_view.dart';
import 'package:dnd/views/wiki/items_view.dart';
import 'package:dnd/views/wiki/races_view.dart';
import 'package:dnd/views/wiki/spellwiki_view.dart';

class WikiEntryCallbacks {
  final bool importFeat;
  final void Function(dynamic entry)? onEdit;
  final Future<void> Function(WikiCategory category, String name)? onDelete;

  const WikiEntryCallbacks({
    this.importFeat = false,
    this.onEdit,
    this.onDelete,
  });
}

Widget buildWikiDetailPage(
  dynamic entry, {
  required WikiEntryCallbacks callbacks,
}) {
  if (entry is ClassData) {
    return ClassDetailPage(
      classData: entry,
      importFeat: callbacks.importFeat,
      onEdit: callbacks.onEdit == null
          ? null
          : (value) => callbacks.onEdit!(value),
      onDelete: callbacks.onDelete == null
          ? null
          : (name) => callbacks.onDelete!(WikiCategory.classes, name),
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
          : (name) => callbacks.onDelete!(WikiCategory.races, name),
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
          : (name) => callbacks.onDelete!(WikiCategory.backgrounds, name),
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
          : (name) => callbacks.onDelete!(WikiCategory.feats, name),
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
          : (name) => callbacks.onDelete!(WikiCategory.spells, name),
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
          : (name) => callbacks.onDelete!(WikiCategory.items, name),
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
          : (name) => callbacks.onDelete!(WikiCategory.creatures, name),
    );
  }
  return const SizedBox.shrink();
}

Future<dynamic> openWikiEntry(
  BuildContext context, {
  required WikiCategory category,
  required dynamic entry,
  required WikiEntryCallbacks callbacks,
  WikiUserState? userState,
}) async {
  await userState?.recordRecent(category, wikiEntryName(entry));
  if (!context.mounted) return null;
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => buildWikiDetailPage(entry, callbacks: callbacks),
    ),
  );
}
