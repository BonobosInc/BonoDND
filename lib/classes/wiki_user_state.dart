import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/classes/wiki_catalog.dart';

@immutable
class WikiSavedRef {
  final WikiCategory category;
  final String name;
  final int timestamp;

  const WikiSavedRef({
    required this.category,
    required this.name,
    this.timestamp = 0,
  });

  String get key => '${category.name}:${name.trim().toLowerCase()}';

  Map<String, dynamic> toJson() => {
    'category': category.name,
    'name': name,
    'timestamp': timestamp,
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
    return WikiSavedRef(
      category: category,
      name: name,
      timestamp: (value['timestamp'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Global persisted favorites and recently viewed entries for the Compendium.
class WikiUserState extends ChangeNotifier {
  static const String _recentsKey = 'wiki_recent_entries';
  static const String _favoritesKey = 'wiki_favorite_entries';
  static const int maxRecents = 8;

  List<WikiSavedRef> _recents = [];
  List<WikiSavedRef> _favorites = [];
  bool _loaded = false;
  Future<void>? _loading;

  List<WikiSavedRef> get recents => List.unmodifiable(_recents);
  List<WikiSavedRef> get favorites => List.unmodifiable(_favorites);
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
    } catch (_) {
      _recents = [];
      _favorites = [];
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

  bool isFavorite(WikiCategory category, String name) {
    final target = '${category.name}:${name.trim().toLowerCase()}';
    return _favorites.any((ref) => ref.key == target);
  }

  Future<void> recordRecent(WikiCategory category, String name) async {
    if (name.trim().isEmpty) return;
    await load();
    final key = '${category.name}:${name.trim().toLowerCase()}';
    _recents.removeWhere((ref) => ref.key == key);
    _recents.insert(
      0,
      WikiSavedRef(
        category: category,
        name: name,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (_recents.length > maxRecents) {
      _recents = _recents.take(maxRecents).toList();
    }
    await _persist();
    notifyListeners();
  }

  Future<void> toggleFavorite(WikiCategory category, String name) async {
    if (name.trim().isEmpty) return;
    await load();
    final key = '${category.name}:${name.trim().toLowerCase()}';
    if (_favorites.any((ref) => ref.key == key)) {
      _favorites.removeWhere((ref) => ref.key == key);
    } else {
      _favorites.insert(
        0,
        WikiSavedRef(
          category: category,
          name: name,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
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
    } catch (_) {
      // Persistence is best-effort; in-memory state still updates.
    }
  }
}
