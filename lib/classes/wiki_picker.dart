import 'package:flutter/foundation.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_provenance.dart';

/// How a wiki picker returns entries to its caller.
enum WikiPickerMode { single, multi }

/// Stable selection identity for wiki picker entries.
///
/// Uses the persisted entry id when available, otherwise provenance metadata
/// (source/edition/page) so same-name entries from different editions remain
/// independently selectable.
String wikiPickerEntryKey(dynamic entry) {
  final category =
      wikiCategoryOfEntry(entry)?.name ?? entry.runtimeType.toString();
  final base = '$category|${normalizeWikiName(wikiEntryName(entry))}';
  final id = wikiEntryId(entry);
  if (id != null) return '$base|id:$id';
  final meta = wikiEntryMeta(entry);
  if (meta == null) return '$base|meta:none';
  final identity = (meta.identityKey ?? '').trim();
  return '$base|identity:$identity'
      '|source:${meta.sourceKey}'
      '|edition:${meta.edition.trim()}'
      '|name:${meta.sourceName.trim()}'
      '|page:${meta.page.trim()}';
}

/// Selection state and mode shared by the picker page, rows and detail pages.
class WikiPickerSession extends ChangeNotifier {
  final WikiPickerMode mode;
  final WikiCategory? category;
  final bool Function(dynamic entry)? entryFilter;
  final int? minSelection;
  final int? maxSelection;
  final Map<String, dynamic> _selected = <String, dynamic>{};

  WikiPickerSession({
    required this.mode,
    this.category,
    this.entryFilter,
    this.minSelection,
    this.maxSelection,
    Iterable<dynamic> initialSelection = const [],
  }) {
    for (final entry in initialSelection) {
      if (!acceptsEntry(entry)) continue;
      _selected[wikiPickerEntryKey(entry)] = entry;
    }
  }

  bool acceptsEntry(dynamic entry) {
    if (category != null && wikiCategoryOfEntry(entry) != category) {
      return false;
    }
    if (entryFilter != null && !entryFilter!(entry)) return false;
    return true;
  }

  bool isSelected(dynamic entry) =>
      _selected.containsKey(wikiPickerEntryKey(entry));

  List<dynamic> get selectedEntries =>
      List<dynamic>.unmodifiable(_selected.values);

  int get selectedCount => _selected.length;

  bool get canSelectMore =>
      maxSelection == null || selectedCount < maxSelection!;

  bool get canConfirm {
    if (mode != WikiPickerMode.multi) return selectedCount > 0;
    if (selectedCount == 0) return false;
    final min = minSelection ?? 1;
    if (selectedCount < min) return false;
    if (maxSelection != null && selectedCount > maxSelection!) return false;
    return true;
  }

  /// Returns false when the change would exceed [maxSelection].
  bool setSelected(dynamic entry, bool selected) {
    if (!acceptsEntry(entry)) return false;
    final key = wikiPickerEntryKey(entry);
    final changed = selected
        ? !_selected.containsKey(key)
        : _selected.containsKey(key);
    if (!changed) return true;
    if (selected) {
      if (!canSelectMore) return false;
      if (wikiEntryCanGroup(entry)) {
        final category = wikiCategoryOfEntry(entry);
        final normalized = normalizeWikiName(wikiEntryName(entry));
        _selected.removeWhere((_, other) {
          if (!wikiEntryCanGroup(other)) return false;
          if (wikiCategoryOfEntry(other) != category) return false;
          return normalizeWikiName(wikiEntryName(other)) == normalized;
        });
      }
      _selected[key] = entry;
    } else {
      _selected.remove(key);
    }
    notifyListeners();
    return true;
  }

  void toggle(dynamic entry) {
    setSelected(entry, !isSelected(entry));
  }

  void clear() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }
}
