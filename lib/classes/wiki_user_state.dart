import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_provenance.dart';

@immutable
class WikiSavedRef {
  final WikiCategory category;
  final String name;
  final int timestamp;

  /// `null` marks a legacy name-only reference that should be expanded against
  /// the catalog. Empty string means an explicitly unspecified/custom source.
  final String? sourceKey;

  const WikiSavedRef({
    required this.category,
    required this.name,
    this.timestamp = 0,
    this.sourceKey,
  });

  String get key =>
      '${category.name}:${normalizeWikiName(name)}:${sourceKey ?? '*'}';

  bool matchesName(WikiCategory otherCategory, String otherName) {
    return category == otherCategory &&
        normalizeWikiName(name) == normalizeWikiName(otherName);
  }

  bool matchesEntry(WikiCategory otherCategory, dynamic entry) {
    final otherName = entry is String ? entry : wikiEntryName(entry);
    if (!matchesName(otherCategory, otherName)) return false;
    if (sourceKey == null) return true;
    if (entry is String) return sourceKey == '';
    final meta = wikiEntryMetaOrDefault(entry);
    return meta.sourceKey == sourceKey;
  }

  Map<String, dynamic> toJson() => {
    'category': category.name,
    'name': name,
    'timestamp': timestamp,
    if (sourceKey != null) 'sourceKey': sourceKey,
  };

  static WikiSavedRef? fromJson(dynamic value) {
    if (value is! Map) return null;
    final categoryName = value['category']?.toString();
    final name = value['name']?.toString();
    if (categoryName == null || name == null || name.trim().isEmpty) {
      return null;
    }
    WikiCategory? category;
    for (final candidate in WikiCategory.values) {
      if (candidate.name == categoryName) {
        category = candidate;
        break;
      }
    }
    if (category == null) return null;
    final rawSource = value['sourceKey'];
    return WikiSavedRef(
      category: category,
      name: name,
      timestamp: (value['timestamp'] as num?)?.toInt() ?? 0,
      sourceKey: rawSource?.toString(),
    );
  }
}

/// Global persisted favorites and recently viewed entries for the Compendium.
class WikiUserState extends ChangeNotifier {
  static const String _recentsKey = 'wiki_recent_entries';
  static const String _favoritesKey = 'wiki_favorite_entries';
  static const String _duplicateEditionPreferenceKey =
      'wiki_duplicate_edition_preference';
  static const int maxRecents = 8;

  List<WikiSavedRef> _recents = [];
  List<WikiSavedRef> _favorites = [];
  WikiDuplicateEditionPreference _duplicateEditionPreference =
      WikiDuplicateEditionPreference.off;
  bool _loaded = false;
  Future<void>? _loading;

  List<WikiSavedRef> get recents => List.unmodifiable(_recents);
  List<WikiSavedRef> get favorites => List.unmodifiable(_favorites);
  WikiDuplicateEditionPreference get duplicateEditionPreference =>
      _duplicateEditionPreference;
  bool get isLoaded => _loaded;

