import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';

class WikiTextPart {
  final String text;
  final WikiCategory? category;
  final dynamic entry;
  final bool isLink;

  const WikiTextPart._(this.text, {this.category, this.entry, required this.isLink});

  factory WikiTextPart.plain(String text) =>
      WikiTextPart._(text, isLink: false);

  factory WikiTextPart.link(
    String text,
    WikiCategory category,
    dynamic entry,
  ) => WikiTextPart._(text, category: category, entry: entry, isLink: true);
}

class WikiLinkIndex {
  final Map<String, List<dynamic>> _byName;
  final Map<String, List<String>> _namesByFirstWord;

  WikiLinkIndex._(this._byName, this._namesByFirstWord);

  factory WikiLinkIndex.fromEntries(List<dynamic> entries) {
    final byName = <String, List<dynamic>>{};
    for (final entry in entries) {
      if (wikiCategoryOfEntry(entry) == null) continue;
      final name = wikiEntryName(entry);
      if (name.length < 4) continue;
      byName.putIfAbsent(name, () => []).add(entry);
    }
    final byFirstWord = <String, List<String>>{};
    for (final name in byName.keys) {
      final parts = name.split(RegExp(r'\s+'));
      if (parts.isEmpty || parts.first.isEmpty) continue;
      byFirstWord.putIfAbsent(parts.first, () => []).add(name);
    }
    for (final names in byFirstWord.values) {
      names.sort((a, b) => b.length.compareTo(a.length));
    }
    return WikiLinkIndex._(byName, byFirstWord);
  }

  bool _isSameEntry(dynamic a, dynamic b) {
    final idA = wikiEntryId(a);
    final idB = wikiEntryId(b);
    final catA = wikiCategoryOfEntry(a);
    final catB = wikiCategoryOfEntry(b);
    if (idA != null && idB != null && catA == catB) return idA == idB;
    return catA == catB &&
        normalizeWikiName(wikiEntryName(a)) ==
            normalizeWikiName(wikiEntryName(b)) &&
        wikiEntryMetaOrDefault(a).sourceKey ==
            wikiEntryMetaOrDefault(b).sourceKey;
  }

  dynamic resolve(String name, {dynamic currentEntry}) {
    final rawMatches = _byName[name];
    if (rawMatches == null || rawMatches.isEmpty) return null;
    final matches = currentEntry == null
        ? rawMatches
        : rawMatches.where((entry) => !_isSameEntry(entry, currentEntry)).toList();
    if (matches.isEmpty) return null;
    if (currentEntry != null) {
      final currentSource = wikiEntryMetaOrDefault(currentEntry).sourceKey;
      if (currentSource.isNotEmpty) {
        final sameSource = matches
            .where(
              (entry) =>
                  wikiEntryMetaOrDefault(entry).hasSourceKey(currentSource),
            )
            .toList();
        if (sameSource.length == 1) return sameSource.first;
        if (sameSource.length > 1) return null;
      }
    }
    if (matches.length == 1) return matches.first;
    return null;
  }

  static bool _isWordChar(int codeUnit) {
    return (codeUnit >= 48 && codeUnit <= 57) ||
        (codeUnit >= 65 && codeUnit <= 90) ||
        (codeUnit >= 97 && codeUnit <= 122) ||
        codeUnit == 95;
  }

  static bool _isWhitespace(int codeUnit) {
    return codeUnit == 32 ||
        codeUnit == 9 ||
        codeUnit == 10 ||
        codeUnit == 13;
  }

  static bool _isNameStart(int codeUnit) {
    return (codeUnit >= 65 && codeUnit <= 90) ||
        (codeUnit >= 48 && codeUnit <= 57);
  }

  String _targetKey(dynamic entry) {
    final category = wikiCategoryOfEntry(entry)?.name ?? '';
    final meta = wikiEntryMetaOrDefault(entry);
    return '$category|${normalizeWikiName(wikiEntryName(entry))}|${meta.sourceKey}';
  }

  List<WikiTextPart> tokenize(String text, {dynamic currentEntry}) {
    if (text.isEmpty) return const [];
    final parts = <WikiTextPart>[];
    final linked = <String>{};
    var last = 0;
    var i = 0;
    while (i < text.length) {
      final code = text.codeUnitAt(i);
      final boundary = i == 0 || !_isWordChar(text.codeUnitAt(i - 1));
      if (!boundary || !_isNameStart(code)) {
        i += 1;
        continue;
      }
      var tokenEnd = i;
      while (tokenEnd < text.length &&
          !_isWhitespace(text.codeUnitAt(tokenEnd))) {
        tokenEnd += 1;
      }
      var trimmedEnd = tokenEnd;
      while (trimmedEnd > i &&
          !_isWordChar(text.codeUnitAt(trimmedEnd - 1)) &&
          text.codeUnitAt(trimmedEnd - 1) != 39) {
        trimmedEnd -= 1;
      }
      final firstToken = text.substring(i, trimmedEnd);
      final candidates = _namesByFirstWord[firstToken];
      var matched = false;
      if (candidates != null) {
        for (final name in candidates) {
          if (!text.startsWith(name, i)) continue;
          final end = i + name.length;
          if (end < text.length && _isWordChar(text.codeUnitAt(end))) continue;
          final target = resolve(name, currentEntry: currentEntry);
          if (target == null) continue;
          final targetKey = _targetKey(target);
          if (linked.contains(targetKey)) continue;
          final category = wikiCategoryOfEntry(target);
          if (category == null) continue;
          linked.add(targetKey);
          if (i > last) parts.add(WikiTextPart.plain(text.substring(last, i)));
          parts.add(WikiTextPart.link(name, category, target));
          last = end;
          i = end;
          matched = true;
          break;
        }
      }
      if (!matched) i += 1;
    }
    if (last < text.length) {
      parts.add(WikiTextPart.plain(text.substring(last)));
    }
    return parts;
  }
}
