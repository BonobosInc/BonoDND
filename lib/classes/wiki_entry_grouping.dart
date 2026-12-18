import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';

/// User preference for choosing a representative when multiple versions of the
/// same catalog entry exist across rules editions.
enum WikiDuplicateEditionPreference {
  off('', null),
  prefer2014('2014', '2014'),
  prefer2024('2024', '2024');

  const WikiDuplicateEditionPreference(this.id, this.edition);

  final String id;
  final String? edition;

  static WikiDuplicateEditionPreference fromId(String? raw) {
    final value = raw?.trim();
    for (final preference in values) {
      if (preference.id == value) return preference;
    }
    return off;
  }
}

class WikiEntryGroup {
  const WikiEntryGroup({
    required this.category,
    required this.key,
    required this.entries,
    required this.representative,
    required this.groupable,
  });

  final WikiCategory category;
  final String key;
  final List<dynamic> entries;
  final dynamic representative;
  final bool groupable;

  int get versionCount => entries.length;
}

/// User-created and modified entries never join a same-name version group.
bool wikiEntryCanGroup(dynamic entry) {
  final meta = wikiEntryMeta(entry);
  if (meta == null) return true;
  return !meta.isUser && !meta.modified;
}

String _normalizedSourceKey(WikiEntryMeta meta) =>
    meta.primary.sourceKey.trim().toLowerCase();

int _editionScore(WikiEntryMeta meta) {
  final parsed = int.tryParse(meta.edition.trim());
  return parsed ?? 0;
}

int _compareVersionQuality(
  dynamic a,
  dynamic b, {
  required WikiDuplicateEditionPreference preference,
  String? sourceFilter,
  required Set<String> siblingPrimarySources,
}) {
  final metaA = wikiEntryMetaOrDefault(a);
  final metaB = wikiEntryMetaOrDefault(b);

  if (sourceFilter != null) {
    final filterKey = sourceFilter.trim().toLowerCase();
    final aMatches = _normalizedSourceKey(metaA) == filterKey ? 1 : 0;
    final bMatches = _normalizedSourceKey(metaB) == filterKey ? 1 : 0;
    if (aMatches != bMatches) return aMatches.compareTo(bMatches);
  }

  final preferredEdition = preference.edition;
  if (preferredEdition != null) {
    final aMatches = metaA.edition.trim().toLowerCase() == preferredEdition
        ? 1
        : 0;
    final bMatches = metaB.edition.trim().toLowerCase() == preferredEdition
        ? 1
        : 0;
    if (aMatches != bMatches) return aMatches.compareTo(bMatches);
  }

  bool citesSibling(WikiEntryMeta meta) {
    final ownKey = _normalizedSourceKey(meta);
    return meta.otherSources.any((source) {
      final key = source.sourceKey.trim().toLowerCase();
      return key.isNotEmpty &&
          key != ownKey &&
          siblingPrimarySources.contains(key);
    });
  }

  final aCites = citesSibling(metaA) ? 1 : 0;
  final bCites = citesSibling(metaB) ? 1 : 0;
  if (aCites != bCites) return aCites.compareTo(bCites);

  final aEdition = _editionScore(metaA);
  final bEdition = _editionScore(metaB);
  if (aEdition != bEdition) return aEdition.compareTo(bEdition);

  final aSource = _normalizedSourceKey(metaA);
  final bSource = _normalizedSourceKey(metaB);
  if (aSource != bSource) return bSource.compareTo(aSource);

  final aId = wikiEntryId(a)?.toString() ?? '';
  final bId = wikiEntryId(b)?.toString() ?? '';
  return bId.compareTo(aId);
}

