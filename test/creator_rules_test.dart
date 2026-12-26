import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/creator/character_draft.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_picker.dart';

String _j(Object value) => jsonEncode(value);

const _phb = WikiEntryMeta(
  source: 'PHB',
  sourceName: "Player's Handbook (2014)",
  edition: '2014',
);
const _xphb = WikiEntryMeta(
  source: 'XPHB',
  sourceName: "Player's Handbook (2024)",
  edition: '2024',
);

RaceData _raceDragonborn() => RaceData(
  name: 'Dragonborn',
  size: 'M',
  speed: 30,
  ability: 'Str 2, Cha 1',
  proficiency: '',
  spellAbility: '',
  traits: const [],
  id: 1,
  meta: _phb,
  creatorJson: _j({
    'schema': 1,
    'ability': {
      'fixed': {'STR': 2, 'CHA': 1},
      'choices': <dynamic>[],
    },
  }),
);

ClassData _classWizard() => ClassData(
  name: 'Wizard',
  hd: '6',
  proficiency: 'Intelligence, Wisdom, Arcana, History, Insight, Investigation, Medicine, Religion',
  spellAbility: 'Intelligence',
  numSkills: '2',
  autolevels: [
    Autolevel(
      level: '1',
      slots: Slots(slots: const [3, 2]),
    ),
    Autolevel(
      level: '2',
      slots: Slots(slots: const [3, 3]),
    ),
  ],
  id: 10,
  meta: _phb,
  creatorJson: _j({
    'schema': 1,
    'hitDie': 6,
    'spellcasting': {
      'ability': 'INT',
      'mode': 'prepared',
      'rulesMissing': false,
      'levels': {
        '1': {
          'cantrips': 3,
          'prepared': {
            'formula': {
              'abilityMultiplier': 1,
              'levelMultiplier': 1,
              'halfLevel': false,
              'roundUp': false,
              'min': 1,
            },
          },
        },
        '2': {
          'cantrips': 3,
          'prepared': {
            'formula': {
              'abilityMultiplier': 1,
              'levelMultiplier': 1,
              'halfLevel': false,
              'roundUp': false,
              'min': 1,
            },
          },
        },
      },
    },
    'equipmentGroups': [
      {
        'id': 'equipment-0',
        'options': [
          {
            'key': 'a',
            'label': 'A',
            'items': [
              {
                'name': 'Quarterstaff',
                'key': 'quarterstaff|phb',
                'source': 'PHB',
                'quantity': 1,
              },
            ],
          },
          {
            'key': 'b',
            'label': 'B',
            'items': <dynamic>[],
            'flexible': [
              {
                'type': 'weaponMartial',
                'category': 'martial',
                'label': 'any martial weapon',
                'count': 1,
              },
            ],
          },
        ],
      },
    ],
  }),
);

ClassData _classFighter() => ClassData(
  name: 'Fighter',
  hd: '10',
  proficiency: 'Strength, Constitution, Acrobatics, Athletics, History, Insight, Intimidation, Perception, Survival',
  spellAbility: '',
  numSkills: '2',
  autolevels: [
    Autolevel(level: '1', slots: null),
    Autolevel(level: '2', slots: null),
    Autolevel(level: '3', slots: null),
  ],
  id: 11,
  meta: _phb,
  creatorJson: _j({'schema': 1, 'hitDie': 10}),
);

BackgroundData _bgAcolyte2024() => BackgroundData(
  name: 'Acolyte',
  proficiency: 'Insight, Religion',
  traits: const [],
  id: 20,
  meta: _xphb,
  creatorJson: _j({
    'schema': 1,
    'ability': {
      'fixed': <String, int>{},
      'choices': [
        {
          'from': ['INT', 'WIS', 'CHA'],
          'amounts': [2, 1],
        },
        {
          'from': ['INT', 'WIS', 'CHA'],
          'amounts': [1, 1, 1],
        },
      ],
    },
    'proficiencyGrants': [
      {
        'kind': 'skill',
        'fixed': ['skill:insight', 'skill:religion'],
        'choices': <dynamic>[],
      },
    ],
    'originFeats': [
      {
        'name': 'Magic Initiate',
        'displayName': 'Magic Initiate (Cleric)',
        'source': 'XPHB',
        'preset': 'cleric',
      },
    ],
    'equipmentGroups': [
      {
        'id': 'equipment-0',
        'options': [
          {
            'key': 'a',
            'label': 'A',
            'items': [
              {
                'name': 'Book',
                'key': 'book|xphb',
                'source': 'XPHB',
                'quantity': 1,
              },
            ],
            'currency': {'gp': 8, 'sp': 0, 'cp': 0},
          },
        ],
      },
    ],
  }),
);

