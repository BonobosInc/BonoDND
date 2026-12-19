import 'dart:convert';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';

enum WikiImportStatus { add, update, unchanged, conflict, skipped }

const List<String> wikiImportCategories = [
  'classes',
  'races',
  'backgrounds',
  'feats',
  'spells',
  'creatures',
  'items',
];

String wikiCategoryForDynamic(dynamic entry) {
  if (entry is ClassData) return 'classes';
  if (entry is RaceData) return 'races';
  if (entry is BackgroundData) return 'backgrounds';
  if (entry is FeatData) return 'feats';
  if (entry is SpellData) return 'spells';
  if (entry is Creature) return 'creatures';
  if (entry is ItemData) return 'items';
  return '';
}

String wikiEntryCategoryName(dynamic entry) => wikiCategoryForDynamic(entry);

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

Map<String, dynamic> _entryContentMap(dynamic entry) {
  if (entry is ClassData) {
    return {
      'name': entry.name,
      'hd': entry.hd,
      'proficiency': entry.proficiency,
      'spellAbility': entry.spellAbility,
      'numSkills': entry.numSkills,
      'armor': entry.armor,
      'weapons': entry.weapons,
      'tools': entry.tools,
      'wealth': entry.wealth,
      'autolevels': [
        for (final level in entry.autolevels)
          {
            'level': level.level,
            'slots': level.slots?.slots ?? const <int>[],
            'features': [
              for (final feature in level.features ?? const <FeatureData>[])
                {
                  'name': feature.name,
                  'description': feature.description,
                  'type': feature.type,
                },
            ],
          },
      ],
    };
  }
  if (entry is RaceData) {
    return {
      'name': entry.name,
      'size': entry.size,
      'speed': entry.speed,
      'ability': entry.ability,
      'proficiency': entry.proficiency,
      'spellAbility': entry.spellAbility,
      'traits': [
        for (final trait in entry.traits)
          {'name': trait.name, 'description': trait.description},
      ],
    };
  }
  if (entry is BackgroundData) {
    return {
      'name': entry.name,
      'proficiency': entry.proficiency,
      'traits': [
        for (final trait in entry.traits)
          {'name': trait.name, 'description': trait.description},
      ],
    };
  }
  if (entry is FeatData) {
    return {
      'name': entry.name,
      'prerequisite': entry.prerequisite,
      'text': entry.text,
      'modifier': entry.modifier,
      'proficiency': entry.proficiency,
      'modifiers': [for (final m in entry.modifiers) m.toJson()],
    };
  }
  if (entry is SpellData) {
    return {
      'name': entry.name,
      'classes': entry.classes,
      'level': entry.level,
      'school': entry.school,
      'ritual': entry.ritual,
      'time': entry.time,
      'range': entry.range,
      'components': entry.components,
      'duration': entry.duration,
      'text': entry.text,
      'rolls': entry.rolls,
      'automation': entry.automation,
    };
  }
  if (entry is Creature) {
    return {
      'name': entry.name,
      'size': entry.size,
      'type': entry.type,
      'alignment': entry.alignment,
      'ac': entry.ac,
      'maxHP': entry.maxHP,
      'speed': entry.speed,
      'str': entry.str,
      'dex': entry.dex,
      'con': entry.con,
      'intScore': entry.intScore,
      'wis': entry.wis,
      'cha': entry.cha,
      'saves': entry.saves,
      'skills': entry.skills,
      'resistances': entry.resistances,
      'vulnerabilities': entry.vulnerabilities,
      'immunities': entry.immunities,
      'conditionImmunities': entry.conditionImmunities,
      'senses': entry.senses,
      'passivePerception': entry.passivePerception,
      'languages': entry.languages,
      'cr': entry.cr,
      'acText': entry.acText,
      'hpText': entry.hpText,
      'spells': entry.spells,
      'slots': entry.slots,
      'environment': entry.environment,
      'traits': [
        for (final trait in entry.traits)
          {'name': trait.name, 'description': trait.description},
      ],
      'actions': [
        for (final action in entry.actions)
          {
            'name': action.name,
            'description': action.description,
            'attack': action.attack,
          },
      ],
      'legendary': [
        for (final legendary in entry.legendaryActions)
          {'name': legendary.name, 'description': legendary.description},
      ],
    };
  }
  if (entry is ItemData) {
    return {
      'name': entry.name,
      'type': entry.type,
      'weight': entry.weight,
      'value': entry.value,
      'text': entry.text,
      'magic': entry.magic,
      'detail': entry.detail,
      'dmg1': entry.dmg1,
      'dmg2': entry.dmg2,
      'dmgType': entry.dmgType,
      'property': entry.property,
      'range': entry.range,
      'ac': entry.ac,
      'strength': entry.strength,
      'stealth': entry.stealth,
      'automation': entry.automation,
    };
  }
  return const {};
}