dynamic selectWikiGroupRepresentative(
  List<dynamic> versions, {
  WikiDuplicateEditionPreference preference =
      WikiDuplicateEditionPreference.off,
  String? sourceFilter,
}) {
  if (versions.length <= 1) return versions.isEmpty ? null : versions.first;
  final siblingSources = <String>{
    for (final version in versions)
      _normalizedSourceKey(wikiEntryMetaOrDefault(version)),
  }..removeWhere((key) => key.isEmpty);

  var best = versions.first;
  for (var i = 1; i < versions.length; i++) {
    final candidate = versions[i];
    final comparison = _compareVersionQuality(
      candidate,
      best,
      preference: preference,
      sourceFilter: sourceFilter,
      siblingPrimarySources: siblingSources,
    );
    if (comparison > 0) best = candidate;
  }
  return best;
}

/// Groups filtered entries after applying user-visible filters and search.
/// Non-groupable entries remain individual cards even when names collide.
List<WikiEntryGroup> groupWikiEntries({
  required WikiCategory category,
  required List<dynamic> entries,
  WikiDuplicateEditionPreference preference =
      WikiDuplicateEditionPreference.off,
  String? sourceFilter,
}) {
  final builders = <_GroupBuilder>[];
  final byName = <String, _GroupBuilder>{};

  for (final entry in entries) {
    if (!wikiEntryCanGroup(entry)) {
      builders.add(
        _GroupBuilder(
          key:
              'single:${category.name}:${wikiEntryId(entry) ?? identityHashCode(entry)}',
          groupable: false,
          entry: entry,
        ),
      );
      continue;
    }
    final normalizedName = normalizeWikiName(wikiEntryName(entry));
    final key = 'group:${category.name}:$normalizedName';
    final existing = byName[key];
    if (existing != null) {
      existing.entries.add(entry);
    } else {
      final builder = _GroupBuilder(key: key, groupable: true, entry: entry);
      byName[key] = builder;
      builders.add(builder);
    }
  }

  return [
    for (final builder in builders)
      WikiEntryGroup(
        category: category,
        key: builder.key,
        entries: List.unmodifiable(builder.entries),
        representative: builder.groupable
            ? selectWikiGroupRepresentative(
                builder.entries,
                preference: preference,
                sourceFilter: sourceFilter,
              )
            : builder.entries.first,
        groupable: builder.groupable,
      ),
  ];
}

int wikiGroupedEntryCount({
  required WikiCategory category,
  required List<dynamic> entries,
}) {
  return groupWikiEntries(category: category, entries: entries).length;
}

/// Returns all eligible same-name siblings for the detail version chooser.
/// Custom/modified entries are isolated and return only themselves.
List<dynamic> wikiVersionCandidates({
  required WikiCategory category,
  required List<dynamic> allEntries,
  required dynamic currentEntry,
}) {
  if (!wikiEntryCanGroup(currentEntry)) return [currentEntry];
  final normalizedName = normalizeWikiName(wikiEntryName(currentEntry));
  final candidates = allEntries
      .where(
        (entry) =>
            wikiEntryCanGroup(entry) &&
            normalizeWikiName(wikiEntryName(entry)) == normalizedName,
      )
      .toList();
  final hasCurrent = candidates.any(
    (entry) =>
        identical(entry, currentEntry) ||
        (wikiEntryId(entry) != null &&
            wikiEntryId(entry) == wikiEntryId(currentEntry)),
  );
  if (!hasCurrent) candidates.add(currentEntry);
  return candidates;
}

List<dynamic> sortWikiVersionCandidates(
  List<dynamic> candidates, {
  WikiDuplicateEditionPreference preference =
      WikiDuplicateEditionPreference.off,
  String? sourceFilter,
}) {
  if (candidates.length <= 1) return List<dynamic>.of(candidates);
  final siblingSources = <String>{
    for (final candidate in candidates)
      _normalizedSourceKey(wikiEntryMetaOrDefault(candidate)),
  }..removeWhere((key) => key.isEmpty);
  final indexed = [
    for (var i = 0; i < candidates.length; i++)
      _IndexedVersion(i, candidates[i]),
  ];
  indexed.sort((a, b) {
    final quality = _compareVersionQuality(
      b.entry,
      a.entry,
      preference: preference,
      sourceFilter: sourceFilter,
      siblingPrimarySources: siblingSources,
    );
    if (quality != 0) return quality;
    return a.index.compareTo(b.index);
  });
  return [for (final item in indexed) item.entry];
}