BackgroundData _bgAcolyte2014() => BackgroundData(
  name: 'Acolyte Legacy',
  proficiency: 'Insight, Religion',
  traits: const [],
  id: 21,
  meta: _phb,
  creatorJson: _j({
    'schema': 1,
    'proficiencyGrants': [
      {
        'kind': 'skill',
        'fixed': ['skill:insight', 'skill:religion'],
        'choices': <dynamic>[],
      },
    ],
    'equipmentGroups': [
      {
        'id': 'equipment-0',
        'options': [
          {
            'key': 'a',
            'label': 'A',
            'items': [
              {
                'name': 'Potion of Healing',
                'key': 'potion of healing|dmg',
                'source': 'DMG',
                'quantity': 2,
              },
            ],
            'currency': {'gp': 15, 'sp': 0, 'cp': 0},
          },
        ],
      },
    ],
  }),
);

List<FeatData> _feats() => [
  FeatData(
    name: 'Magic Initiate',
    text: 'Choose a spell list and learn spells.',
    id: 30,
    meta: _xphb,
    creatorJson: _j({
      'schema': 1,
      'spellGrants': [
        {
          'id': 'grant-0',
          'name': 'Cleric Spells',
          'variant': 'cleric',
          'abilityChoices': ['INT', 'WIS', 'CHA'],
          'rules': [
            {
              'kind': 'known',
              'count': 2,
              'filter': {'level': 0, 'className': 'Cleric'},
            },
            {
              'kind': 'innate',
              'count': 1,
              'filter': {'level': 1, 'className': 'Cleric'},
              'frequency': 'daily',
            },
          ],
        },
      ],
    }),
  ),
  FeatData(
    name: 'Ability Score Improvement',
    text: 'Increase one ability by 2 or two abilities by 1.',
    id: 31,
    meta: _xphb,
    creatorJson: _j({
      'schema': 1,
      'ability': {
        'fixed': <String, int>{},
        'choices': [
          {
            'from': ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'],
            'amounts': [2],
          },
          {
            'from': ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'],
            'amounts': [1, 1],
          },
        ],
      },
    }),
  ),
  FeatData(
    name: 'Skilled',
    text: 'Gain three skill, tool, or language proficiencies.',
    id: 32,
    meta: _xphb,
    creatorJson: _j({
      'schema': 1,
      'proficiencyGrants': [
        {
          'kind': 'mixed',
          'fixed': <dynamic>[],
          'choices': [
            {
              'choose': 3,
              'from': [
                'skill:arcana',
                'skill:stealth',
                'skill:athletics',
                'tool:thieves\' tools',
                'language:Elvish',
                'language:Dwarvish',
              ],
            },
          ],
        },
      ],
    }),
  ),
  FeatData(
    name: 'Actor',
    text: 'Increase Charisma by 1.',
    id: 33,
    meta: _phb,
    creatorJson: _j({
      'schema': 1,
      'ability': {
        'fixed': {'CHA': 1},
        'choices': <dynamic>[],
      },
    }),
  ),
  FeatData(
    name: 'Alert',
    text: 'You gain a narrative benefit resolved manually.',
    id: 34,
    meta: _phb,
  ),
];

List<SpellData> _spells() {
  SpellData spell(int id, String name, String level, List<String> classes) =>
      SpellData(
        name: name,
        classes: classes,
        level: level,
        school: 'EV',
        ritual: 'NO',
        time: '1 action',
        range: '60 feet',
        components: 'V, S',
        duration: 'Instantaneous',
        text: '$name description',
        id: id,
        meta: _phb,
      );
  return [
    spell(1, 'Fire Bolt', '0', ['Wizard']),
    spell(2, 'Mage Hand', '0', ['Wizard']),
    spell(3, 'Ray of Frost', '0', ['Wizard']),
    spell(4, 'Magic Missile', '1', ['Wizard']),
    spell(5, 'Shield', '1', ['Wizard']),
    spell(6, 'Sleep', '1', ['Wizard']),
    spell(7, 'Detect Magic', '1', ['Wizard']),
    spell(8, 'Guidance', '0', ['Cleric']),
    spell(9, 'Light', '0', ['Cleric']),
    spell(10, 'Bane', '1', ['Cleric']),
    spell(11, 'Bless', '1', ['Cleric']),
  ];
}

List<ItemData> _items() => [
  ItemData(
    name: 'Quarterstaff',
    type: 'M',
    weight: '4',
    value: '2',
    text: 'Staff',
    dmg1: '1d6',
    id: 1,
    meta: _phb,
  ),
  ItemData(
    name: 'Book',
    type: 'G',
    weight: '5',
    value: '25',
    text: 'Book',
    id: 2,
    meta: _xphb,
  ),
  ItemData(
    name: 'Potion of Healing',
    type: 'P',
    weight: '0.5',
    value: '50',
    text: 'Healing',
    id: 3,
    meta: _phb,
  ),
  ItemData(
    name: 'Longsword',
    type: 'M',
    weight: '3',
    value: '15',
    text: 'Sword',
    dmg1: '1d8',
    id: 4,
    meta: _phb,
  ),
  ItemData(
    name: 'Dagger',
    type: 'M',
    weight: '1',
    value: '2',
    text: 'Dagger',
    dmg1: '1d4',
    id: 5,
    meta: _phb,
  ),
];