/// Canonical fingerprint including content and provenance (ignoring local ids).
String wikiEntryFingerprint(dynamic entry) {
  final meta = wikiEntryMeta(entry);
  final payload = {
    'content': _entryContentMap(entry),
    'provenance': {
      'source': meta?.source ?? '',
      'sourceName': meta?.sourceName ?? '',
      'edition': meta?.edition ?? '',
      'page': meta?.page ?? '',
      'otherSources': [
        for (final source in meta?.otherSources ?? const <WikiSourceRef>[])
          source.toJson(),
      ],
    },
  };
  return jsonEncode(payload);
}

String _importEntryName(dynamic entry) {
  if (entry is Nameable) return entry.name;
  if (entry is Creature) return entry.name;
  return '';
}

String wikiIncomingIdentityKey(String category, dynamic entry) {
  final meta = wikiEntryMetaOrDefault(entry);
  return wikiIdentityKey(category, _importEntryName(entry), meta.sourceKey);
}

String wikiSafeEntryName(dynamic entry) => _importEntryName(entry);

class WikiImportItem {
  final String category;
  final dynamic entry;
  final WikiImportStatus status;
  final String identityKey;
  final int? existingId;
  final String? reason;

  const WikiImportItem({
    required this.category,
    required this.entry,
    required this.status,
    required this.identityKey,
    this.existingId,
    this.reason,
  });
}

class WikiImportConflict {
  final String category;
  final String name;
  final String incomingLabel;
  final String existingLabel;
  final String reason;

  const WikiImportConflict({
    required this.category,
    required this.name,
    required this.incomingLabel,
    required this.existingLabel,
    required this.reason,
  });

  String get summary =>
      '$category · $name${incomingLabel.isEmpty ? '' : ' ($incomingLabel)'}';
}

class WikiImportDetectedSource {
  final String sourceKey;
  final String label;
  String edition;
  int count;

  WikiImportDetectedSource({
    required this.sourceKey,
    required this.label,
    required this.edition,
    this.count = 0,
  });
}

class WikiImportCounts {
  int added;
  int updated;
  int unchanged;
  int conflicts;
  int skipped;
  final Map<String, int> perCategory;

  WikiImportCounts({
    this.added = 0,
    this.updated = 0,
    this.unchanged = 0,
    this.conflicts = 0,
    this.skipped = 0,
    Map<String, int>? perCategory,
  }) : perCategory = perCategory ?? {};

  int get incomingTotal => added + updated + unchanged + conflicts;

  Map<String, dynamic> toJson() => {
    'added': added,
    'updated': updated,
    'unchanged': unchanged,
    'conflicts': conflicts,
    'skipped': skipped,
    'perCategory': perCategory,
  };

  factory WikiImportCounts.fromJson(Map<String, dynamic> json) {
    final perCategory = <String, int>{};
    final rawPerCategory = json['perCategory'];
    if (rawPerCategory is Map) {
      for (final entry in rawPerCategory.entries) {
        perCategory[entry.key.toString()] = _asInt(entry.value) ?? 0;
      }
    }
    return WikiImportCounts(
      added: _asInt(json['added']) ?? 0,
      updated: _asInt(json['updated']) ?? 0,
      unchanged: _asInt(json['unchanged']) ?? 0,
      conflicts: _asInt(json['conflicts']) ?? 0,
      skipped: _asInt(json['skipped']) ?? 0,
      perCategory: perCategory,
    );
  }
}

class WikiImportPlan {
  final List<WikiImportItem> items;
  final List<String> warnings;
  final List<WikiImportConflict> conflicts;
  final List<WikiImportDetectedSource> detectedSources;

  /// Sources referenced only via `otherSources` reprints/mentions.
  final List<WikiImportDetectedSource> additionalSources;
  final int existingCount;
  final int incomingTotal;
  final Map<String, int> existingPerCategory;

  WikiImportPlan({
    required this.items,
    required this.warnings,
    required this.conflicts,
    required this.detectedSources,
    required this.additionalSources,
    required this.existingCount,
    required this.incomingTotal,
    required this.existingPerCategory,
  });

