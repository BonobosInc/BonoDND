import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/wiki_provenance.dart';

void main() {
  group('source line parsing', () {
    test('parses book, edition, page and additional sources', () {
      final refs = parseSourceLine(
        "Source: Tasha's Cauldron of Everything p. 9, Player's Handbook (2024) p. 112",
      );
      expect(refs, hasLength(2));
      expect(refs[0].sourceName, "Tasha's Cauldron of Everything");
      expect(refs[0].page, '9');
      expect(refs[0].edition, '');
      expect(refs[1].sourceName, "Player's Handbook (2024)");
      expect(refs[1].page, '112');
      expect(refs[1].edition, '2024');
    });

    test('parses legacy source lines without years', () {
      final refs = parseSourceLine('Source: Player\'s Handbook p. 143');
      expect(refs, hasLength(1));
      expect(refs.single.sourceName, "Player's Handbook");
      expect(refs.single.page, '143');
      expect(refs.single.edition, '');
      expect(refs.single.sourceKey, "player's handbook");
    });

    test('ignores empty and unknown source lines', () {
      expect(parseSourceLine(''), isEmpty);
      expect(parseSourceLine('Source: Unknown'), isEmpty);
    });
  });

  test('identity keys normalize whitespace and case', () {
    expect(
      wikiIdentityKey('spells', '  Fire   Ball ', 'PHB'),
      wikiIdentityKey('spells', 'fire ball', 'phb'),
    );
    expect(normalizeWikiName('  A  B '), 'a b');
  });

  group('xml provenance', () {
    test('reads structured attributes and otherSources', () {
      final meta = parseXmlProvenance(
        {
          'source': 'PHB',
          'sourceName': "Player's Handbook (2014)",
          'edition': '2014',
          'page': '211',
          'otherSources': jsonEncode([
            {
              'source': 'ERLW',
              'sourceName': 'Eberron',
              'edition': '2014',
              'page': '54',
            }
          ]),
          'modified': 'YES',
        },
        const [],
        origin: 'imported',
      );
      expect(meta.source, 'PHB');
      expect(meta.sourceName, "Player's Handbook (2014)");
      expect(meta.edition, '2014');
      expect(meta.page, '211');
      expect(meta.otherSources, hasLength(1));
      expect(meta.otherSources.first.sourceKey, 'erlw');
      expect(meta.modified, isTrue);
      expect(meta.isProtected, isTrue);
      expect(meta.hasSourceKey('PHB'), isTrue);
      expect(meta.hasSourceKey('erlw'), isTrue);
    });

    test('falls back to embedded Source line for legacy XML', () {
      final meta = parseXmlProvenance(
        const {},
        [
          'Spell text.\n',
          "Source: Player's Handbook p. 143, Eberron p. 54",
        ],
        origin: 'imported',
      );
      expect(meta.sourceName, "Player's Handbook");
      expect(meta.page, '143');
      expect(meta.otherSources, hasLength(1));
      expect(meta.otherSources.first.sourceName, 'Eberron');
      expect(meta.sourceKey, "player's handbook");
    });

    test('handles missing provenance', () {
      final meta = parseXmlProvenance(const {}, const [], origin: 'imported');
      expect(meta.allSources, isEmpty);
      expect(meta.sourceKey, '');
      expect(meta.modified, isFalse);
    });
  });
}