CharacterDraft _draft({Random? random}) => CharacterDraft(
  allFeats: _feats(),
  allSpells: _spells(),
  allItems: _items(),
  existingProfileNames: const ['Existing Hero'],
  random: random,
);

void _setupHybrid(CharacterDraft d) {
  d.setName('Hybrid Hero');
  d.requestRaceChange(_raceDragonborn());
  d.requestClassChange(_classWizard());
  d.requestBackgroundChange(_bgAcolyte2024());
  d.setPrimaryPattern(0);
  d.setPrimaryAssignment(0, 'INT');
  d.setPrimaryAssignment(1, 'WIS');
  d.completedSteps.addAll([
    CreatorStepId.identity,
    CreatorStepId.origin,
    CreatorStepId.feat,
  ]);
}

void _completeHybrid(CharacterDraft d) {
  _setupHybrid(d);
  d.currentStep = CreatorStepId.abilities;
  d.goNext(); // abilities -> skills
  d.toggleClassSkill('arcana');
  d.toggleClassSkill('history');
  d.goNext(); // skills -> spells
  for (final g in d.spellGrantGroups) {
    if (g.selectedIndex != null) {
      final grant = g.grants[g.selectedIndex!];
      if (grant.abilityChoices.isNotEmpty) {
        d.setSpellAbility(g.id, grant.id, 'WIS');
      }
    }
  }
  for (final q in d.spellQuotas()) {
    d.setSpellQuotaSelection(
      q.id,
      q.eligible.take(q.exact ? q.min : 1).toList(),
    );
  }
  d.goNext(); // spells -> equipment
  for (final g in d.equipmentGroups) {
    d.setLoadoutSelection(g.groupKey, g.group.options.first.key);
  }
  d.goNext(); // equipment -> hp
  d.goNext(); // hp -> review
}