  Future<void> load() {
    if (_loaded) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _recents = _decode(prefs.getString(_recentsKey));
      _favorites = _decode(prefs.getString(_favoritesKey));
      _duplicateEditionPreference = WikiDuplicateEditionPreference.fromId(
        prefs.getString(_duplicateEditionPreferenceKey),
      );
    } catch (_) {
      _recents = [];
      _favorites = [];
      _duplicateEditionPreference = WikiDuplicateEditionPreference.off;
    }
    _loaded = true;
    _loading = null;
    notifyListeners();
  }

  List<WikiSavedRef> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .map(WikiSavedRef.fromJson)
          .whereType<WikiSavedRef>()
          .toList();
    } catch (_) {
      return [];
    }
  }

  bool isFavorite(WikiCategory category, dynamic entry) {
    final name = entry is String ? entry : wikiEntryName(entry);
    if (entry is String) {
      final targetName = normalizeWikiName(name);
      return _favorites.any(
        (ref) =>
            ref.category == category &&
            normalizeWikiName(ref.name) == targetName,
      );
    }
    return _favorites.any((ref) => ref.matchesEntry(category, entry));
  }

  Future<void> recordRecent(WikiCategory category, dynamic entry) async {
    final name = entry is String ? entry : wikiEntryName(entry);
    if (name.trim().isEmpty) return;
    await load();
    final sourceKey = entry is String
        ? null
        : wikiEntryMetaOrDefault(entry).sourceKey;
    final ref = WikiSavedRef(
      category: category,
      name: name,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      sourceKey: sourceKey,
    );
    _recents.removeWhere(
      (item) =>
          item.category == ref.category &&
          normalizeWikiName(item.name) == normalizeWikiName(ref.name) &&
          (item.sourceKey == ref.sourceKey ||
              (item.sourceKey == null && ref.sourceKey == null)),
    );
    _recents.insert(0, ref);
    if (_recents.length > maxRecents) {
      _recents = _recents.take(maxRecents).toList();
    }
    await _persist();
    notifyListeners();
  }

  Future<void> toggleFavorite(WikiCategory category, dynamic entry) async {
    final name = entry is String ? entry : wikiEntryName(entry);
    if (name.trim().isEmpty) return;
    await load();
    final sourceKey = entry is String
        ? null
        : wikiEntryMetaOrDefault(entry).sourceKey;
    final ref = WikiSavedRef(
      category: category,
      name: name,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      sourceKey: sourceKey,
    );
    if (_favorites.any((item) => item.matchesEntry(category, entry))) {
      _favorites.removeWhere((item) => item.matchesEntry(category, entry));
    } else {
      _favorites.insert(0, ref);
    }
    await _persist();
    notifyListeners();
  }

  bool isFavoriteGroup(WikiCategory category, Iterable<dynamic> entries) {
    final groupEntries = entries.toList();
    if (groupEntries.isEmpty) return false;
    final first = groupEntries.first;
    if (wikiEntryCanGroup(first)) {
      return isFavorite(category, wikiEntryName(first));
    }
    return groupEntries.any((entry) => isFavorite(category, entry));
  }

  Future<void> toggleFavoriteGroup(
    WikiCategory category,
    Iterable<dynamic> entries, {
    required dynamic representative,
  }) async {
    final groupEntries = entries.toList();
    if (groupEntries.isEmpty) return;
    await load();
    final firstName = wikiEntryName(groupEntries.first);
    final nameLevel = wikiEntryCanGroup(groupEntries.first);
    bool matchesGroup(WikiSavedRef item) {
      if (nameLevel) return item.matchesName(category, firstName);
      return groupEntries.any((entry) => item.matchesEntry(category, entry));
    }

    final hasSavedVariant = _favorites.any(matchesGroup);
    if (hasSavedVariant) {
      _favorites.removeWhere(matchesGroup);
    } else {
      final name = wikiEntryName(representative);
      if (name.trim().isEmpty) return;
      final meta = wikiEntryMetaOrDefault(representative);
      _favorites.insert(
        0,
        WikiSavedRef(
          category: category,
          name: name,
          timestamp: DateTime.now().millisecondsSinceEpoch,
          sourceKey: meta.sourceKey,
        ),
      );
    }
    await _persist();
    notifyListeners();
  }

  Future<void> setDuplicateEditionPreference(
    WikiDuplicateEditionPreference value,
  ) async {
    await load();
    if (_duplicateEditionPreference == value) return;
    _duplicateEditionPreference = value;
    await _persist();
    notifyListeners();
  }

  /// Migrates legacy name-only references to identity-aware refs and optionally
  /// prunes entries that no longer exist in the catalog.
  Future<void> reconcileWithCatalog(
    WikiCatalog catalog, {
    bool pruneMissing = false,
  }) async {
    await load();
    final hasLegacy =
        _recents.any((ref) => ref.sourceKey == null) ||
        _favorites.any((ref) => ref.sourceKey == null);
    if (!hasLegacy && !pruneMissing) return;

    Future<List<WikiSavedRef>> reconcile(List<WikiSavedRef> refs) async {
      final result = <WikiSavedRef>[];
      final seen = <String>{};
      for (final ref in refs) {
        final matches = await catalog.findAllByName(ref.category, ref.name);
        if (ref.sourceKey == null) {
          // Legacy name-only ref: expand to every matching entry (one per
          // duplicate edition/source).
          for (final entry in matches) {
            final meta = wikiEntryMetaOrDefault(entry);
            final expanded = WikiSavedRef(
              category: ref.category,
              name: wikiEntryName(entry),
              timestamp: ref.timestamp,
              sourceKey: meta.sourceKey,
            );
            if (seen.add(expanded.key)) result.add(expanded);
          }
          if (matches.isEmpty && !pruneMissing) {
            if (seen.add(ref.key)) result.add(ref);
          }
        } else {
          final exists = matches.any(
            (entry) => wikiEntryMetaOrDefault(entry).sourceKey == ref.sourceKey,
          );
          if (!exists && pruneMissing) continue;
          if (seen.add(ref.key)) result.add(ref);
        }
      }
      return result;
    }

    final newRecents = await reconcile(_recents);
    final newFavorites = await reconcile(_favorites);
    _recents = newRecents.take(maxRecents).toList();
    _favorites = newFavorites;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recentsKey,
        jsonEncode(_recents.map((ref) => ref.toJson()).toList()),
      );
      await prefs.setString(
        _favoritesKey,
        jsonEncode(_favorites.map((ref) => ref.toJson()).toList()),
      );
      await prefs.setString(
        _duplicateEditionPreferenceKey,
        _duplicateEditionPreference.id,
      );
    } catch (_) {
      // Persistence is best-effort; in-memory state still updates.
    }
  }
}
