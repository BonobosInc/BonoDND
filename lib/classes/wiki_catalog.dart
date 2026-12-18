import 'package:flutter/foundation.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_provenance.dart';

enum WikiCategory {
  classes,
  races,
  backgrounds,
  feats,
  spells,
  creatures,
  items,
}

String wikiEntryName(dynamic entry) {
  if (entry is Nameable) return entry.name;
  if (entry is Creature) return entry.name;
  return '';
}

WikiCategory? wikiCategoryOfEntry(dynamic entry) {
  if (entry is ClassData) return WikiCategory.classes;
  if (entry is RaceData) return WikiCategory.races;
  if (entry is BackgroundData) return WikiCategory.backgrounds;
  if (entry is FeatData) return WikiCategory.feats;
  if (entry is SpellData) return WikiCategory.spells;
  if (entry is Creature) return WikiCategory.creatures;
  if (entry is ItemData) return WikiCategory.items;
  return null;
}

String wikiEntryText(dynamic entry) {
  if (entry is ClassData) {
    return [
      entry.name,
      entry.hd,
      entry.proficiency,
      entry.spellAbility,
      for (final level in entry.autolevels)
        for (final feature in level.features ?? const <FeatureData>[])
          '${feature.name} ${feature.description}',
    ].join(' ');
  }
  if (entry is RaceData) {
    return [
      entry.name,
      entry.ability,
      entry.proficiency,
      for (final trait in entry.traits) '${trait.name} ${trait.description}',
    ].join(' ');
  }
  if (entry is BackgroundData) {
    return [
      entry.name,
      entry.proficiency,
      for (final trait in entry.traits) '${trait.name} ${trait.description}',
    ].join(' ');
  }
  if (entry is FeatData) {
    return [entry.name, entry.prerequisite ?? '', entry.text].join(' ');
  }
  if (entry is SpellData) {
    return [
      entry.name,
      entry.level,
      entry.school,
      entry.classes.join(' '),
      entry.text,
    ].join(' ');
  }
  if (entry is Creature) {
    return [
      entry.name,
      entry.type,
      entry.size,
      entry.alignment,
      entry.languages,
      for (final trait in entry.traits) '${trait.name} ${trait.description}',
      for (final action in entry.actions)
        '${action.name} ${action.description}',
      for (final legendary in entry.legendaryActions)
        '${legendary.name} ${legendary.description}',
    ].join(' ');
  }
  if (entry is ItemData) {
    return [entry.name, entry.type, entry.text].join(' ');
  }
  return '';
}

bool wikiEntryMatchesProvenance(
  dynamic entry, {
  Set<String>? editions,
  String? sourceKey,
}) {
  final meta = wikiEntryMeta(entry) ?? WikiEntryMeta.legacy();
  if (sourceKey != null) {
    final key = sourceKey.trim();
    if (key.isEmpty) {
      if (meta.allSources.isNotEmpty) return false;
    } else if (!meta.hasSourceKey(key)) {
      return false;
    }
  }
  if (editions != null && editions.isNotEmpty) {
    if (editions.contains('')) {
      final hasKnown = meta.allSources.any(
        (source) => source.edition.trim().isNotEmpty,
      );
      if (!hasKnown) return true;
    }
    for (final source in meta.allSources) {
      if (editions.contains(source.edition.trim())) return true;
    }
    return false;
  }
  return true;
}

class WikiSearchHit {
  final WikiCategory category;
  final dynamic entry;
  final String name;
  final String snippet;
  final bool titleMatch;

  const WikiSearchHit({
    required this.category,
    required this.entry,
    required this.name,
    required this.snippet,
    required this.titleMatch,
  });
}

class _IndexedEntry {
  final WikiCategory category;
  final dynamic entry;
  final String nameLower;
  final String textLower;
  final String snippet;

  const _IndexedEntry({
    required this.category,
    required this.entry,
    required this.nameLower,
    required this.textLower,
    required this.snippet,
  });
}

/// In-memory cache and search facade over the persisted wiki data.
class WikiCatalog extends ChangeNotifier {
  final WikiParser parser;
  final Map<WikiCategory, Future<List<dynamic>>> _entryFutures = {};
  Map<WikiCategory, int>? _counts;
  Future<Map<WikiCategory, int>>? _countsFuture;
  List<_IndexedEntry>? _searchIndex;

  WikiCatalog(this.parser);

  Future<Map<WikiCategory, int>> counts({bool refresh = false}) {
    if (_counts != null && !refresh) {
      return Future.value(Map.unmodifiable(_counts!));
    }
    if (_countsFuture != null && !refresh) return _countsFuture!;
    final future = _loadCounts();
    _countsFuture = future;
    return future;
  }