/// Returns the eligible versions represented by a grouped search hit.
List<dynamic> wikiSearchGroupEntries(
  List<WikiSearchHit> sourceHits,
  WikiSearchHit representative,
) {
  if (!wikiEntryCanGroup(representative.entry)) {
    return [representative.entry];
  }
  final normalizedName = normalizeWikiName(wikiEntryName(representative.entry));
  final entries = <dynamic>[];
  final seen = <String>{};
  for (final hit in sourceHits) {
    if (hit.category != representative.category ||
        !wikiEntryCanGroup(hit.entry) ||
        normalizeWikiName(wikiEntryName(hit.entry)) != normalizedName) {
      continue;
    }
    final identity =
        wikiEntryId(hit.entry)?.toString() ??
        identityHashCode(hit.entry).toString();
    if (seen.add(identity)) entries.add(hit.entry);
  }
  if (entries.isEmpty) entries.add(representative.entry);
  return entries;
}

/// Groups search hits while preserving hit/group order and choosing the same
/// representative as category browsing. The snippet comes from the chosen hit.
List<WikiSearchHit> groupWikiSearchHits(
  List<WikiSearchHit> hits, {
  WikiDuplicateEditionPreference preference =
      WikiDuplicateEditionPreference.off,
}) {
  final builders = <_SearchGroupBuilder>[];
  final byKey = <String, _SearchGroupBuilder>{};
  for (final hit in hits) {
    if (!wikiEntryCanGroup(hit.entry)) {
      builders.add(
        _SearchGroupBuilder(
          key:
              'single:${hit.category.name}:${wikiEntryId(hit.entry) ?? identityHashCode(hit.entry)}',
          hit: hit,
          groupable: false,
        ),
      );
      continue;
    }
    final key =
        'group:${hit.category.name}:${normalizeWikiName(wikiEntryName(hit.entry))}';
    final existing = byKey[key];
    if (existing != null) {
      existing.hits.add(hit);
    } else {
      final builder = _SearchGroupBuilder(key: key, hit: hit, groupable: true);
      byKey[key] = builder;
      builders.add(builder);
    }
  }

  return [
    for (final builder in builders)
      if (!builder.groupable || builder.hits.length == 1)
        builder.hits.first
      else
        () {
          final entries = [for (final hit in builder.hits) hit.entry];
          final representative = selectWikiGroupRepresentative(
            entries,
            preference: preference,
          );
          final hit = builder.hits.firstWhere(
            (candidate) =>
                identical(candidate.entry, representative) ||
                (wikiEntryId(candidate.entry) != null &&
                    wikiEntryId(candidate.entry) ==
                        wikiEntryId(representative)),
            orElse: () => builder.hits.first,
          );
          return WikiSearchHit(
            category: hit.category,
            entry: hit.entry,
            name: hit.name,
            snippet: hit.snippet,
            titleMatch: builder.hits.any((candidate) => candidate.titleMatch),
          );
        }(),
  ];
}

class _GroupBuilder {
  _GroupBuilder({
    required this.key,
    required this.groupable,
    required dynamic entry,
  }) : entries = [entry];

  final String key;
  final bool groupable;
  final List<dynamic> entries;
}

class _SearchGroupBuilder {
  _SearchGroupBuilder({
    required this.key,
    required WikiSearchHit hit,
    required this.groupable,
  }) : hits = [hit];

  final String key;
  final bool groupable;
  final List<WikiSearchHit> hits;
}

class _IndexedVersion {
  const _IndexedVersion(this.index, this.entry);

  final int index;
  final dynamic entry;
}