  WikiImportCounts mergeCounts() {
    final counts = WikiImportCounts(perCategory: {});
    for (final item in items) {
      counts.perCategory[item.category] =
          (counts.perCategory[item.category] ?? 0) + 1;
      switch (item.status) {
        case WikiImportStatus.add:
          counts.added += 1;
          break;
        case WikiImportStatus.update:
          counts.updated += 1;
          break;
        case WikiImportStatus.unchanged:
          counts.unchanged += 1;
          break;
        case WikiImportStatus.conflict:
          counts.conflicts += 1;
          break;
        case WikiImportStatus.skipped:
          counts.skipped += 1;
          break;
      }
    }
    return counts;
  }

  WikiImportCounts replaceCounts() {
    final counts = WikiImportCounts(perCategory: {});
    for (final item in items) {
      if (item.status == WikiImportStatus.skipped) {
        counts.skipped += 1;
        continue;
      }
      counts.added += 1;
      counts.perCategory[item.category] =
          (counts.perCategory[item.category] ?? 0) + 1;
    }
    return counts;
  }

  WikiImportCounts countsFor({required bool replaceAll}) =>
      replaceAll ? replaceCounts() : mergeCounts();
}

Map<String, List<dynamic>> _emptyEntryMap() => {
  for (final category in wikiImportCategories) category: <dynamic>[],
};