  Future<Map<WikiCategory, int>> _loadCounts() async {
    try {
      final raw = await parser.getEntityCounts();
      final mapped = <WikiCategory, int>{};
      for (final category in WikiCategory.values) {
        try {
          final entries = await this.entries(category);
          mapped[category] = wikiGroupedEntryCount(
            category: category,
            entries: entries,
          );
        } catch (_) {
          mapped[category] = raw[category.name] ?? 0;
        }
      }
      _counts = mapped;
      return Map<WikiCategory, int>.unmodifiable(mapped);
    } catch (_) {
      _countsFuture = null;
      rethrow;
    }
  }

  Future<List<dynamic>> entries(WikiCategory category) {
    return _entryFutures.putIfAbsent(category, () {
      switch (category) {
        case WikiCategory.classes:
          return parser.classes;
        case WikiCategory.races:
          return parser.races;
        case WikiCategory.backgrounds:
          return parser.backgrounds;
        case WikiCategory.feats:
          return parser.feats;
        case WikiCategory.spells:
          return parser.spells;
        case WikiCategory.creatures:
          return parser.creatures;
        case WikiCategory.items:
          return parser.items;
      }
    });
  }

  Future<dynamic> findByRef(WikiCategory category, String name) async {
    final target = name.trim().toLowerCase();
    final list = await entries(category);
    for (final entry in list) {
      if (wikiEntryName(entry).trim().toLowerCase() == target) return entry;
    }
    return null;
  }

  Future<List<dynamic>> findAllByName(
    WikiCategory category,
    String name,
  ) async {
    final target = normalizeWikiName(name);
    final list = await entries(category);
    return list
        .where((entry) => normalizeWikiName(wikiEntryName(entry)) == target)
        .toList();
  }

  Future<List<dynamic>> allEntries() async {
    final futures = <Future<List<dynamic>>>[
      for (final category in WikiCategory.values) entries(category),
    ];
    final results = await Future.wait(futures);
    return [for (final list in results) ...list];
  }

  Future<void> _ensureSearchIndex() async {
    if (_searchIndex != null) return;
    final futures = <Future<List<dynamic>>>[
      for (final category in WikiCategory.values) entries(category),
    ];
    final results = await Future.wait(futures);
    final indexedEntries = <_IndexedEntry>[];
    for (var i = 0; i < WikiCategory.values.length; i++) {
      final category = WikiCategory.values[i];
      for (final item in results[i]) {
        final name = wikiEntryName(item);
        final text = wikiEntryText(item);
        indexedEntries.add(
          _IndexedEntry(
            category: category,
            entry: item,
            nameLower: name.toLowerCase(),
            textLower: text.toLowerCase(),
            snippet: _snippetFor(item),
          ),
        );
      }
    }
    _searchIndex = indexedEntries;
  }

  static String _snippetFor(dynamic entry) {
    if (entry is SpellData) {
      final intro = entry.classes.isEmpty
          ? ''
          : '${entry.classes.join(', ')} · ';
      return '$intro${entry.text}';
    }
    if (entry is Creature) {
      return '${entry.type} · CR ${entry.cr} · ${entry.size}';
    }
    if (entry is ItemData) return '${entry.type} · ${entry.weight} lb';
    if (entry is FeatData) return entry.prerequisite ?? entry.text;
    if (entry is RaceData) return entry.ability;
    if (entry is BackgroundData) return entry.proficiency;
    if (entry is ClassData) return 'd${entry.hd} · ${entry.proficiency}';
    return '';
  }

  Future<List<WikiSearchHit>> search(
    String query, {
    Set<WikiCategory>? categories,
    Set<String>? editions,
    String? sourceKey,
  }) async {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return const [];
    await _ensureSearchIndex();
    final allowed = categories ?? WikiCategory.values.toSet();
    final hits = <WikiSearchHit>[];
    for (final indexed in _searchIndex!) {
      if (!allowed.contains(indexed.category)) continue;
      if (!wikiEntryMatchesProvenance(
        indexed.entry,
        editions: editions,
        sourceKey: sourceKey,
      )) {
        continue;
      }
      final titleMatch = indexed.nameLower.contains(normalized);
      if (!titleMatch && !indexed.textLower.contains(normalized)) continue;
      hits.add(
        WikiSearchHit(
          category: indexed.category,
          entry: indexed.entry,
          name: wikiEntryName(indexed.entry),
          snippet: indexed.snippet,
          titleMatch: titleMatch,
        ),
      );
    }
    hits.sort((a, b) {
      if (a.titleMatch != b.titleMatch) return a.titleMatch ? -1 : 1;
      final nameCompare = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (nameCompare != 0) return nameCompare;
      return a.category.index.compareTo(b.category.index);
    });
    return hits;
  }

  void invalidate() {
    _entryFutures.clear();
    _counts = null;
    _countsFuture = null;
    _searchIndex = null;
    notifyListeners();
  }
}
