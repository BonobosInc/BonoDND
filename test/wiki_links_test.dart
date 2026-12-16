import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_links.dart';
import 'package:dnd/classes/wiki_provenance.dart';

SpellData _spell(String name, {String source = ''}) => SpellData(
  name: name,
  classes: const ['Wizard'],
  level: '3',
  school: 'V',
  ritual: 'NO',
  time: '1 action',
  range: '150 feet',
  components: 'V, S',
  duration: 'Instantaneous',
  text: 'Text',
  meta: WikiEntryMeta(
    source: source,
    sourceName: source.isEmpty ? '' : 'Book $source',
    edition: source.isEmpty ? '' : '2014',
    origin: 'imported',
  ),
);

Creature _monster(String name, {String source = ''}) => Creature(
  name: name,
  meta: WikiEntryMeta(
    source: source,
    sourceName: source.isEmpty ? '' : 'Book $source',
    edition: source.isEmpty ? '' : '2014',
    origin: 'imported',
  ),
);

String _linkedText(List<WikiTextPart> parts) {
  return parts
      .where((part) => part.isLink)
      .map((part) => '${part.text}->${wikiEntryName(part.entry)}')
      .join('|');
}

void main() {
  test('links unique exact whole-word case-sensitive names once', () {
    final fireball = _spell('Fireball', source: 'PHB');
    final longsword = ItemData(
      name: 'Longsword',
      type: 'M',
      weight: '3',
      value: '15',
      text: 'A sword.',
    );
    final index = WikiLinkIndex.fromEntries([fireball, longsword]);
    final goblin = _monster('Goblin', source: 'MM');
    final parts = index.tokenize(
      'The goblin casts Fireball. Fireball again. A Longsword and a longsword.',
      currentEntry: goblin,
    );
    expect(_linkedText(parts), 'Fireball->Fireball|Longsword->Longsword');
    expect(parts.map((p) => p.text).join(), contains('Fireball again'));
  });

  test('prefers same source when duplicate names exist and leaves ambiguous plain', () {
    final phbFireball = _spell('Fireball', source: 'PHB');
    final xphbFireball = _spell('Fireball', source: 'XPHB');
    final index = WikiLinkIndex.fromEntries([phbFireball, xphbFireball]);

    final phbMonster = _monster('Goblin', source: 'PHB');
    final phbParts = index.tokenize(
      'Cast Fireball here.',
      currentEntry: phbMonster,
    );
    expect(phbParts.where((p) => p.isLink).single.entry, same(phbFireball));

    final xphbMonster = _monster('Goblin', source: 'XPHB');
    final xphbParts = index.tokenize(
      'Cast Fireball here.',
      currentEntry: xphbMonster,
    );
    expect(xphbParts.where((p) => p.isLink).single.entry, same(xphbFireball));

    final sourceLessMonster = _monster('Goblin');
    final ambiguousParts = index.tokenize(
      'Cast Fireball here.',
      currentEntry: sourceLessMonster,
    );
    expect(ambiguousParts.where((p) => p.isLink), isEmpty);
  });

  test('does not self-link, link short names or partial words', () {
    final fireball = _spell('Fireball', source: 'PHB');
    final aid = _spell('Aid', source: 'PHB');
    final index = WikiLinkIndex.fromEntries([fireball, aid]);
    final selfParts = index.tokenize(
      'This Fireball spell is a Fireball. Aid is short.',
      currentEntry: fireball,
    );
    expect(selfParts.where((p) => p.isLink), isEmpty);
  });

  test('same-source match works through an entry identity', () {
    final fireball = _spell('Fireball', source: 'PHB');
    final index = WikiLinkIndex.fromEntries([fireball]);
    final sameNameDifferentSource = _monster('Goblin', source: 'XPHB');
    final parts = index.tokenize(
      'Fireball!',
      currentEntry: sameNameDifferentSource,
    );
    expect(parts.where((p) => p.isLink).single.entry, same(fireball));
  });
}