/// Compares incoming parsed entries against the current database contents.
WikiImportPlan buildWikiImportPlan({
  required Map<String, List<dynamic>> incoming,
  required Map<String, List<dynamic>> existing,
  required List<String> parseWarnings,
}) {
  final items = <WikiImportItem>[];
  final conflicts = <WikiImportConflict>[];
  final warnings = List<String>.of(parseWarnings);
  final seenIdentities = <String, String>{};
  final detected = <String, WikiImportDetectedSource>{};
  final additionalDetected = <String, WikiImportDetectedSource>{};
  final existingPerCategory = <String, int>{};
  var existingCount = 0;

  final existingByIdentity = <String, dynamic>{};
  final protectedByName = <String, List<dynamic>>{};
  for (final category in wikiImportCategories) {
    final entries = existing[category] ?? const <dynamic>[];
    existingPerCategory[category] = entries.length;
    existingCount += entries.length;
    for (final entry in entries) {
      final name = wikiSafeEntryName(entry);
      final meta = wikiEntryMetaOrDefault(entry);
      final key =
          meta.identityKey ?? wikiIdentityKey(category, name, meta.sourceKey);
      final isProtected = meta.isProtected;
      if (!isProtected) {
        existingByIdentity[key] = entry;
      } else {
        final nameKey = normalizeWikiName(name);
        protectedByName.putIfAbsent(nameKey, () => []).add(entry);
      }
    }
  }

  var incomingTotal = 0;
  for (final category in wikiImportCategories) {
    final entries = incoming[category] ?? const <dynamic>[];
    for (final rawEntry in entries) {
      final entry = rawEntry;
      final name = wikiSafeEntryName(entry).trim();
      if (name.isEmpty) {
        warnings.add('$category: skipped an entry with no name.');
        continue;
      }
      incomingTotal += 1;
      final meta = wikiEntryMetaOrDefault(entry);
      final identityKey = wikiIncomingIdentityKey(category, entry);
      final sourceKey = meta.sourceKey;

      void countSource(
        Map<String, WikiImportDetectedSource> target,
        WikiSourceRef source,
      ) {
        if (source.sourceKey.isEmpty) return;
        final entrySource = target.putIfAbsent(
          source.sourceKey,
          () => WikiImportDetectedSource(
            sourceKey: source.sourceKey,
            label: source.sourceName.trim().isNotEmpty
                ? source.sourceName.trim()
                : source.source.trim(),
            edition: source.edition.trim(),
          ),
        );
        if (entrySource.edition.isEmpty && source.edition.isNotEmpty) {
          entrySource.edition = source.edition;
        }
        entrySource.count += 1;
      }

      // Primary sources determine where an entry actually comes from; reprint
      // references in otherSources are counted separately so the preview does
      // not make them look like selected books.
      countSource(detected, meta.primary);
      final seenAdditional = <String>{};
      for (final source in meta.otherSources) {
        final key = source.sourceKey;
        if (key.isEmpty || key == meta.primary.sourceKey) continue;
        if (!seenAdditional.add(key)) continue;
        countSource(additionalDetected, source);
      }

      final duplicateOf = seenIdentities[identityKey];
      if (duplicateOf != null) {
        warnings.add(
          '$category: duplicate entry "$name" from the same source; skipped duplicate.',
        );
        continue;
      }
      seenIdentities[identityKey] = name;

      final label = meta.primaryLabel.isNotEmpty ? meta.primaryLabel : '';
      final existingSameIdentity = existingByIdentity[identityKey];
      if (existingSameIdentity != null) {
        final existingMeta = wikiEntryMetaOrDefault(existingSameIdentity);
        final existingId = wikiEntryId(existingSameIdentity);
        if (existingMeta.modified) {
          final conflict = WikiImportConflict(
            category: category,
            name: name,
            incomingLabel: label,
            existingLabel: existingMeta.primaryLabel,
            reason: 'modified',
          );
          conflicts.add(conflict);
          items.add(
            WikiImportItem(
              category: category,
              entry: entry,
              status: WikiImportStatus.conflict,
              identityKey: identityKey,
              existingId: existingId,
              reason: 'modified',
            ),
          );
          continue;
        }
        final unchanged =
            wikiEntryFingerprint(existingSameIdentity) ==
            wikiEntryFingerprint(entry);
        items.add(
          WikiImportItem(
            category: category,
            entry: entry,
            status: unchanged
                ? WikiImportStatus.unchanged
                : WikiImportStatus.update,
            identityKey: identityKey,
            existingId: existingId,
          ),
        );
        continue;
      }

      // Protected entries (user-created, legacy, or modified imported) with a
      // colliding name/source are never overwritten by a merge.
      final protectedMatches =
          protectedByName[normalizeWikiName(name)] ?? const [];
      dynamic blocking;
      for (final candidate in protectedMatches) {
        final candidateMeta = wikiEntryMetaOrDefault(candidate);
        final candidateSource = candidateMeta.sourceKey;
        if (candidateSource.isEmpty || candidateSource == sourceKey) {
          blocking = candidate;
          break;
        }
      }
      if (blocking != null) {
        final blockingMeta = wikiEntryMetaOrDefault(blocking);
        final reason = blockingMeta.isLegacy
            ? 'legacy'
            : (blockingMeta.modified ? 'modified' : 'custom');
        conflicts.add(
          WikiImportConflict(
            category: category,
            name: name,
            incomingLabel: label,
            existingLabel: blockingMeta.primaryLabel,
            reason: reason,
          ),
        );
        items.add(
          WikiImportItem(
            category: category,
            entry: entry,
            status: WikiImportStatus.conflict,
            identityKey: identityKey,
            existingId: wikiEntryId(blocking),
            reason: reason,
          ),
        );
        continue;
      }

      items.add(
        WikiImportItem(
          category: category,
          entry: entry,
          status: WikiImportStatus.add,
          identityKey: identityKey,
        ),
      );
    }
  }

  List<WikiImportDetectedSource> sortedSources(
    Map<String, WikiImportDetectedSource> values,
  ) {
    return values.values.toList()..sort((a, b) {
      final labelCompare = a.label.toLowerCase().compareTo(
        b.label.toLowerCase(),
      );
      if (labelCompare != 0) return labelCompare;
      return a.sourceKey.compareTo(b.sourceKey);
    });
  }

  final detectedList = sortedSources(detected);
  final additionalList = sortedSources(additionalDetected);
  final categoryOrder = {
    for (var i = 0; i < wikiImportCategories.length; i++)
      wikiImportCategories[i]: i,
  };
  items.sort((a, b) {
    final categoryCompare = (categoryOrder[a.category] ?? 99).compareTo(
      categoryOrder[b.category] ?? 99,
    );
    if (categoryCompare != 0) return categoryCompare;
    return wikiSafeEntryName(a.entry)
        .toLowerCase()
        .compareTo(wikiSafeEntryName(b.entry).toLowerCase());
  });

  return WikiImportPlan(
    items: items,
    warnings: warnings,
    conflicts: conflicts,
    detectedSources: detectedList,
    additionalSources: additionalList,
    existingCount: existingCount,
    incomingTotal: incomingTotal,
    existingPerCategory: existingPerCategory,
  );
}

Map<String, List<dynamic>> emptyWikiEntryMap() => _emptyEntryMap();

class WikiImportResult {
  final WikiImportCounts counts;
  final int? importId;
  final String? backupPath;
  final List<String> warnings;

  const WikiImportResult({
    required this.counts,
    this.importId,
    this.backupPath,
    this.warnings = const [],
  });
}
