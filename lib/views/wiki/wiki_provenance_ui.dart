import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';

String _metaFallbackLabel(WikiEntryMeta meta, AppLocalizations loc) {
  if (meta.isUser) return loc.wikiCustomSource;
  return loc.wikiUnspecified;
}

/// Short badge text for an entry, e.g. `Player's Handbook (2014) +1`.
String wikiSourceBadgeLabel(dynamic entry, AppLocalizations loc) {
  final meta = wikiEntryMeta(entry);
  if (meta == null) return loc.wikiUnspecified;
  final base = meta.primaryLabel.trim();
  if (base.isEmpty) return _metaFallbackLabel(meta, loc);
  var label = base;
  if (meta.sourceName.trim().isEmpty &&
      meta.source.trim().isNotEmpty &&
      meta.edition.trim().isNotEmpty) {
    label = '$base (${meta.edition.trim()})';
  }
  final extra = meta.extraSources.length;
  if (extra > 0) label = '$label +$extra';
  if (meta.modified) label = '$label · ${loc.wikiModified}';
  return label;
}

String wikiSourceShortLabel(dynamic entry, AppLocalizations loc) {
  final meta = wikiEntryMeta(entry);
  if (meta == null) return loc.wikiUnspecified;
  final base = meta.primaryLabel.trim();
  if (base.isEmpty) return _metaFallbackLabel(meta, loc);
  if (meta.sourceName.trim().isEmpty &&
      meta.source.trim().isNotEmpty &&
      meta.edition.trim().isNotEmpty) {
    return '${meta.source.trim()} (${meta.edition.trim()})';
  }
  return base;
}

String wikiEditionLabel(dynamic entry, AppLocalizations loc) {
  final meta = wikiEntryMeta(entry);
  if (meta == null) return loc.wikiUnspecified;
  final edition = meta.edition.trim();
  if (edition.isNotEmpty) return edition;
  return loc.wikiUnspecified;
}

/// Label used in pickers: appends a compact source suffix only when another
/// entry in the same list shares the name.
String wikiPickerLabel(
  dynamic entry,
  List<dynamic> siblings,
  AppLocalizations loc,
) {
  final name = wikiEntryName(entry);
  final normalized = normalizeWikiName(name);
  final duplicate = siblings.any(
    (other) =>
        !identical(other, entry) &&
        normalizeWikiName(wikiEntryName(other)) == normalized,
  );
  if (!duplicate) return name;
  final meta = wikiEntryMeta(entry);
  if (meta == null) return '$name — ${loc.wikiUnspecified}';
  final source = wikiSourceShortLabel(entry, loc);
  final edition = meta.edition.trim();
  if (edition.isNotEmpty && !source.contains(edition)) {
    return '$name — $source · $edition';
  }
  return '$name — $source';
}

String wikiVersionPreferenceLabel(
  WikiDuplicateEditionPreference preference,
  AppLocalizations loc,
) {
  switch (preference) {
    case WikiDuplicateEditionPreference.off:
      return loc.wikiVersionPreferenceOff;
    case WikiDuplicateEditionPreference.prefer2014:
      return loc.wikiVersionPreference2014;
    case WikiDuplicateEditionPreference.prefer2024:
      return loc.wikiVersionPreference2024;
  }
}

String wikiVersionPreferenceChipLabel(
  WikiDuplicateEditionPreference preference,
  AppLocalizations loc,
) {
  final label = wikiVersionPreferenceLabel(preference, loc);
  return preference == WikiDuplicateEditionPreference.off
      ? loc.wikiVersionPreference
      : '${loc.wikiVersionPreference}: $label';
}

class WikiFilterOption {
  final String key;
  final String label;

  const WikiFilterOption({required this.key, required this.label});
}

List<WikiFilterOption> wikiSourceFilterOptions(
  List<dynamic> entries,
  AppLocalizations loc,
) {
  final map = <String, WikiFilterOption>{};
  for (final entry in entries) {
    final meta = wikiEntryMeta(entry);
    if (meta == null) continue;
    for (final source in meta.allSources) {
      final key = source.sourceKey;
      if (key.isEmpty) continue;
      final label = source.sourceName.trim().isNotEmpty
          ? source.sourceName.trim()
          : source.source.trim();
      map.putIfAbsent(
        key,
        () => WikiFilterOption(key: key, label: label.isEmpty ? key : label),
      );
    }
  }
  final options = map.values.toList()
    ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  final hasUnspecified = entries.any((entry) {
    final meta = wikiEntryMeta(entry);
    return meta == null || meta.allSources.isEmpty;
  });
  if (hasUnspecified) {
    options.add(WikiFilterOption(key: '', label: loc.wikiUnspecified));
  }
  return options;
}

List<WikiFilterOption> wikiEditionFilterOptions(
  List<dynamic> entries,
  AppLocalizations loc,
) {
  final editions = <String>{};
  var hasUnspecified = false;
  for (final entry in entries) {
    final meta = wikiEntryMeta(entry);
    if (meta == null) {
      hasUnspecified = true;
      continue;
    }
    final known = meta.allSources
        .map((source) => source.edition.trim())
        .where((edition) => edition.isNotEmpty)
        .toSet();
    editions.addAll(known);
    if (known.isEmpty) hasUnspecified = true;
  }
  final sorted = editions.toList()..sort();
  return [
    for (final edition in sorted)
      WikiFilterOption(key: edition, label: edition),
    if (hasUnspecified) WikiFilterOption(key: '', label: loc.wikiUnspecified),
  ];
}
