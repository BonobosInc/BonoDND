import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:flutter_test/flutter_test.dart';

ItemData _item({
  required String name,
  required int id,
  required String source,
  required String sourceName,
  required String edition,
  String page = '1',
  String text = 'Same text.',
  List<WikiSourceRef> otherSources = const [],
  String origin = 'imported',
  bool modified = false,
}) {
  return ItemData(
    name: name,
    type: 'M',
    weight: '1',
    value: '1',
    text: text,
    id: id,
    meta: WikiEntryMeta(
      source: source,
      sourceName: sourceName,
      edition: edition,
      page: page,
      otherSources: otherSources,
      origin: origin,
      modified: modified,
    ),
  );
}

void main() {
  final itemA = _item(
    name: 'Item A',
    id: 1,
    source: 'PHB',
    sourceName: "Player's Handbook (2014)",
    edition: '2014',
  );
  final itemB = _item(
    name: 'Item B',
    id: 2,
    source: 'XPHB',
    sourceName: "Player's Handbook (2024)",
    edition: '2024',
  );
  final itemC2014 = _item(
    name: 'Item C',
    id: 3,
    source: 'PHB',
    sourceName: "Player's Handbook (2014)",
    edition: '2014',
    text: '2014 rules text.',
  );
  final itemC2024 = _item(
    name: 'Item C',
    id: 4,
    source: 'XPHB',
    sourceName: "Player's Handbook (2024)",
    edition: '2024',
    text: '2024 rules text.',
  );

  group('wiki entry grouping', () {
    test('priority keeps missing editions and picks available preference', () {
      final entries = [itemA, itemB, itemC2014, itemC2024];

      final off = groupWikiEntries(
        category: WikiCategory.items,
        entries: entries,
      );
      expect(off.length, 3);
      expect(wikiEntryName(off[0].representative), 'Item A');
      expect(wikiEntryName(off[1].representative), 'Item B');
      expect(wikiEntryId(off[2].representative), 4);
      expect(off[2].versionCount, 2);

      final prefer2014 = groupWikiEntries(
        category: WikiCategory.items,
        entries: entries,
        preference: WikiDuplicateEditionPreference.prefer2014,
      );
      expect(prefer2014.length, 3);
      expect(wikiEntryId(prefer2014[2].representative), 3);

      final prefer2024 = groupWikiEntries(
        category: WikiCategory.items,
        entries: entries,
        preference: WikiDuplicateEditionPreference.prefer2024,
      );
      expect(wikiEntryId(prefer2024[2].representative), 4);
      expect(prefer2024[2].versionCount, 2);
    });

    test('source filter primary match beats edition preference', () {
      final entries = [itemC2014, itemC2024];
      final phb2024 = groupWikiEntries(
        category: WikiCategory.items,
        entries: entries,
        preference: WikiDuplicateEditionPreference.prefer2024,
        sourceFilter: 'phb',
      );
      expect(wikiEntryId(phb2024.single.representative), 3);

      final xphb2014 = groupWikiEntries(
        category: WikiCategory.items,
        entries: entries,
        preference: WikiDuplicateEditionPreference.prefer2014,
        sourceFilter: 'xphb',
      );
      expect(wikiEntryId(xphb2014.single.representative), 4);
    });

    test('reprint links choose newer revision and keep both versions', () {
      final mpmm = _item(
        name: 'Catoblepas',
        id: 10,
        source: 'MPMM',
        sourceName: 'Mordenkainen Presents: Monsters of the Multiverse',
        edition: '2014',
        page: '70',
        text: 'Revised stat block.',
        otherSources: const [
          WikiSourceRef(
            source: 'VGM',
            sourceName: "Volo's Guide to Monsters",
            edition: '2014',
            page: '129',
          ),
        ],
      );
      final vgm = _item(
        name: 'Catoblepas',
        id: 11,
        source: 'VGM',
        sourceName: "Volo's Guide to Monsters",
        edition: '2014',
        page: '129',
        text: 'Original stat block.',
      );

      final grouped = groupWikiEntries(
        category: WikiCategory.items,
        entries: [vgm, mpmm],
      );
      expect(grouped.length, 1);
      expect(wikiEntryId(grouped.single.representative), 10);
      expect(grouped.single.versionCount, 2);

      final filteredVgm = groupWikiEntries(
        category: WikiCategory.items,
        entries: [mpmm, vgm],
        sourceFilter: 'vgm',
      );
      expect(wikiEntryId(filteredVgm.single.representative), 11);

      final chooser = wikiVersionCandidates(
        category: WikiCategory.items,
        allEntries: [vgm, mpmm],
        currentEntry: vgm,
      );
      expect(chooser.map((entry) => wikiEntryId(entry)).toSet(), {10, 11});
      final ordered = sortWikiVersionCandidates(
        chooser,
        preference: WikiDuplicateEditionPreference.prefer2014,
      );
      expect(wikiEntryId(ordered.first), 10);
    });

    test('custom and modified entries remain isolated', () {
      final custom = _item(
        name: 'Item C',
        id: 5,
        source: '',
        sourceName: '',
        edition: '',
        text: 'Homebrew text.',
        origin: 'user',
      );
      final modified = _item(
        name: 'Item D',
        id: 6,
        source: 'PHB',
        sourceName: "Player's Handbook (2014)",
        edition: '2014',
        origin: 'imported',
        modified: true,
      );
      final importedD = _item(
        name: 'Item D',
        id: 7,
        source: 'XPHB',
        sourceName: "Player's Handbook (2024)",
        edition: '2024',
      );

      final grouped = groupWikiEntries(
        category: WikiCategory.items,
        entries: [itemC2014, itemC2024, custom, modified, importedD],
      );
      expect(grouped.where((group) => group.groupable).length, 2);
      expect(grouped.where((group) => !group.groupable).length, 2);
      expect(
        grouped
            .where((group) => !group.groupable)
            .every((group) => group.versionCount == 1),
        isTrue,
      );

      final customCandidates = wikiVersionCandidates(
        category: WikiCategory.items,
        allEntries: [itemC2014, itemC2024, custom],
        currentEntry: custom,
      );
      expect(customCandidates.length, 1);
      expect(wikiEntryId(customCandidates.single), 5);

      final importedCandidates = wikiVersionCandidates(
        category: WikiCategory.items,
        allEntries: [itemC2014, itemC2024, custom],
        currentEntry: itemC2024,
      );
      expect(importedCandidates.length, 2);
      expect(
        importedCandidates.every((entry) => wikiEntryId(entry) != 5),
        isTrue,
      );
    });

    test('grouped counts replace version totals', () {
      expect(
        wikiGroupedEntryCount(
          category: WikiCategory.items,
          entries: [itemA, itemB, itemC2014, itemC2024],
        ),
        3,
      );
      final custom = _item(
        name: 'Item A',
        id: 20,
        source: '',
        sourceName: '',
        edition: '',
        origin: 'user',
      );
      expect(
        wikiGroupedEntryCount(
          category: WikiCategory.items,
          entries: [itemA, custom],
        ),
        2,
      );
    });

    test('search hits group by category and name', () {
      WikiSearchHit hit(dynamic entry, String text) => WikiSearchHit(
        category: WikiCategory.items,
        entry: entry,
        name: wikiEntryName(entry),
        snippet: text,
        titleMatch: true,
      );
      final hits = [
        hit(itemC2014, '2014 rules text.'),
        hit(itemC2024, '2024 rules text.'),
        hit(itemB, 'Item B'),
      ];

      final grouped = groupWikiSearchHits(
        hits,
        preference: WikiDuplicateEditionPreference.prefer2014,
      );
      expect(grouped.length, 2);
      expect(wikiEntryId(grouped.first.entry), 3);
      expect(grouped.first.snippet, '2014 rules text.');
      expect(wikiSearchGroupEntries(hits, grouped.first).length, 2);
    });
  });
}
