import 'dart:convert';

String normalizeWikiName(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

String normalizeWikiSourceKey(String value) {
  return normalizeWikiName(value);
}

/// Stable identity used to match imported entries across imports.
/// Format: `category|normalized name|source key`.
String wikiIdentityKey(String category, String name, String sourceKey) {
  return '$category|${normalizeWikiName(name)}|${normalizeWikiSourceKey(sourceKey)}';
}

/// A single source reference for an entry (primary or additional source).
class WikiSourceRef {
  final String source;
  final String sourceName;
  final String edition;
  final String page;

  const WikiSourceRef({
    this.source = '',
    this.sourceName = '',
    this.edition = '',
    this.page = '',
  });

  /// Key used for identity and source filtering. Prefers the book code when
  /// present, otherwise the normalized display name.
  String get sourceKey {
    if (source.trim().isNotEmpty) return source.trim().toLowerCase();
    return normalizeWikiSourceKey(sourceName);
  }

  String get displayLabel {
    final name = sourceName.trim().isNotEmpty ? sourceName.trim() : source.trim();
    if (name.isEmpty) return '';
    if (page.trim().isNotEmpty) return '$name p. ${page.trim()}';
    return name;
  }

  bool get isEmpty =>
      source.trim().isEmpty &&
      sourceName.trim().isEmpty &&
      edition.trim().isEmpty &&
      page.trim().isEmpty;

  Map<String, dynamic> toJson() => {
    'source': source,
    'sourceName': sourceName,
    'edition': edition,
    'page': page,
  };

  factory WikiSourceRef.fromJson(dynamic value) {
    if (value is! Map) return const WikiSourceRef();
    return WikiSourceRef(
      source: value['source']?.toString() ?? '',
      sourceName: value['sourceName']?.toString() ?? '',
      edition: value['edition']?.toString() ?? '',
      page: value['page']?.toString() ?? '',
    );
  }

  factory WikiSourceRef.fromDbRow(Map<String, Object?> row) {
    return WikiSourceRef(
      source: row['source'] as String? ?? '',
      sourceName: row['sourceName'] as String? ?? '',
      edition: row['edition'] as String? ?? '',
      page: row['page'] as String? ?? '',
    );
  }
}

/// Provenance/origin information attached to a wiki entry.
class WikiEntryMeta {
  final String source;
  final String sourceName;
  final String edition;
  final String page;
  final List<WikiSourceRef> otherSources;
  final String origin; // imported | user | legacy
  final bool modified;
  final int? importId;
  final String? identityKey;

  const WikiEntryMeta({
    this.source = '',
    this.sourceName = '',
    this.edition = '',
    this.page = '',
    this.otherSources = const [],
    this.origin = 'legacy',
    this.modified = false,
    this.importId,
    this.identityKey,
  });

  factory WikiEntryMeta.legacy() => const WikiEntryMeta(origin: 'legacy');

  factory WikiEntryMeta.user({String? identityKey}) =>
      WikiEntryMeta(origin: 'user', identityKey: identityKey);

  bool get isImported => origin == 'imported';
  bool get isUser => origin == 'user';
  bool get isLegacy => origin == 'legacy';
  bool get isProtected => origin != 'imported' || modified;

  String get sourceKey {
    if (source.trim().isNotEmpty) return source.trim().toLowerCase();
    return normalizeWikiSourceKey(sourceName);
  }

  WikiSourceRef get primary => WikiSourceRef(
    source: source,
    sourceName: sourceName,
    edition: edition,
    page: page,
  );

  List<WikiSourceRef> get allSources => [
    if (!primary.isEmpty) primary,
    ...otherSources,
  ];

  bool hasSourceKey(String key) {
    final target = key.trim().toLowerCase();
    for (final ref in allSources) {
      if (ref.sourceKey == target) return true;
    }
    return false;
  }

  bool hasEdition(String value) {
    final target = value.trim();
    if (target.isEmpty) return false;
    if (edition.trim() == target) return true;
    return otherSources.any((ref) => ref.edition.trim() == target);
  }

  bool get hasKnownEdition => edition.trim().isNotEmpty;

  String get primaryLabel {
    final name = sourceName.trim().isNotEmpty ? sourceName.trim() : source.trim();
    return name;
  }

  List<WikiSourceRef> get extraSources => otherSources
      .where((ref) => ref.sourceKey != primary.sourceKey || ref.page != page)
      .toList();

  String encodeOtherSources() {
    if (otherSources.isEmpty) return '';
    return jsonEncode(otherSources.map((e) => e.toJson()).toList());
  }

  static List<WikiSourceRef> decodeOtherSources(dynamic raw) {
    if (raw == null) return const [];
    final text = raw.toString().trim();
    if (text.isEmpty) return const [];
    try {
      final decoded = jsonDecode(text);
      if (decoded is! List) return const [];
      return decoded
          .map(WikiSourceRef.fromJson)
          .where((ref) => !ref.isEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  factory WikiEntryMeta.fromDbRow(Map<String, Object?> row) {
    return WikiEntryMeta(
      source: row['source'] as String? ?? '',
      sourceName: row['sourceName'] as String? ?? '',
      edition: row['edition'] as String? ?? '',
      page: row['page'] as String? ?? '',
      otherSources: decodeOtherSources(row['otherSources']),
      origin: row['origin'] as String? ?? 'legacy',
      modified: (row['modified'] as num?)?.toInt() == 1,
      importId: (row['importId'] as num?)?.toInt(),
      identityKey: row['identityKey'] as String?,
    );
  }

  Map<String, Object?> toDbValues({
    required String category,
    required int entryId,
    required String name,
    required int? importIdOverride,
  }) {
    return {
      'category': category,
      'entryId': entryId,
      'name': name,
      'identityKey': identityKey,
      'source': source,
      'sourceName': sourceName,
      'edition': edition,
      'page': page,
      'otherSources': encodeOtherSources(),
      'origin': origin,
      'modified': modified ? 1 : 0,
      'importId': importIdOverride ?? importId,
    };
  }

  WikiEntryMeta copyWith({
    String? source,
    String? sourceName,
    String? edition,
    String? page,
    List<WikiSourceRef>? otherSources,
    String? origin,
    bool? modified,
    int? importId,
    String? identityKey,
    bool clearImportId = false,
  }) {
    return WikiEntryMeta(
      source: source ?? this.source,
      sourceName: sourceName ?? this.sourceName,
      edition: edition ?? this.edition,
      page: page ?? this.page,
      otherSources: otherSources ?? this.otherSources,
      origin: origin ?? this.origin,
      modified: modified ?? this.modified,
      importId: clearImportId ? null : (importId ?? this.importId),
      identityKey: identityKey ?? this.identityKey,
    );
  }
}

String _inferEditionFromBookName(String name) {
  final trimmed = name.trim();
  if (RegExp(r'\((?:2014)\)\s*$').hasMatch(trimmed)) return '2014';
  if (RegExp(r'\((?:2024)\)\s*$').hasMatch(trimmed)) return '2024';
  // Monster Manual (2025) is part of the 2024 rules revision.
  if (trimmed.toLowerCase() == 'monster manual (2025)') return '2024';
  return '';
}

/// Parses a human-readable `Source: Book (Year) p. 123, Other Book p. 45`
/// line into source references. Returns an empty list when no source exists.
List<WikiSourceRef> parseSourceLine(String line) {
  var value = line.trim();
  if (value.toLowerCase().startsWith('source:')) {
    value = value.substring('source:'.length).trim();
  }
  if (value.isEmpty) return const [];

  final refs = <WikiSourceRef>[];
  // Book names in the wild rarely contain commas; split carefully so pages
  // stay attached to their book.
  final chunks = <String>[];
  for (final part in value.split(RegExp(r',\s+'))) {
    if (part.trim().isEmpty) continue;
    final pageMatch = RegExp(
      r'\s+p\.\s*([0-9]+(?:\s*[–-]\s*[0-9]+)?)\s*$',
    ).firstMatch(part);
    if (pageMatch == null &&
        chunks.isNotEmpty &&
        !part.toLowerCase().contains(' p. ')) {
      chunks[chunks.length - 1] = '${chunks.last}, $part';
    } else {
      chunks.add(part.trim());
    }
  }

  for (final chunk in chunks) {
    if (chunk.trim().isEmpty || chunk.toLowerCase() == 'unknown') continue;
    final pageMatch = RegExp(
      r'\s+p\.\s*([0-9]+(?:\s*[–-]\s*[0-9]+)?)\s*$',
    ).firstMatch(chunk);
    var name = chunk.trim();
    var page = '';
    if (pageMatch != null) {
      page = pageMatch.group(1)?.trim() ?? '';
      name = name.substring(0, pageMatch.start).trim();
    }
    if (name.isEmpty) continue;
    refs.add(
      WikiSourceRef(
        source: '',
        sourceName: name,
        edition: _inferEditionFromBookName(name),
        page: page,
      ),
    );
  }
  return refs;
}

/// Parses the structured provenance attributes from an XML entry element.
WikiEntryMeta parseXmlProvenance(
  Map<String, String> attributes,
  Iterable<String> textValues, {
  required String origin,
}) {
  final source = (attributes['source'] ?? '').trim();
  final sourceName = (attributes['sourceName'] ?? '').trim();
  final edition = (attributes['edition'] ?? '').trim();
  final page = (attributes['page'] ?? '').trim();
  var otherSources = WikiEntryMeta.decodeOtherSources(
    attributes['otherSources'],
  );
  final modifiedAttr = (attributes['modified'] ?? '').trim().toUpperCase();
  final modified = modifiedAttr == 'YES' ||
      modifiedAttr == 'TRUE' ||
      modifiedAttr == '1';

  var primary = WikiSourceRef(
    source: source,
    sourceName: sourceName,
    edition: edition,
    page: page,
  );

  if (primary.isEmpty && textValues.isNotEmpty) {
    // Fallback for legacy XML: look for a `Source:` line in the entry texts.
    for (final text in textValues) {
      for (final line in text.split('\n')) {
        final trimmed = line.trim();
        if (!trimmed.toLowerCase().startsWith('source:')) continue;
        final parsed = parseSourceLine(trimmed);
        if (parsed.isNotEmpty) {
          primary = parsed.first;
          otherSources = [...otherSources, ...parsed.skip(1)];
          break;
        }
      }
      if (!primary.isEmpty) break;
    }
  }

  if (primary.isEmpty) {
    return WikiEntryMeta(
      origin: origin,
      modified: modified,
      otherSources: otherSources,
    );
  }

  return WikiEntryMeta(
    source: primary.source,
    sourceName: primary.sourceName,
    edition: primary.edition,
    page: primary.page,
    otherSources: otherSources,
    origin: origin,
    modified: modified,
  );
}