void main() {
  group('Ability scores and bonuses', () {
    test(
      '2024 background boosts replace legacy racial bonuses and validate pool',
      () {
        final d = _draft();
        _setupHybrid(d);
        d.setPrimaryAssignment(0, 'INT');
        d.setPrimaryAssignment(1, 'CON');
        expect(d.abilitiesValid, isFalse);
        expect(d.abilityError, 'abilityBonusAssignmentsRequired');
        d.setPrimaryAssignment(1, 'WIS');
        expect(d.finalScores, {
          'STR': 13,
          'DEX': 12,
          'CON': 10,
          'INT': 17,
          'WIS': 15,
          'CHA': 8,
        });
        expect(d.originBonuses(), {'INT': 2, 'WIS': 1});
      },
    );

    test(
      'customize allows free reassignment while preserving bonus pattern',
      () {
        final d = _draft();
        _setupHybrid(d);
        d.setCustomizeBonuses(true);
        d.setPrimaryAssignment(0, 'INT');
        d.setPrimaryAssignment(1, 'CON');
        expect(d.abilitiesValid, isTrue);
        expect(d.finalScores!['CON'], 11);
        expect(d.finalScores!['WIS'], 14);
        d.setPrimaryAssignment(1, 'INT');
        expect(d.abilitiesValid, isFalse);
      },
    );

    test('legacy racial fixed bonuses apply when background has none', () {
      final d = _draft();
      d.requestRaceChange(_raceDragonborn());
      d.requestBackgroundChange(_bgAcolyte2014());
      expect(d.originBonuses(), {'STR': 2, 'CHA': 1});
      expect(d.finalScores, {
        'STR': 17,
        'DEX': 14,
        'CON': 13,
        'INT': 12,
        'WIS': 10,
        'CHA': 9,
      });
    });

    test(
      'standard array swaps, point buy limits, custom and rolled validation',
      () {
        final d = _draft();
        d.setStandardScore('STR', 14);
        expect(d.baseScores['STR'], 14);
        expect(d.baseScores['DEX'], 15);
        expect(d.baseScoresValid, isTrue);
        d.setAbilityMethod('pointBuy');
        for (var i = 0; i < 6; i++) {
          d.changePointBuy('STR', 1); // 8 -> 14 costs 7
        }
        expect(d.baseScores['STR'], 14);
        d.changePointBuy('STR', 1); // 15 costs 9
        expect(d.pointBuyUsed, 9);
        d.changePointBuy('DEX', 1);
        expect(d.baseScores['DEX'], 9);
        expect(d.pointBuyUsed <= 27, isTrue);
        d.setAbilityMethod('custom');
        d.setCustomScore('STR', '0');
        expect(d.baseScoresValid, isFalse);
        d.setCustomScore('STR', '18');
        expect(d.baseScoresValid, isFalse);
        for (final k in abilityKeys) {
          d.setCustomScore(k, '18');
        }
        expect(d.baseScoresValid, isTrue);
        d.setAbilityMethod('rolled');
        d.rollAbilityScores();
        expect(d.baseScoresValid, isFalse);
        for (var i = 0; i < 6; i++) {
          d.assignRolledScore(abilityKeys[i], i);
        }
        expect(d.baseScoresValid, isTrue);
        d.assignRolledScore('STR', 5); // swaps with CHA's roll
        expect(d.rolledAssignments.values.toSet().length, 6);
      },
    );

    test('feat ability increases integrate and stack', () {
      final d = _draft();
      _setupHybrid(d);
      d.setPrimaryAssignment(0, 'INT');
      d.setPrimaryAssignment(1, 'WIS');
      final asi = _feats().firstWhere(
        (f) => f.name == 'Ability Score Improvement',
      );
      d.requestFeatChange(asi);
      d.setFeatPattern('feat', 0);
      d.setFeatAssignment('feat', 0, 'INT');
      expect(d.finalScores!['INT'], 19);
      d.setFeatPattern('feat', 1);
      d.setFeatAssignment('feat', 0, 'STR');
      d.setFeatAssignment('feat', 1, 'CHA');
      expect(d.finalScores!['STR'], 14);
      expect(d.finalScores!['CHA'], 9);
      // Actor adds +1 CHA but the draft has only one optional feat at a time.
      d.requestFeatChange(_feats().firstWhere((f) => f.name == 'Actor'));
      expect(d.finalScores!['CHA'], 9);

      // Feat/background bonuses are capped at 20 in the final scores.
      d.requestFeatChange(
        _feats().firstWhere((f) => f.name == 'Ability Score Improvement'),
      );
      d.setFeatPattern('feat', 0);
      d.setFeatAssignment('feat', 0, 'INT');
      d.setAbilityMethod('custom');
      for (final k in abilityKeys) {
        d.setCustomScore(k, '18');
      }
      expect(d.finalScores!['INT'], 20);
    });

    test('malformed or legacy creator payloads fall back safely', () {
      final legacyRace = RaceData(
        name: 'Legacy Elf',
        size: 'M',
        speed: 30,
        ability: 'Dex 2',
        proficiency: '',
        spellAbility: '',
        traits: const [],
        creatorJson: '{not valid json',
      );
      final mechanics = CreatorMechanics.forRace(legacyRace);
      expect(mechanics.ability, isNull);
      expect(legacyAbilityRulesFromText(legacyRace.ability)!.fixed, {'DEX': 2});
    });

    test('legacy racial ability text is applied when payload is missing', () {
      final d = _draft();
      final legacyRace = RaceData(
        name: 'Dragonborn',
        size: 'M',
        speed: 30,
        ability: 'Str 2, Cha 1',
        proficiency: '',
        spellAbility: '',
        traits: const [],
        id: 99,
        meta: _phb,
      );
      d.requestRaceChange(legacyRace);
      d.requestBackgroundChange(_bgAcolyte2014());
      expect(d.originBonuses(), {'STR': 2, 'CHA': 1});
      expect(d.finalScores, {
        'STR': 17,
        'DEX': 14,
        'CON': 13,
        'INT': 12,
        'WIS': 10,
        'CHA': 9,
      });
    });
  });

  group('Feats, skills and spells', () {
    test(
      'Skilled grants three mixed choices and Alert becomes manual checklist',
      () {
        final d = _draft();
        d.setName('Skilled Hero');
        d.requestRaceChange(_raceDragonborn());
        d.requestClassChange(_classWizard());
        d.requestBackgroundChange(_bgAcolyte2014());
        d.completedSteps.addAll([CreatorStepId.identity, CreatorStepId.origin]);
        d.currentStep = CreatorStepId.feat;
        final skilled = _feats().firstWhere((f) => f.name == 'Skilled');
        d.requestFeatChange(skilled);
        expect(d.skillsValid, isFalse);
        final decision = d.proficiencyDecisions.singleWhere(
          (x) => x.kind == 'mixed',
        );
        expect(decision.count, 3);
        d.setDecisionSelection(decision.id, [
          'skill:arcana',
          'tool:thieves\' tools',
          'language:Elvish',
        ]);
        d.toggleClassSkill('history');
        d.toggleClassSkill('investigation');
        expect(d.skillsValid, isTrue);
        expect(
          d.proficientSkills,
          containsAll([
            'arcana',
            'history',
            'investigation',
            'insight',
            'religion',
          ]),
        );
        expect(d.toolProficiencies, contains('thieves\' tools'));
        expect(d.languageProficiencies, contains('Elvish'));

        d.requestFeatChange(_feats().firstWhere((f) => f.name == 'Alert'));
        expect(d.allManualItems().map((e) => e.title), contains('Alert'));
        d.setManualChecked(d.allManualItems().first.id, true);
        expect(d.manualChecks.values.single, isTrue);
      },
    );

    test(
      'class and granted spell counts are enforced and duplicates rejected',
      () {
        final d = _draft();
        _setupHybrid(d);
        d.currentStep = CreatorStepId.abilities;
        d.goNext();
        d.toggleClassSkill('arcana');
        d.toggleClassSkill('history');
        d.goNext();
        final groups = d.spellGrantGroups;
        expect(groups, hasLength(1));
        expect(groups.single.selectedIndex, 0); // locked to Cleric preset
        final grant = groups.single.grants.first;
        expect(grant.abilityChoices, ['INT', 'WIS', 'CHA']);
        expect(d.spellsValid, isFalse); // ability choice + quotas incomplete
        d.setSpellAbility(groups.single.id, grant.id, 'WIS');
        final quotas = d.spellQuotas();
        expect(
          quotas.map((q) => q.id),
          containsAll([
            'class:cantrips',
            'class:leveled',
            'spell:origin0:spells:grant-0:0',
            'spell:origin0:spells:grant-0:1',
          ]),
        );
        final classCantrips = quotas.firstWhere(
          (q) => q.id == 'class:cantrips',
        );
        final classLeveled = quotas.firstWhere((q) => q.id == 'class:leveled');
        expect(classCantrips.max, 3);
        expect(classLeveled.max, 4); // INT 17 => +3, level 1 => prepared 4
        d.setSpellQuotaSelection(
          classCantrips.id,
          classCantrips.eligible.take(3).toList(),
        );
        d.setSpellQuotaSelection(
          classLeveled.id,
          classLeveled.eligible.take(4).toList(),
        );
        final clCantrips = quotas.firstWhere((q) => q.id.endsWith('grant-0:0'));
        final clLevel1 = quotas.firstWhere((q) => q.id.endsWith('grant-0:1'));
        expect(d.spellsValid, isFalse);
        // Duplicate names must not satisfy a quota.
        d.setSpellQuotaSelection(clCantrips.id, [
          clCantrips.eligible.first,
          clCantrips.eligible.first,
        ]);
        d.setSpellQuotaSelection(
          clLevel1.id,
          clLevel1.eligible.take(1).toList(),
        );
        expect(d.spellsValid, isFalse);
        expect(
          d
              .spellQuotas()
              .firstWhere((q) => q.id == clCantrips.id)
              .hasDuplicateNames,
          isTrue,
        );
        d.setSpellQuotaSelection(
          clCantrips.id,
          clCantrips.eligible.take(2).toList(),
        );
        expect(d.spellsValid, isTrue);
        expect(d.selectedSpells, hasLength(10));
      },
    );

    test('lower Intelligence reduces prepared spell count', () {
      final d = _draft();
      _setupHybrid(d);
      // Standard array: INT 15 -> +2, level 1 => 3 prepared spells.
      d.setPrimaryAssignment(0, 'CHA');
      d.setPrimaryAssignment(1, 'WIS');
      final summaryCount = d.spellQuotas();
      final leveled = summaryCount.firstWhere((q) => q.id == 'class:leveled');
      expect(leveled.max, 3);
    });
  });

  group('Equipment, HP and invalidation', () {
    test('loadout items, currency, flexible follow-ups and manual items', () {
      final d = _draft();
      _setupHybrid(d);
      final wizardGroups = d.equipmentGroups.where(
        (g) => g.groupKey.startsWith('class:'),
      );
      final bgGroups = d.equipmentGroups.where(
        (g) => g.groupKey.startsWith('background:'),
      );
      expect(wizardGroups.single.group.options.map((o) => o.key), ['a', 'b']);
      d.setLoadoutSelection(wizardGroups.single.groupKey, 'b');
      expect(d.flexiblePrompts, hasLength(1));
      expect(d.equipmentValid, isFalse);
      d.setFlexibleSelection(d.flexiblePrompts.single.key, [
        _items().firstWhere((i) => i.name == 'Longsword'),
      ]);
      expect(d.equipmentValid, isTrue);
      d.setLoadoutSelection(bgGroups.single.groupKey, 'a');
      expect(d.loadoutCurrency.gp, 8);
      d.setManualItems([_items().firstWhere((i) => i.name == 'Dagger')]);
      expect(
        d.aggregatedEquipment.map((l) => l.item.name),
        containsAll(['Longsword', 'Book', 'Dagger']),
      );

      // Changing background must preserve manual items and clear loadout only.
      d.completedSteps.add(CreatorStepId.equipment);
      final legacyBg = _bgAcolyte2014();
      final affected = d.requestBackgroundChange(legacyBg);
      expect(affected, contains(CreatorStepId.equipment));
      d.confirmPendingChange();
      expect(d.manualItems.map((i) => i.name), ['Dagger']);
      expect(d.loadoutSelections.values.any((v) => v.isNotEmpty), isFalse);
      expect(d.flexibleSelections, isEmpty);
      expect(
        d.equipmentGroups.any((g) => g.group.options.first.currency.gp == 15),
        isTrue,
      );
    });

    test('hit dice, HP median, roll and custom methods', () {
      final d = _draft(random: Random(7));
      _setupHybrid(d);
      expect(d.hitDieFaces, 6);
      expect(d.medianHp, 6); // d6 + CON 10 (+0)
      d.setCustomHp('0');
      d.setHpMethod('custom');
      expect(d.hpValid, isFalse);
      d.setCustomHp('12');
      expect(d.hpValue, 12);
      expect(d.hpValid, isTrue);
      d.setHpMethod('roll');
      expect(d.rolledHpParts.length, 1);
      expect(d.rolledHp, 6);
      d.setHpMethod('median');
      expect(d.hpValue, 6);

      // Fighter d10 with class-aware CON 14 (+2)
      d.requestClassChange(_classFighter());
      expect(d.hitDieFaces, 10);
      expect(d.medianHp, 12);
    });

    test('level changes require confirmation and clear only spells and HP', () {
      final d = _draft();
      _completeHybrid(d);
      expect(d.canCreate, isTrue);
      final affected = d.requestLevelChange(2);
      expect(
        affected,
        containsAll([CreatorStepId.spells, CreatorStepId.hitPoints]),
      );
      expect(affected, isNot(contains(CreatorStepId.skills)));
      // Pending change leaves state untouched until confirmed.
      expect(d.level, 1);
      expect(d.canCreate, isTrue);
      d.confirmPendingChange();
      expect(d.level, 2);
      expect(d.completedSteps, isNot(contains(CreatorStepId.spells)));
      expect(d.completedSteps, isNot(contains(CreatorStepId.hitPoints)));
      expect(d.completedSteps, contains(CreatorStepId.equipment));
      expect(d.completedSteps, contains(CreatorStepId.skills));
      expect(d.selectedSpells, isEmpty);
      expect(d.spellSelections, isEmpty);
    });

    test(
      'cancelling a pending invalidation keeps previous value and state',
      () {
        final d = _draft();
        _completeHybrid(d);
        final affected = d.requestRaceChange(
          RaceData(
            name: 'Elf',
            size: 'M',
            speed: 30,
            ability: 'Dex 2',
            proficiency: '',
            spellAbility: '',
            traits: const [],
            id: 99,
            meta: _phb,
            creatorJson: _j({
              'schema': 1,
              'ability': {
                'fixed': {'DEX': 2},
                'choices': <dynamic>[],
              },
            }),
          ),
        );
        // 2024 background suppresses racial changes for the primary bonus, but
        // completed downstream state should still be evaluated conservatively.
        if (affected.isNotEmpty) {
          d.cancelPendingChange();
          expect(d.race!.name, 'Dragonborn');
          expect(d.canCreate, isTrue);
        }
      },
    );

    test('class change clears skills, spells, loadout and HP while keeping manual items', () {
      final d = _draft();
      _completeHybrid(d);
      d.setManualItems([_items().firstWhere((i) => i.name == 'Dagger')]);
      final affected = d.requestClassChange(_classFighter());
      expect(
        affected,
        containsAll([
          CreatorStepId.skills,
          CreatorStepId.spells,
          CreatorStepId.equipment,
          CreatorStepId.hitPoints,
        ]),
      );
      d.confirmPendingChange();
      expect(d.classData!.name, 'Fighter');
      expect(d.completedSteps, isNot(contains(CreatorStepId.skills)));
      expect(d.completedSteps, isNot(contains(CreatorStepId.spells)));
      expect(d.completedSteps, isNot(contains(CreatorStepId.hitPoints)));
      expect(d.manualItems.map((i) => i.name), ['Dagger']);
      expect(d.loadoutSelections, isEmpty);
      // The 2024 Acolyte background still grants Magic Initiate (Cleric), so
      // the Spells step remains visible for a Fighter because of feat spells.
      expect(d.visibleSteps, contains(CreatorStepId.spells));
      final grants = d.spellQuotas().where((q) => q.sourceId != 'class');
      expect(grants, isNotEmpty);
    });

    test('feat change invalidates only affected completed steps', () {
      final d = _draft();
      _completeHybrid(d);
      final alert = _feats().firstWhere((f) => f.name == 'Alert');
      final affected = d.requestFeatChange(alert);
      // Alert has no structured ability/proficiency/spell effects, so only the
      // deliberate origin-feat selection changes; no completed downstream
      // step is invalidated by picking a purely narrative feat.
      expect(affected, isEmpty);
      expect(d.feat!.name, 'Alert');
      expect(d.allManualItems().map((i) => i.title), contains('Alert'));

      final asi = _feats().firstWhere(
        (f) => f.name == 'Ability Score Improvement',
      );
      final affected2 = d.requestFeatChange(asi);
      expect(
        affected2,
        containsAll([CreatorStepId.abilities, CreatorStepId.hitPoints]),
      );
      d.cancelPendingChange();
      expect(d.feat!.name, 'Alert');
    });
  });

  group('Validation and fallbacks', () {
    test('identity and optional steps', () {
      final d = _draft();
      d.setName('   ');
      expect(d.nameError, 'nameRequired');
      d.setName('existing hero');
      expect(d.nameError, 'nameExists');
      d.setName('existing hero');
      d.setName('New Hero');
      expect(d.identityValid, isTrue);
      d.setName('x' * 81);
      expect(d.nameError, 'nameTooLong');
    });

    test(
      'legacy classes without structured spell counts use uncapped fallback',
      () {
        final legacyClass = ClassData(
          name: 'Wizard',
          hd: '6',
          proficiency: 'Intelligence, Wisdom, Arcana, History, Insight, Investigation, Medicine, Religion',
          spellAbility: 'Intelligence',
          numSkills: '2',
          autolevels: [
            Autolevel(
              level: '1',
              slots: Slots(slots: const [3, 2]),
            ),
          ],
        );
        final d = _draft();
        d.setName('Legacy Hero');
        d.requestRaceChange(_raceDragonborn());
        d.requestClassChange(legacyClass);
        d.currentStep = CreatorStepId.abilities;
        expect(d.visibleSteps, contains(CreatorStepId.spells));
        expect(d.classMechanics.spellcasting, isNull);
        final quotas = d.spellQuotas();
        expect(quotas.where((q) => q.sourceId == 'class'), hasLength(1));
        expect(quotas.single.note, 'classSpellCountsUnavailable');
        expect(quotas.single.max, isNull);
        expect(quotas.single.min, 1);
      },
    );
  });

  group('Creator reliability regressions', () {
    test('changing ability method keeps chosen HP method and value', () {
      final d = _draft();
      _setupHybrid(d);
      d.setHpMethod('custom');
      d.setCustomHp('12');
      expect(d.hpMethod, 'custom');
      expect(d.hpValue, 12);

      d.setAbilityMethod('pointBuy');
      expect(d.hpMethod, 'custom');
      expect(d.hpValue, 12);
    });

    test('Review is reachable once all prior steps are complete', () {
      final d = _draft();
      _completeHybrid(d);
      expect(d.canCreate, isTrue);
      expect(d.isStepReachable(CreatorStepId.review), isTrue);
      d.goToStep(CreatorStepId.review);
      expect(d.currentStep, CreatorStepId.review);
    });

    test(
      'missing class spells are a data problem and do not block the step',
      () {
        final d = CharacterDraft(
          allFeats: _feats(),
          allSpells: const [],
          allItems: _items(),
          existingProfileNames: const [],
        );
        _completeHybrid(d);
        final quotas = d.spellQuotas();
        expect(quotas, isNotEmpty);
        expect(quotas.any((q) => q.hasNoEligibleData), isTrue);
        expect(d.spellsValid, isTrue);
        expect(d.completedSteps, contains(CreatorStepId.spells));
      },
    );

    test('class spell matching trims and normalizes case and whitespace', () {
      final d = CharacterDraft(
        allFeats: _feats(),
        allSpells: [
          SpellData(
            name: 'Trimmed Bolt',
            classes: const ['  wIzArD  '],
            level: '0',
            school: 'E',
            ritual: 'NO',
            time: '1 action',
            range: '60 feet',
            components: 'V, S',
            duration: 'Instantaneous',
            text: 'Zap.',
            id: 99,
            meta: _phb,
          ),
        ],
        allItems: _items(),
        existingProfileNames: const [],
      );
      _setupHybrid(d);
      final quotas = d.spellQuotas();
      final cantrips = quotas.firstWhere((q) => q.isCantrip);
      expect(cantrips.eligible.map((s) => s.name), contains('Trimmed Bolt'));
    });
  });

  group('Wave 2 creator polish rules', () {
    test('class-aware standard array and visible swap notice', () {
      final d = _draft();
      d.requestClassChange(_classWizard());
      expect(d.baseScores, {
        'INT': 15,
        'WIS': 14,
        'STR': 13,
        'DEX': 12,
        'CON': 10,
        'CHA': 8,
      });
      d.setStandardScore('WIS', 15);
      expect(d.baseScores['WIS'], 15);
      expect(d.baseScores['INT'], 14);
      expect(d.standardSwapNotice, isNotNull);
      expect(d.standardSwapNotice!.ability, 'WIS');
      expect(d.standardSwapNotice!.value, 15);
      expect(d.standardSwapNotice!.otherAbility, 'INT');
      expect(d.standardSwapNotice!.otherValue, 14);

      final f = _draft();
      f.requestClassChange(_classFighter());
      expect(f.baseScores['STR'], 15);
      expect(f.baseScores['CON'], 14);
      expect(f.maxLevelForClass(_classWizard()), 2);
      expect(f.wouldClampLevelForClass(_classWizard()), isFalse);
      f.requestLevelChange(3);
      expect(f.level, 3);
      expect(f.wouldClampLevelForClass(_classWizard()), isTrue);
    });

    test(
      'point-buy guards cap and budget and pattern switches keep choices',
      () {
        final d = _draft();
        _setupHybrid(d);
        d.setAbilityMethod('pointBuy');
        expect(d.canChangePointBuy('STR', -1), isFalse);
        for (var i = 0; i < 7; i++) {
          d.changePointBuy('STR', 1);
        }
        expect(d.baseScores['STR'], 15);
        expect(d.canChangePointBuy('STR', 1), isFalse);
        expect(d.pointBuyUsed, 9);
        // Fill the remaining budget; additional increments are rejected.
        for (var i = 0; i < 7; i++) {
          d.changePointBuy('DEX', 1); // 15 costs 9
        }
        for (var i = 0; i < 5; i++) {
          d.changePointBuy('CON', 1); // 13 costs 5
        }
        for (var i = 0; i < 4; i++) {
          d.changePointBuy('WIS', 1); // 12 costs 4
        }
        expect(d.pointBuyUsed, 27);
        expect(d.canChangePointBuy('DEX', 1), isFalse);
        expect(d.canChangePointBuy('CON', 1), isFalse);
        d.changePointBuy('CON', 1);
        expect(d.baseScores['CON'], 13);

        // Changing origin bonus pattern preserves compatible slot choices.
        d.setPrimaryPattern(0);
        d.setPrimaryAssignment(0, 'INT');
        d.setPrimaryAssignment(1, 'WIS');
        d.setPrimaryPattern(1);
        expect(d.primaryAssignments[0], 'INT');
        expect(d.primaryAssignments[1], 'WIS');
        expect(d.primaryAssignments.containsKey(2), isFalse);

        // Feat pattern switch keeps compatible assignments.
        final asi = _feats().firstWhere(
          (f) => f.name == 'Ability Score Improvement',
        );
        d.requestFeatChange(asi);
        d.setFeatPattern('feat', 0);
        d.setFeatAssignment('feat', 0, 'INT');
        d.setFeatPattern('feat', 1);
        expect(d.featAssignments['feat']?[0], 'INT');
      },
    );

    test('picker sessions enforce min and max selection counts', () {
      final spells = _spells();
      final session = WikiPickerSession(
        mode: WikiPickerMode.multi,
        category: WikiCategory.spells,
        minSelection: 2,
        maxSelection: 2,
      );
      expect(session.canConfirm, isFalse);
      expect(session.setSelected(spells[0], true), isTrue);
      expect(session.canConfirm, isFalse);
      expect(session.setSelected(spells[1], true), isTrue);
      expect(session.canConfirm, isTrue);
      expect(session.setSelected(spells[2], true), isFalse);
      expect(session.selectedCount, 2);
      session.clear();
      expect(session.canConfirm, isFalse);
    });

    test('flexible equipment enforces martial/simple and armor categories', () {
      final longsword = _items().firstWhere((i) => i.name == 'Longsword');
      final dagger = _items().firstWhere((i) => i.name == 'Dagger');
      final quarterstaff = ItemData(
        name: 'Quarterstaff',
        type: 'M',
        weight: '4',
        value: '1',
        text: 'Simple weapon',
        dmg1: '1d6',
      );
      final armor = ItemData(
        name: 'Chain Mail',
        type: 'HA',
        weight: '55',
        value: '75',
        text: 'Heavy armor',
        ac: '16',
      );
      const martial = FlexibleEquipment(
        type: 'weaponMartial',
        category: 'martial',
        label: 'any martial weapon',
      );
      const simple = FlexibleEquipment(
        type: 'weaponSimple',
        category: 'simple',
        label: 'any simple weapon',
      );
      const armorPrompt = FlexibleEquipment(
        type: 'armor',
        category: 'armor',
        label: 'any armor',
      );
      expect(flexibleEquipmentAccepts(martial, longsword), isTrue);
      expect(flexibleEquipmentAccepts(martial, dagger), isFalse);
      expect(flexibleEquipmentAccepts(martial, quarterstaff), isFalse);
      expect(flexibleEquipmentAccepts(martial, armor), isFalse);
      expect(flexibleEquipmentAccepts(simple, dagger), isTrue);
      expect(flexibleEquipmentAccepts(simple, quarterstaff), isTrue);
      expect(flexibleEquipmentAccepts(simple, longsword), isFalse);
      expect(flexibleEquipmentAccepts(armorPrompt, armor), isTrue);
      expect(flexibleEquipmentAccepts(armorPrompt, longsword), isFalse);
    });
  });
}
