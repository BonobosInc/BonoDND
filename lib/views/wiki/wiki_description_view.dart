import 'package:material_ui/material_ui.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';
import 'package:dnd/widgets/dnd_icon.dart';

enum WikiDescriptionBlockKind { heading, paragraph, bullets, table, source }

class WikiDescriptionBullet {
  final String? label;
  final String text;

  const WikiDescriptionBullet({this.label, required this.text});
}

class WikiDescriptionBlock {
  final WikiDescriptionBlockKind kind;
  final String text;
  final List<WikiDescriptionBullet> bullets;
  final List<List<String>> tableRows;

  const WikiDescriptionBlock.heading(this.text)
      : kind = WikiDescriptionBlockKind.heading,
        bullets = const [],
        tableRows = const [];
  const WikiDescriptionBlock.paragraph(this.text)
      : kind = WikiDescriptionBlockKind.paragraph,
        bullets = const [],
        tableRows = const [];
  const WikiDescriptionBlock.source(this.text)
      : kind = WikiDescriptionBlockKind.source,
        bullets = const [],
        tableRows = const [];
  const WikiDescriptionBlock.bullets(this.bullets)
      : kind = WikiDescriptionBlockKind.bullets,
        text = '',
        tableRows = const [];
  const WikiDescriptionBlock.table(this.tableRows)
      : kind = WikiDescriptionBlockKind.table,
        text = '',
        bullets = const [];
}

final _bulletPattern = RegExp(
  r'^(?:[\u2022\u25CF\u25AA\u2023\u2043\u00B7\*\-\u2013\u2014\uFFFD])\s+(.+)$',
);
final _sourcePattern = RegExp(r'^source\s*:\s*(.+)$', caseSensitive: false);
final _inlineHeadingPattern = RegExp(
  r'^(at higher levels|using a higher-level spell slot|cantrip upgrade)\.?\s+(.+)$',
  caseSensitive: false,
);
final _standaloneHeadingPattern = RegExp(
  r'^(at higher levels|using a higher-level spell slot|cantrip upgrade)\.?$',
  caseSensitive: false,
);
final _terminalPunctuation = RegExp(r'[.!?,;:]$');
final _whitespace = RegExp(r'\s+');

bool _looksLikeHeading(String line) {
  final value = line.trim();
  if (value.isEmpty || value.length > 72) return false;
  if (value.contains(':')) return false;
  if (_terminalPunctuation.hasMatch(value)) return false;
  final words = value.split(_whitespace);
  if (words.length > 10) return false;
  // Avoid treating pure numeric/stat lines as headings.
  if (RegExp(r'^[\d\s/+\-×x]+$').hasMatch(value)) return false;
  return true;
}

WikiDescriptionBullet _parseBullet(String raw) {
  final text = raw.trim();
  final colon = text.indexOf(':');
  if (colon > 0 && colon <= 52) {
    final label = text.substring(0, colon).trim();
    final value = text.substring(colon + 1).trim();
    if (label.isNotEmpty &&
        value.isNotEmpty &&
        label.split(_whitespace).length <= 7) {
      return WikiDescriptionBullet(label: label, text: value);
    }
  }
  return WikiDescriptionBullet(text: text);
}

