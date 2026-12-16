import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_provenance.dart';

SpellData _spell(
  String name, {
  String text = 'Text',
  WikiEntryMeta? meta,
}) {
  return SpellData(
    name: name,
    classes: const ['Wizard'],
    level: '3',
    school: 'V',
    ritual: 'NO',
    time: '1 action',
    range: '150 feet',
    components: 'V, S',
    duration: 'Instantaneous',
    text: text,
    meta: meta,
  );
}

WikiEntryMeta _importedMeta(
  String source,
  String sourceName, {
  String edition = '2014',
  String page = '1',
  bool modified = false,
  List<WikiSourceRef> others = const [],
}) {
  return WikiEntryMeta(
    source: source,
    sourceName: sourceName,
    edition: edition,
    page: page,
    otherSources: others,
    origin: 'imported',
    modified: modified,
  );
}

Map<String, List<dynamic>> _incoming(List<SpellData> spells) => {
  ...emptyWikiEntryMap(),
  'spells': spells,
};

Map<String, List<dynamic>> _existing(List<SpellData> spells) => {
  ...emptyWikiEntryMap(),
  'spells': spells,
};

void main() {
  test('adds new, updates imported, keeps unchanged and protects modified', () {
    final existing = _existing([
      _spell(
        'Magic Missile',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'Cure Wounds',
        text: 'old text',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'Shield',
        text: 'user edit',
        meta: _importedMeta(
          'PHB',
          "Player's Handbook (2014)",
          modified: true,
        ),
      ),
    ]);
    final incoming = _incoming([
      _spell(
        'Magic Missile',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'Cure Wounds',
        text: 'new text',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'Shield',
        text: 'new shield',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'Fireball',
        meta: _importedMeta('XPHB', "Player's Handbook (2024)", edition: '2024'),
      ),
    ]);

    final plan = buildWikiImportPlan(
      incoming: incoming,
      existing: existing,
      parseWarnings: const ['warning from parser'],
    );
    final counts = plan.mergeCounts();
    expect(counts.added, 1);
    expect(counts.updated, 1);
    expect(counts.unchanged, 1);
    expect(counts.conflicts, 1);
    expect(plan.warnings, contains('warning from parser'));
    expect(plan.conflicts.single.name, 'Shield');
    expect(plan.conflicts.single.reason, 'modified');
    expect(plan.existingCount, 3);
    expect(plan.incomingTotal, 4);
    expect(plan.detectedSources.map((source) => source.sourceKey),
        containsAll(['phb', 'xphb']));
    final xphb = plan.detectedSources.firstWhere((s) => s.sourceKey == 'xphb');
    expect(xphb.edition, '2024');
    expect(xphb.count, 1);
  });

  test('same name from different sources coexists', () {
    final existing = _existing([
      _spell(
        'Fireball',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
    ]);
    final incoming = _incoming([
      _spell(
        'Fireball',
        meta: _importedMeta('XPHB', "Player's Handbook (2024)", edition: '2024'),
      ),
    ]);
    final plan = buildWikiImportPlan(
      incoming: incoming,
      existing: existing,
      parseWarnings: const [],
    );
    expect(plan.mergeCounts().added, 1);
    expect(plan.mergeCounts().conflicts, 0);
  });

  test('custom, legacy and modified entries are protected conflicts', () {
    final existing = _existing([
      _spell('Custom Spell', meta: WikiEntryMeta.user()),
      _spell('Legacy Spell', meta: WikiEntryMeta.legacy()),
    ]);
    final incoming = _incoming([
      _spell(
        'Custom Spell',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'Legacy Spell',
        meta: _importedMeta('XPHB', "Player's Handbook (2024)", edition: '2024'),
      ),
    ]);
    final plan = buildWikiImportPlan(
      incoming: incoming,
      existing: existing,
      parseWarnings: const [],
    );
    expect(plan.mergeCounts().conflicts, 2);
    expect(plan.mergeCounts().added, 0);
    expect(plan.conflicts.map((c) => c.reason),
        containsAll(['custom', 'legacy']));
  });

  test('duplicate identity in one file warns and keeps first', () {
    final incoming = _incoming([
      _spell(
        'Fireball',
        text: 'first',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
      _spell(
        'fireball ',
        text: 'second',
        meta: _importedMeta('PHB', "Player's Handbook (2014)"),
      ),
    ]);
    final plan = buildWikiImportPlan(
      incoming: incoming,
      existing: emptyWikiEntryMap(),
      parseWarnings: const [],
    );
    expect(plan.mergeCounts().added, 1);
    expect(plan.warnings, hasLength(1));
    expect(plan.warnings.single, contains('duplicate'));
    final item = plan.items.single;
    expect((item.entry as SpellData).text, 'first');
  });

  test('empty names are warned and skipped', () {
    final plan = buildWikiImportPlan(
      incoming: _incoming([
        _spell(
          '   ',
          meta: _importedMeta('PHB', "Player's Handbook (2014)"),
        ),
      ]),
      existing: emptyWikiEntryMap(),
      parseWarnings: const [],
    );
    expect(plan.items, isEmpty);
    expect(plan.warnings.single, contains('no name'));
  });

  test('replace counts include everything that will be written', () {
    final plan = buildWikiImportPlan(
      incoming: _incoming([
        _spell(
          'Fireball',
          meta: _importedMeta('PHB', "Player's Handbook (2014)"),
        ),
        _spell(
          'Fireball',
          meta: _importedMeta('XPHB', "Player's Handbook (2024)", edition: '2024'),
        ),
      ]),
      existing: _existing([
        _spell('Fireball', meta: WikiEntryMeta.user()),
      ]),
      parseWarnings: const [],
    );
    final merge = plan.mergeCounts();
    expect(merge.conflicts, 2);
    final replace = plan.replaceCounts();
    expect(replace.added, 2);
    expect(replace.conflicts, 0);
  });

  test('primary and additional sources are tracked separately', () {
    final plan = buildWikiImportPlan(
      incoming: _incoming([
        _spell(
          'Aid',
          meta: _importedMeta(
            'PHB',
            "Player's Handbook (2014)",
            others: const [
              WikiSourceRef(
                source: 'ERLW',
                sourceName: 'Eberron',
                edition: '2014',
                page: '54',
              ),
            ],
          ),
        ),
      ]),
      existing: emptyWikiEntryMap(),
      parseWarnings: const [],
    );
    expect(plan.detectedSources.map((s) => s.sourceKey), ['phb']);
    expect(plan.detectedSources.single.count, 1);
    expect(plan.additionalSources.map((s) => s.sourceKey), ['erlw']);
    expect(plan.additionalSources.single.count, 1);
  });

  test('secondary references do not inflate primary source counts', () {
    final plan = buildWikiImportPlan(
      incoming: _incoming([
        _spell(
          'Aid',
          meta: _importedMeta(
            'PHB',
            "Player's Handbook (2014)",
            others: const [
              WikiSourceRef(
                source: 'ERLW',
                sourceName: 'Eberron',
                edition: '2014',
                page: '54',
              ),
              WikiSourceRef(
                source: 'ERLW',
                sourceName: 'Eberron',
                edition: '2014',
                page: '55',
              ),
            ],
          ),
        ),
        _spell(
          'Shield',
          meta: _importedMeta(
            'XGE',
            "Xanathar's Guide to Everything",
            others: const [
              WikiSourceRef(
                source: 'PHB',
                sourceName: "Player's Handbook (2014)",
                edition: '2014',
                page: '1',
              ),
            ],
          ),
        ),
      ]),
      existing: emptyWikiEntryMap(),
      parseWarnings: const [],
    );
    expect(
      {for (final s in plan.detectedSources) s.sourceKey: s.count},
      {'phb': 1, 'xge': 1},
    );
    expect(
      {for (final s in plan.additionalSources) s.sourceKey: s.count},
      {'erlw': 1, 'phb': 1},
    );
  });
}