/// Parses wiki description text for display only. The stored text is never
/// mutated; trailing source lines can be hidden when provenance is already
/// shown in the entry metadata.
List<WikiDescriptionBlock> parseWikiDescription(
  String raw, {
  bool stripTrailingSource = true,
}) {
  final normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final lines = normalized.split('\n').map((line) => line.trim()).toList();

  if (stripTrailingSource) {
    var index = lines.length - 1;
    while (index >= 0) {
      final line = lines[index].trim();
      if (line.isEmpty) {
        index--;
        continue;
      }
      if (_sourcePattern.hasMatch(line)) {
        lines.removeAt(index);
        index--;
        continue;
      }
      break;
    }
  }

  final content = lines.where((line) => line.isNotEmpty).toList();
  final blocks = <WikiDescriptionBlock>[];
  var i = 0;
  while (i < content.length) {
    final line = content[i];

    final bullet = _bulletPattern.firstMatch(line);
    if (bullet != null) {
      final bullets = <WikiDescriptionBullet>[];
      while (i < content.length) {
        final match = _bulletPattern.firstMatch(content[i]);
        if (match == null) break;
        bullets.add(_parseBullet(match.group(1)!));
        i++;
      }
      blocks.add(WikiDescriptionBlock.bullets(bullets));
      continue;
    }

    final source = _sourcePattern.firstMatch(line);
    if (source != null) {
      blocks.add(WikiDescriptionBlock.source(source.group(1)!.trim()));
      i++;
      continue;
    }

    if (line.contains('|')) {
      final rows = <List<String>>[];
      while (i < content.length && content[i].contains('|')) {
        final cells = content[i]
            .split('|')
            .map((cell) => cell.trim())
            .toList();
        if (cells.isNotEmpty) rows.add(cells);
        i++;
      }
      if (rows.isNotEmpty) {
        blocks.add(WikiDescriptionBlock.table(rows));
        continue;
      }
    }

    final special = _standaloneHeadingPattern.firstMatch(line);
    if (special != null) {
      blocks.add(WikiDescriptionBlock.heading(_titleCaseHeading(special.group(1)!)));
      i++;
      continue;
    }

    final inline = _inlineHeadingPattern.firstMatch(line);
    if (inline != null) {
      blocks.add(WikiDescriptionBlock.heading(_titleCaseHeading(inline.group(1)!)));
      final remainder = inline.group(2)!.trim();
      if (remainder.isNotEmpty) {
        blocks.add(WikiDescriptionBlock.paragraph(remainder));
      }
      i++;
      continue;
    }

    final hasNext = i + 1 < content.length;
    if (hasNext &&
        _looksLikeHeading(line) &&
        _bulletPattern.firstMatch(content[i + 1]) == null &&
        _inlineHeadingPattern.firstMatch(content[i + 1]) == null &&
        _standaloneHeadingPattern.firstMatch(content[i + 1]) == null) {
      blocks.add(WikiDescriptionBlock.heading(line));
      i++;
      continue;
    }

    blocks.add(WikiDescriptionBlock.paragraph(line));
    i++;
  }
  return blocks;
}

String _titleCaseHeading(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return trimmed;
  return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
}

class WikiFormattedDescription extends StatelessWidget {
  final String text;
  final bool stripTrailingSource;
  final TextStyle? style;

  const WikiFormattedDescription(
    this.text, {
    super.key,
    this.stripTrailingSource = true,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final bodyStyle =
        style ??
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 14.5,
          height: 1.58,
          color: p.textPrimary,
        );
    final blocks = parseWikiDescription(
      text,
      stripTrailingSource: stripTrailingSource,
    );
    if (blocks.isEmpty) {
      return Text(
        loc.nodescription,
        style: bodyStyle.copyWith(color: p.textMuted),
      );
    }
    final children = <Widget>[];
    for (final block in blocks) {
      switch (block.kind) {
        case WikiDescriptionBlockKind.heading:
          children.add(
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 3,
                    height: 17,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(
                      color: p.gold.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      block.text,
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          break;
        case WikiDescriptionBlockKind.paragraph:
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: WikiLinkedText(block.text, style: bodyStyle),
            ),
          );
          break;
        case WikiDescriptionBlockKind.bullets:
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final bullet in block.bullets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: p.gold.withValues(alpha: 0.85),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: bullet.label == null
                                ? WikiLinkedText(
                                    bullet.text,
                                    style: bodyStyle,
                                  )
                                : WikiLinkedText(
                                    bullet.text,
                                    style: bodyStyle,
                                    leadingSpans: [
                                      TextSpan(
                                        text: '${bullet.label}: ',
                                        style: bodyStyle.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
          break;
        case WikiDescriptionBlockKind.table:
          final rows = block.tableRows;
          final columns = rows.fold<int>(
            0,
            (max, row) => row.length > max ? row.length : max,
          );
          if (rows.isEmpty || columns == 0) break;
          final table = Table(
            defaultColumnWidth: const FlexColumnWidth(),
            border: TableBorder.all(
              color: p.border.withValues(alpha: 0.75),
              width: 1,
              borderRadius: BorderRadius.circular(6),
            ),
            children: [
              for (var r = 0; r < rows.length; r++)
                TableRow(
                  decoration: r == 0
                      ? BoxDecoration(
                          color: p.surface.withValues(alpha: 0.6),
                        )
                      : null,
                  children: [
                    for (var c = 0; c < columns; c++)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Text(
                          c < rows[r].length ? rows[r][c] : '',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight:
                                r == 0 ? FontWeight.w700 : FontWeight.w500,
                            height: 1.35,
                            color: r == 0 ? p.gold : p.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          );
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: columns > 2
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: columns * 140.0, child: table),
                    )
                  : table,
            ),
          );
          break;
        case WikiDescriptionBlockKind.source:
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: DndIcon(
                      DndIcons.sourceBook,
                      size: 13,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      block.text,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.4,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          break;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
