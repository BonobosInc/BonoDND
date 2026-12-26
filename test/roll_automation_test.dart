import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/database_migrations.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_database_manager.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_xml_codec.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/views/dice/dice_tray_controller.dart';

CharacterRollSnapshot _snapshot({
  int level = 5,
  int str = 16,
  int dex = 14,
  int intScore = 18,
  int prof = 3,
  int spellSaveDc = 0,
  Map<String, dynamic> proficiencies = const {},
}) {
  return CharacterRollSnapshot(
    stats: {
      Defines.statLevel: level,
      Defines.statSTR: str,
      Defines.statDEX: dex,
      Defines.statINT: intScore,
      Defines.statProficiencyBonus: prof,
      Defines.statSpellSaveDC: spellSaveDc,
    },
    saves: const {},
    skills: const [],
    info: const {Defines.infoSpellcastingAbility: 'Intelligence'},
    proficiencies: proficiencies,
  );
}

Map<String, dynamic> _weaponRow({
  String name = 'Weapon',
  String damage = '',
  String bonus = '',
  String attribute = '',
  String properties = '',
  String description = '',
  String reach = '5 ft',
  Map<String, dynamic>? automation,
}) {
  return {
    'ID': 1,
    Defines.weaponName: name,
    Defines.weaponDamage: damage,
    Defines.weaponBonus: bonus,
    Defines.weaponAttr: attribute,
    Defines.weaponProperties: properties,
    Defines.weaponDescription: description,
    Defines.weaponReach: reach,
    if (automation != null) 'automation': jsonEncode(automation),
  };
}

Map<String, dynamic> _spellRow({
  String name = 'Spell',
  int level = 1,
  String description = '',
  Map<String, dynamic>? automation,
}) {
  return {
    'ID': 1,
    'spellname': name,
    'level': level,
    'description': description,
    if (automation != null) 'automation': jsonEncode(automation),
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Weapon automatic setup', () {
    test('Finesse picks the better of STR/DEX and ranged picks DEX', () {
      final finesse = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d4',
          properties: 'Finesse',
          automation: const {
            'schema': 1,
            'kind': 'weapon',
            'dmg1': '1d4',
            'properties': ['F'],
          },
        ),
        _snapshot(str: 16, dex: 18),
      )!;
      expect(finesse.attackAbility, 'DEX');
      expect(finesse.damageAbility, 'DEX');
      expect(finesse.attackProficient, isTrue);

      final strFinesse = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d4',
          properties: 'Finesse',
          automation: const {
            'kind': 'weapon',
            'dmg1': '1d4',
            'properties': ['F'],
          },
        ),
        _snapshot(str: 20, dex: 14),
      )!;
      expect(strFinesse.attackAbility, 'STR');

      final ranged = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d8',
          reach: '150/600 ft',
          automation: const {
            'kind': 'weapon',
            'weaponType': 'R',
            'dmg1': '1d8',
            'properties': ['A', '2H'],
          },
        ),
        _snapshot(str: 20, dex: 14),
      )!;
      expect(ranged.attackAbility, 'DEX');
      expect(ranged.damageAbility, 'DEX');

      final storedAttribute = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d4',
          attribute: 'STR',
          properties: 'Finesse',
          automation: const {
            'kind': 'weapon',
            'weaponType': 'M',
            'dmg1': '1d4',
            'properties': ['F'],
          },
        ),
        _snapshot(str: 10, dex: 20),
      )!;
      expect(storedAttribute.attackAbility, 'STR');
      expect(storedAttribute.damageAbility, 'STR');

      final melee = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d8',
          automation: const {
            'kind': 'weapon',
            'weaponType': 'M',
            'dmg1': '1d8',
          },
        ),
        _snapshot(str: 14, dex: 20),
      )!;
      expect(melee.attackAbility, 'STR');
      expect(melee.damageAbility, 'STR');
    });

    test('proficiency follows sheet matches and errs toward proficient', () {
      const simpleOnly = {
        Defines.profSimpleWeapon: '1',
        Defines.profMartialWeapon: '',
        Defines.profWeaponList: 'daggers',
      };
      final simple = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d4',
          automation: const {
            'kind': 'weapon',
            'category': 'simple',
            'dmg1': '1d4',
          },
        ),
        _snapshot(proficiencies: simpleOnly),
      )!;
      expect(simple.attackProficient, isTrue);

      final matchByName = buildAutomaticWeaponRollSetup(
        _weaponRow(
          name: 'Dagger +1',
          damage: '1d4',
          automation: const {
            'kind': 'weapon',
            'category': 'martial',
            'dmg1': '1d4',
          },
        ),
        _snapshot(proficiencies: simpleOnly),
      )!;
      expect(matchByName.attackProficient, isTrue);

      final missing = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d8',
          automation: const {
            'kind': 'weapon',
            'category': 'martial',
            'dmg1': '1d8',
          },
        ),
        _snapshot(proficiencies: const {}),
      )!;
      expect(missing.attackProficient, isTrue);

      final explicitNo = buildAutomaticWeaponRollSetup(
        _weaponRow(
          damage: '1d8',
          automation: const {
            'kind': 'weapon',
            'category': 'martial',
            'dmg1': '1d8',
          },
        ),
        _snapshot(proficiencies: const {Defines.profMartialWeapon: '0'}),
      )!;
      expect(explicitNo.attackProficient, isFalse);
    });

    test(
      'enhancement adds to attack and damage only when Attack Bonus is empty',
      () {
        final auto = buildAutomaticWeaponRollSetup(
          _weaponRow(
            damage: '1d8',
            automation: const {
              'kind': 'weapon',
              'category': 'martial',
              'dmg1': '1d8',
              'bonusAttack': 1,
              'bonusDamage': 1,
            },
          ),
          _snapshot(),
        )!;
        expect(auto.attackBonus, 1);
        expect(auto.damageBonus, 1);
        expect(auto.damageGroups.single.count, 1);
        expect(auto.damageGroups.single.type, DiceType.d8);

        final stored = buildAutomaticWeaponRollSetup(
          _weaponRow(
            damage: '1d8',
            bonus: '+2',
            automation: const {
              'kind': 'weapon',
              'dmg1': '1d8',
              'bonusAttack': 1,
              'bonusDamage': 1,
            },
          ),
          _snapshot(),
        )!;
        expect(stored.attackBonus, 2);
        expect(stored.damageBonus, 0);
        expect(stored.attackProficient, isTrue);
      },
    );

    test(
      'versatile weapons default one-handed and toggle in the tray',
      () async {
        final auto = buildAutomaticWeaponRollSetup(
          _weaponRow(
            name: 'Battleaxe',
            damage: '1d8',
            automation: const {
              'kind': 'weapon',
              'category': 'martial',
              'dmg1': '1d8',
              'dmg2': '1d10',
              'properties': ['V'],
            },
          ),
          _snapshot(),
        )!;
        expect(auto.twoHanded, isFalse);
        expect(auto.damageGroups.single.type, DiceType.d8);
        expect(auto.alternateDamageGroups.single.type, DiceType.d10);

        final storage = InMemoryRollStorage();
        final controller = DiceTrayController(
          DiceTrayLaunch(
            kind: DiceTrayKind.weapon,
            storage: storage,
            snapshot: _snapshot(),
            weaponSetup: auto,
            automaticWeaponSetup: auto,
            sourceId: 7,
            contextName: 'Battleaxe',
          ),
        );
        addTearDown(controller.dispose);
        expect(controller.hasVersatileWeapon, isTrue);
        expect(controller.isAutomaticSetup, isTrue);
        expect(controller.weaponSetup.damageGroups.single.type, DiceType.d8);

        controller.setWeaponTwoHanded(true);
        expect(controller.weaponSetup.twoHanded, isTrue);
        expect(controller.weaponSetup.damageGroups.single.type, DiceType.d10);
        expect(controller.isAutomaticSetup, isTrue);

        await controller.saveSetupIfNeeded(includeAutomatic: true);
        expect(controller.setupSaved, isTrue);
        expect(controller.canResetToAutomatic, isTrue);
        final saved = WeaponRollSetup.fromJson(
          (await storage.loadRollSetup(RollSetupKind.weapon, 7))!,
        );
        expect(saved.twoHanded, isTrue);
        expect(saved.damageGroups.single.type, DiceType.d10);
        expect(saved.alternateDamageGroups.single.type, DiceType.d8);

        await controller.resetSetupToAutomatic();
        expect(await storage.loadRollSetup(RollSetupKind.weapon, 7), isNull);
        expect(controller.setupSaved, isFalse);
        expect(controller.isAutomaticSetup, isTrue);
        expect(controller.weaponSetup.twoHanded, isFalse);
        expect(controller.weaponSetup.damageGroups.single.type, DiceType.d8);
      },
    );

    test('legacy weapon descriptions still produce automatic defaults', () {
      final legacy = buildAutomaticWeaponRollSetup(
        _weaponRow(
          name: 'Battleaxe +1',
          damage: '1d8',
          properties: 'Versatile',
          description: 'Versatile: 1d10\n\nProficiency: martial, battleaxe\n\nYou have a +1 bonus to attack and damage rolls made with this magic weapon.',
        ),
        _snapshot(),
      )!;
      expect(legacy.attackBonus, 1);
      expect(legacy.damageBonus, 1);
      expect(legacy.alternateDamageGroups.single.type, DiceType.d10);
      expect(legacy.attackProficient, isTrue);
    });
  });

  group('Spell automatic setup', () {
    test('attack spells enable attack; healing adds spellcasting modifier', () {
      final attack = buildSpellRollAutomation(
        _spellRow(
          name: 'Guiding Bolt',
          level: 1,
          automation: const {
            'kind': 'spell',
            'attack': true,
            'primary': {'kind': 'damage', 'formula': '4d6'},
            'upcast': {'increment': '1d6', 'slotStep': 1},
          },
        ),
        _snapshot(),
      )!;
      final attackSetup = attack.setupAt(1);
      expect(attackSetup.attackEnabled, isTrue);
      expect(attackSetup.damageEnabled, isTrue);
      expect(attackSetup.damageGroups.single.count, 4);
      expect(attackSetup.damageGroups.single.type, DiceType.d6);
      expect(attackSetup.addSpellcastingModifier, isFalse);
      expect(isSpellRollSetupUsable(attackSetup), isTrue);

      final healing = buildSpellRollAutomation(
        _spellRow(
          name: 'Cure Wounds',
          level: 1,
          automation: const {
            'kind': 'spell',
            'attack': false,
            'primary': {
              'kind': 'healing',
              'formula': '1d8',
              'addSpellcastingModifier': true,
            },
            'upcast': {'increment': '1d8', 'slotStep': 1},
          },
        ),
        _snapshot(),
      )!;
      final heal = healing.setupAt(1);
      expect(heal.attackEnabled, isFalse);
      expect(heal.damageEnabled, isTrue);
      expect(heal.addSpellcastingModifier, isTrue);
      final snapshot = _snapshot();
      final expression = snapshot.spellDamage(heal);
      expect(expression.groups.single.type, DiceType.d8);
      expect(expression.modifier, 4); // INT 18 modifier
      expect(expression.modifierSources.single.key, 'spellcastingAbility');
    });

    test('saving-throw spells stay non-attack and derive save DC', () {
      final automation = buildSpellRollAutomation(
        _spellRow(
          name: 'Fireball',
          level: 3,
          automation: const {
            'kind': 'spell',
            'attack': false,
            'saveAbilities': ['dexterity'],
            'primary': {'kind': 'damage', 'formula': '8d6'},
            'upcast': {'increment': '1d6', 'slotStep': 1},
          },
        ),
        _snapshot(),
      )!;
      final setup = automation.setupAt(3);
      expect(setup.attackEnabled, isFalse);
      expect(setup.damageEnabled, isTrue);
      expect(setup.damageGroups.single.count, 8);
      expect(automation.saveAbilities, ['dexterity']);
      expect(_snapshot().spellSaveDc, 15);
      expect(_snapshot(spellSaveDc: 17).spellSaveDc, 17);
    });

    test('cantrip scaling picks dice for character level 5, 11 and 17', () {
      Map<String, dynamic> row() => _spellRow(
        name: 'Fire Bolt',
        level: 0,
        automation: const {
          'kind': 'spell',
          'attack': true,
          'primary': {'kind': 'damage', 'formula': '1d10'},
          'cantripScaling': {
            '1': '1d10',
            '5': '2d10',
            '11': '3d10',
            '17': '4d10',
          },
        },
      );
      expect(
        buildSpellRollAutomation(
          row(),
          _snapshot(level: 1),
        )!.setupAt(0).damageGroups.single.count,
        1,
      );
      expect(
        buildSpellRollAutomation(
          row(),
          _snapshot(level: 5),
        )!.setupAt(0).damageGroups.single.count,
        2,
      );
      expect(
        buildSpellRollAutomation(
          row(),
          _snapshot(level: 11),
        )!.setupAt(0).damageGroups.single.count,
        3,
      );
      expect(
        buildSpellRollAutomation(
          row(),
          _snapshot(level: 17),
        )!.setupAt(0).damageGroups.single.count,
        4,
      );
    });

    test('upcasting scales through level 9 without spending slots', () async {
      final fireball = buildSpellRollAutomation(
        _spellRow(
          name: 'Fireball',
          level: 3,
          automation: const {
            'kind': 'spell',
            'attack': false,
            'saveAbilities': ['dexterity'],
            'primary': {'kind': 'damage', 'formula': '8d6'},
            'upcast': {'increment': '1d6', 'slotStep': 1},
          },
        ),
        _snapshot(),
      )!;
      expect(fireball.castLevels, [3, 4, 5, 6, 7, 8, 9]);
      expect(fireball.setupAt(3).damageGroups.single.count, 8);
      expect(fireball.setupAt(4).damageGroups.single.count, 9);
      expect(fireball.setupAt(9).damageGroups.single.count, 14);

      final healing = buildSpellRollAutomation(
        _spellRow(
          name: 'Cure Wounds',
          level: 1,
          automation: const {
            'kind': 'spell',
            'primary': {
              'kind': 'healing',
              'formula': '1d8',
              'addSpellcastingModifier': true,
            },
            'upcast': {'increment': '1d8', 'slotStep': 1},
          },
        ),
        _snapshot(),
      )!;
      expect(healing.castLevels, [1, 2, 3, 4, 5, 6, 7, 8, 9]);
      final levelTwo = healing.setupAt(2);
      expect(levelTwo.damageGroups.single.count, 2);
      expect(levelTwo.addSpellcastingModifier, isTrue);
      expect(_snapshot().spellDamage(levelTwo).modifier, 4);

      final spiritual = buildSpellRollAutomation(
        _spellRow(
          name: 'Spiritual Weapon',
          level: 2,
          automation: const {
            'kind': 'spell',
            'attack': true,
            'primary': {
              'kind': 'damage',
              'formula': '1d8',
              'addSpellcastingModifier': true,
            },
            'upcast': {'increment': '1d8', 'slotStep': 2},
          },
        ),
        _snapshot(),
      )!;
      expect(spiritual.setupAt(3).damageGroups.single.count, 1);
      expect(spiritual.setupAt(4).damageGroups.single.count, 2);
      expect(spiritual.setupAt(6).damageGroups.single.count, 3);

      // The controller changes the selected cast level without touching slots.
      final storage = InMemoryRollStorage();
      final controller = DiceTrayController(
        DiceTrayLaunch(
          kind: DiceTrayKind.spell,
          storage: storage,
          snapshot: _snapshot(),
          spellSetup: fireball.setupAt(3),
          automaticSpellSetup: fireball.setupAt(3),
          spellAutomation: fireball,
          sourceId: 12,
          contextName: 'Fireball',
        ),
      );
      addTearDown(controller.dispose);
      expect(controller.spellCastLevels, [3, 4, 5, 6, 7, 8, 9]);
      controller.setSpellCastLevel(4);
      expect(controller.spellCastLevel, 4);
      expect(controller.spellSetup.damageGroups.single.count, 9);
      expect(controller.isAutomaticSetup, isTrue);
      expect(await storage.loadRollSetup(RollSetupKind.spell, 12), isNull);
    });

    test('complex multi-ray spells keep the per-hit formula', () {
      final ray = buildSpellRollAutomation(
        _spellRow(
          name: 'Scorching Ray',
          level: 2,
          automation: const {
            'kind': 'spell',
            'attack': true,
            'primary': {'kind': 'damage', 'formula': '2d6'},
          },
        ),
        _snapshot(),
      )!;
      expect(ray.hasUpcast, isFalse);
      expect(ray.setupAt(2).damageGroups.single.count, 2);
      expect(ray.setupAt(2).damageGroups.single.type, DiceType.d6);
    });

    test('utility spells stay unconfigured', () {
      final utility = buildSpellRollAutomation(
        _spellRow(
          name: 'Light',
          level: 0,
          description: 'The object sheds bright light in a 20-foot radius.',
        ),
        _snapshot(),
      );
      expect(utility, isNull);
    });

    test(
      'legacy descriptions drive fallback attack, save, healing and scaling',
      () {
        final attack = buildSpellRollAutomation(
          _spellRow(
            name: 'Guiding Bolt',
            description: 'Make a ranged spell attack against the target. On a hit, the target takes 4d6 radiant damage.',
          ),
          _snapshot(),
        )!;
        final attackSetup = attack.setupAt(1);
        expect(attackSetup.attackEnabled, isTrue);
        expect(attackSetup.damageEnabled, isTrue);
        expect(attackSetup.damageGroups.single.count, 4);
        expect(attackSetup.damageGroups.single.type, DiceType.d6);

        final save = buildSpellRollAutomation(
          _spellRow(
            name: 'Burning Hands',
            description: 'Each creature must make a Dexterity saving throw. A creature takes 3d6 fire damage on a failed save.',
          ),
          _snapshot(),
        )!;
        expect(save.setupAt(1).attackEnabled, isFalse);
        expect(save.saveAbilities, ['dexterity']);
        expect(save.setupAt(1).damageGroups.single.count, 3);

        final healing = buildSpellRollAutomation(
          _spellRow(
            name: 'Cure Wounds',
            description: 'A creature you touch regains a number of hit points equal to 1d8 + your spellcasting ability modifier.',
          ),
          _snapshot(),
        )!;
        final healSetup = healing.setupAt(1);
        expect(healSetup.damageEnabled, isTrue);
        expect(healSetup.addSpellcastingModifier, isTrue);
        expect(_snapshot().spellDamage(healSetup).modifier, 4);

        final cantrip = buildSpellRollAutomation(
          _spellRow(
            name: 'Fire Bolt',
            level: 0,
            description: "Make a ranged spell attack. On a hit, it takes 1d10 fire damage. This spell's damage increases by 1d10 when you reach 5th level (2d10), 11th level (3d10), and 17th level (4d10).",
          ),
          _snapshot(level: 11),
        )!;
        expect(cantrip.setupAt(0).damageGroups.single.count, 3);
      },
    );
  });

  group('Override precedence', () {
    test(
      'manual saved setup wins, empty setup ignored, reset restores auto',
      () async {
        final auto = buildAutomaticWeaponRollSetup(
          _weaponRow(
            damage: '1d8',
            automation: const {
              'kind': 'weapon',
              'dmg1': '1d8',
              'bonusAttack': 1,
            },
          ),
          _snapshot(),
        )!;
        final storage = InMemoryRollStorage();
        final saved = WeaponRollSetup(
          attackAbility: 'DEX',
          attackProficient: false,
          attackBonus: 9,
          damageAbility: 'DEX',
          damageBonus: 0,
          damageGroups: const [DiceGroup(type: DiceType.d4, count: 1)],
        );
        await storage.saveRollSetup(RollSetupKind.weapon, 3, saved.toJson());

        final controller = DiceTrayController(
          DiceTrayLaunch(
            kind: DiceTrayKind.weapon,
            storage: storage,
            snapshot: _snapshot(),
            weaponSetup: saved,
            automaticWeaponSetup: auto,
            sourceId: 3,
            setupSaved: true,
            contextName: 'Weapon',
          ),
        );
        addTearDown(controller.dispose);
        expect(controller.isAutomaticSetup, isFalse);
        expect(controller.setupSaved, isTrue);
        expect(controller.canResetToAutomatic, isTrue);
        expect(controller.weaponSetup.attackBonus, 9);
        expect(controller.weaponSetup.damageGroups.single.type, DiceType.d4);
        // Stats changing do not modify the saved override.
        expect(controller.currentExpression.supportsRollMode, isTrue);
        controller.setAction(DiceTrayAction.secondary);
        expect(controller.currentExpression.groups.single.type, DiceType.d4);

        await controller.resetSetupToAutomatic();
        expect(await storage.loadRollSetup(RollSetupKind.weapon, 3), isNull);
        expect(controller.isAutomaticSetup, isTrue);
        expect(controller.setupSaved, isFalse);
        expect(controller.canResetToAutomatic, isFalse);
        expect(controller.weaponSetup.attackBonus, 1);
        expect(controller.weaponSetup.damageGroups.single.type, DiceType.d8);
      },
    );

    test('manual override for spells preserves user choices', () async {
      final auto = buildSpellRollAutomation(
        _spellRow(
          level: 3,
          automation: const {
            'kind': 'spell',
            'attack': false,
            'primary': {'kind': 'damage', 'formula': '8d6'},
            'upcast': {'increment': '1d6', 'slotStep': 1},
          },
        ),
        _snapshot(),
      )!;
      final storage = InMemoryRollStorage();
      final saved = const SpellRollSetup(
        attackEnabled: false,
        damageEnabled: true,
        damageBonus: 2,
        damageGroups: [DiceGroup(type: DiceType.d4, count: 2)],
      );
      await storage.saveRollSetup(RollSetupKind.spell, 9, saved.toJson());
      final controller = DiceTrayController(
        DiceTrayLaunch(
          kind: DiceTrayKind.spell,
          storage: storage,
          snapshot: _snapshot(),
          spellSetup: saved,
          automaticSpellSetup: auto.setupAt(3),
          spellAutomation: auto,
          sourceId: 9,
          setupSaved: true,
          contextName: 'Spell',
        ),
      );
      addTearDown(controller.dispose);
      expect(controller.isAutomaticSetup, isFalse);
      expect(controller.spellSetup.damageGroups.single.type, DiceType.d4);
      // Cast level delta still applies to the manual override.
      controller.setSpellCastLevel(4);
      expect(controller.setupDirty, isTrue);
      expect(
        controller.spellSetup.damageGroups
            .where((group) => group.type == DiceType.d4)
            .single
            .count,
        2,
      );
      expect(
        controller.spellSetup.damageGroups
            .where((group) => group.type == DiceType.d6)
            .single
            .count,
        1,
      );

      await controller.resetSetupToAutomatic();
      expect(controller.isAutomaticSetup, isTrue);
      expect(controller.spellCastLevel, 3);
      expect(controller.spellSetup.damageGroups.single.type, DiceType.d6);
      expect(controller.spellSetup.damageGroups.single.count, 8);
    });

    test(
      'reopened upcast spell setup keeps its cast level and avoids double dice',
      () async {
        final auto = buildSpellRollAutomation(
          _spellRow(
            level: 3,
            automation: const {
              'kind': 'spell',
              'attack': false,
              'primary': {'kind': 'damage', 'formula': '8d6'},
              'upcast': {'increment': '1d6', 'slotStep': 1},
            },
          ),
          _snapshot(),
        )!;
        final storage = InMemoryRollStorage();
        final first = DiceTrayController(
          DiceTrayLaunch(
            kind: DiceTrayKind.spell,
            storage: storage,
            snapshot: _snapshot(),
            spellSetup: auto.setupAt(3),
            automaticSpellSetup: auto.setupAt(3),
            spellAutomation: auto,
            sourceId: 9,
            contextName: 'Fireball',
          ),
        );
        addTearDown(first.dispose);
        first.setSpellCastLevel(5);
        expect(first.spellSetup.damageGroups.single.count, 10);
        await first.saveSetupIfNeeded(includeAutomatic: true);
        final saved = SpellRollSetup.fromJson(
          (await storage.loadRollSetup(RollSetupKind.spell, 9))!,
        );
        expect(saved.castLevel, 5);

        final reopened = DiceTrayController(
          DiceTrayLaunch(
            kind: DiceTrayKind.spell,
            storage: storage,
            snapshot: _snapshot(),
            spellSetup: saved,
            automaticSpellSetup: auto.setupAt(3),
            spellAutomation: auto,
            sourceId: 9,
            setupSaved: true,
            contextName: 'Fireball',
          ),
        );
        addTearDown(reopened.dispose);
        expect(reopened.spellCastLevel, 5);
        expect(reopened.spellSetup.damageGroups.single.count, 10);
        reopened.setSpellCastLevel(6);
        expect(reopened.spellSetup.damageGroups.single.count, 11);
        reopened.setSpellCastLevel(4);
        expect(reopened.spellSetup.damageGroups.single.count, 9);

        // Legacy saves without a persisted cast level still infer an exact
        // automatic upcast setup instead of applying the delta twice.
        final legacySaved = SpellRollSetup.fromJson(auto.setupAt(5).toJson());
        expect(legacySaved.castLevel, isNull);
        final legacyReopened = DiceTrayController(
          DiceTrayLaunch(
            kind: DiceTrayKind.spell,
            storage: InMemoryRollStorage(),
            snapshot: _snapshot(),
            spellSetup: legacySaved,
            automaticSpellSetup: auto.setupAt(3),
            spellAutomation: auto,
            sourceId: 9,
            setupSaved: true,
            contextName: 'Fireball',
          ),
        );
        addTearDown(legacyReopened.dispose);
        expect(legacyReopened.spellCastLevel, 5);
        legacyReopened.setSpellCastLevel(6);
        expect(legacyReopened.spellSetup.damageGroups.single.count, 11);
      },
    );
  });

  group('Metadata persistence and compatibility', () {
    const automationJson =
        '{"schema":1,"kind":"spell","attack":true,"primary":{"kind":"damage","formula":"4d6"}}';
    const itemAutomationJson =
        '{"schema":1,"kind":"weapon","weaponType":"M","dmg1":"1d8","dmg2":"1d10","properties":["V"]}';

    test('wiki XML parsing and export preserve automation and ignore malformed JSON', () {
      final xml =
          '''<?xml version="1.0" encoding="UTF-8"?>
<compendium version="5" auto_indent="NO">
  <spell>
    <name>Guiding Bolt</name>
    <level>1</level>
    <school>EV</school>
    <ritual>NO</ritual>
    <time>1 action</time>
    <range>120 feet</range>
    <components>V, S</components>
    <duration>1 round</duration>
    <classes>Cleric</classes>
    <text>Attack spell.</text>
    <automation>$automationJson</automation>
  </spell>
  <spell>
    <name>Broken Metadata</name>
    <level>0</level>
    <school>EV</school>
    <ritual>NO</ritual>
    <time>1 action</time>
    <range>Self</range>
    <components>V</components>
    <duration>Instantaneous</duration>
    <classes>Wizard</classes>
    <text>Still importable.</text>
    <automation>{not valid json</automation>
  </spell>
  <item>
    <name>Battleaxe</name>
    <type>M</type>
    <weight>4</weight>
    <value>10</value>
    <text>Versatile weapon.</text>
    <dmg1>1d8</dmg1>
    <dmg2>1d10</dmg2>
    <dmgType>S</dmgType>
    <property>V</property>
    <range/>
    <automation>${itemAutomationJson.replaceAll('"', '&quot;')}</automation>
  </item>
</compendium>''';
      final parsed = parseCompendiumXml(xml);
      final spells = parsed.entries['spells'] as List<SpellData>;
      expect(spells, hasLength(2));
      expect(spells.first.automation, automationJson);
      expect(spells.last.automation, '');
      final item = (parsed.entries['items'] as List<ItemData>).single;
      expect(item.automation, itemAutomationJson);

      final exported = buildWikiCompendiumXml(parsed.entries);
      expect(exported, contains('version="5"'));
      expect(exported, contains('<automation>'));
      final reparsed = parseCompendiumXml(exported);
      final reSpells = reparsed.entries['spells'] as List<SpellData>;
      expect(reSpells.first.automation, automationJson);
      expect(
        (reparsed.entries['items'] as List<ItemData>).single.automation,
        itemAutomationJson,
      );
      expect(
        wikiEntryFingerprint(spells.first),
        wikiEntryFingerprint(reSpells.first),
      );
      final changed = SpellData(
        name: spells.first.name,
        classes: spells.first.classes,
        level: spells.first.level,
        school: spells.first.school,
        ritual: spells.first.ritual,
        time: spells.first.time,
        range: spells.first.range,
        components: spells.first.components,
        duration: spells.first.duration,
        text: spells.first.text,
        rolls: spells.first.rolls,
        automation: '{"schema":1,"kind":"spell","attack":false}',
        meta: spells.first.meta,
      );
      expect(
        wikiEntryFingerprint(changed),
        isNot(wikiEntryFingerprint(spells.first)),
      );
    });

    test(
      'wiki database stores automation and merges metadata changes',
      () async {
        final dir = await Directory.systemTemp.createTemp(
          'dnd_automation_wiki',
        );
        final manager = WikiDatabaseManager(
          databasePath: p.join(dir.path, 'wiki.db'),
          backupDir: dir.path,
        );
        try {
          Future<void> importXml(String automation) async {
            final xml =
                '''<?xml version="1.0" encoding="UTF-8"?>
<compendium version="5" auto_indent="NO">
  <spell source="TST" sourceName="Test Book" edition="2014" page="1">
    <name>Fireball</name>
    <level>3</level>
    <school>EV</school>
    <ritual>NO</ritual>
    <time>1 action</time>
    <range>150 feet</range>
    <components>V, S</components>
    <duration>Instantaneous</duration>
    <classes>Wizard</classes>
    <text>Boom.</text>
    <automation>$automation</automation>
  </spell>
  <item source="TST" sourceName="Test Book" edition="2014" page="2">
    <name>Battleaxe</name>
    <type>M</type>
    <weight>4</weight>
    <value>10</value>
    <text>Axe.</text>
    <dmg1>1d8</dmg1>
    <dmg2>1d10</dmg2>
    <dmgType>S</dmgType>
    <property>V</property>
    <range/>
    <automation>${itemAutomationJson.replaceAll('"', '&quot;')}</automation>
  </item>
</compendium>''';
            final parsed = parseCompendiumXml(xml);
            final plan = buildWikiImportPlan(
              incoming: parsed.entries,
              existing: await manager.loadAllEntryMap(),
              parseWarnings: parsed.warnings,
            );
            await manager.applyImportPlan(
              plan,
              replaceAll: false,
              fileName: 'automation.xml',
            );
          }

          await importXml(automationJson.replaceAll('"', '&quot;'));
          var spells = await manager.getAllSpells();
          expect(spells.single.automation, automationJson);
          var items = await manager.getAllItems();
          expect(items.single.automation, itemAutomationJson);

          // Changing only automation metadata is detected by the fingerprint.
          await importXml(
            '{"schema":1,"kind":"spell","attack":true,"primary":{"kind":"damage","formula":"9d6"}}'
                .replaceAll('"', '&quot;'),
          );
          spells = await manager.getAllSpells();
          expect(spells.single.automation, contains('9d6'));
          items = await manager.getAllItems();
          expect(items, hasLength(1));

          final backupPath = await manager.createBackup(
            reason: 'automation-test',
          );
          final backupDb = await openDatabase(backupPath);
          try {
            final backupSpells = await backupDb.query('wiki_spells');
            expect(backupSpells.single['automation'], contains('9d6'));
            final backupItems = await backupDb.query('wiki_items');
            expect(backupItems.single['automation'], itemAutomationJson);
          } finally {
            await backupDb.close();
          }
        } finally {
          await manager.close();
          if (await dir.exists()) await dir.delete(recursive: true);
        }
      },
    );

    test(
      'wiki database migrates automation columns on legacy databases',
      () async {
        final dir = await Directory.systemTemp.createTemp(
          'dnd_wiki_automation_mig',
        );
        final dbPath = p.join(dir.path, 'wiki.db');
        final raw = await openDatabase(dbPath, version: 1);
        await raw.execute('''
        CREATE TABLE wiki_spells (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          level TEXT,
          school TEXT,
          ritual TEXT,
          time TEXT,
          range TEXT,
          components TEXT,
          duration TEXT,
          text TEXT,
          rolls TEXT
        )
      ''');
        await raw.execute('''
        CREATE TABLE wiki_items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          type TEXT,
          weight TEXT,
          value TEXT,
          text TEXT,
          magic TEXT,
          detail TEXT,
          dmg1 TEXT,
          dmg2 TEXT,
          dmgType TEXT,
          property TEXT,
          range TEXT,
          ac TEXT,
          strength TEXT,
          stealth TEXT
        )
      ''');
        await raw.close();

        final manager = WikiDatabaseManager(
          databasePath: dbPath,
          backupDir: dir.path,
        );
        await manager.database;
        await manager.close();

        final check = await openDatabase(dbPath);
        final spellCols = await check.rawQuery(
          'PRAGMA table_info(wiki_spells)',
        );
        final itemCols = await check.rawQuery('PRAGMA table_info(wiki_items)');
        expect(spellCols.map((row) => row['name']), contains('automation'));
        expect(itemCols.map((row) => row['name']), contains('automation'));
        await check.close();
        await dir.delete(recursive: true);
      },
    );

    test(
      'character schema migration adds automation columns to legacy DB',
      () async {
        final dir = await Directory.systemTemp.createTemp(
          'dnd_char_automation_mig',
        );
        final dbPath = p.join(dir.path, 'characters.db');
        final db = await openDatabase(dbPath, version: 1);
        await db.execute(
          'CREATE TABLE version (ID INTEGER PRIMARY KEY AUTOINCREMENT, versionNumber TEXT)',
        );
        await db.insert('version', {'versionNumber': '4.11.0'});
        await db.execute('''
        CREATE TABLE spells (
          ID INTEGER PRIMARY KEY AUTOINCREMENT,
          spellname TEXT,
          charId INTEGER,
          status TEXT,
          level INTEGER,
          description TEXT,
          reach TEXT,
          duration TEXT
        )
      ''');
        await db.insert('spells', {
          'spellname': 'Old Spell',
          'charId': 1,
          'status': Defines.spellKnown,
          'level': 1,
          'description':
              'Make a ranged spell attack. On a hit, it takes 1d8 fire damage.',
          'reach': '60 feet',
          'duration': 'Instantaneous',
        });
        await db.execute('''
        CREATE TABLE weapons (
          ID INTEGER PRIMARY KEY AUTOINCREMENT,
          weapon TEXT,
          charId INTEGER,
          attribute TEXT,
          reach TEXT,
          bonus TEXT,
          damage TEXT,
          damagetype TEXT,
          description TEXT,
          attunement INTEGER,
          weight TEXT,
          value TEXT,
          properties TEXT
        )
      ''');
        await db.insert('weapons', {
          'weapon': 'Old Blade',
          'charId': 1,
          'damage': '1d8',
          'attunement': 0,
        });

        await DatabaseMigrations.run(db, dbPath: dbPath);
        final spellCols = await db.rawQuery('PRAGMA table_info(spells)');
        final weaponCols = await db.rawQuery('PRAGMA table_info(weapons)');
        expect(spellCols.map((row) => row['name']), contains('automation'));
        expect(weaponCols.map((row) => row['name']), contains('automation'));
        final oldSpell = (await db.query('spells')).single;
        expect(oldSpell['automation'], isNull);
        final oldWeapon = (await db.query('weapons')).single;
        expect(oldWeapon['automation'], isNull);
        await db.close();
        await dir.delete(recursive: true);
      },
    );

    test(
      'character persistence and archive round-trip preserve automation',
      () async {
        final sourceDir = await Directory.systemTemp.createTemp(
          'dnd_auto_source',
        );
        final targetDir = await Directory.systemTemp.createTemp(
          'dnd_auto_target',
        );
        final source = ProfileManager(
          databasePathOverride: p.join(sourceDir.path, 'characters.db'),
          mediaStore: NoteMediaStore(
            rootOverride: p.join(sourceDir.path, 'media'),
          ),
        );
        try {
          await source.initialize();
          await source.createProfile('Aria');
          final profile = source.profiles.firstWhere(
            (item) => item.name == 'Aria',
          );
          await source.selectProfile(profile);
          await source.addSpellWithAutomation(
            spellName: 'Fireball',
            status: Defines.spellPrep,
            level: 3,
            description: 'Boom.',
            reach: '150 feet',
            duration: 'Instantaneous',
            automation: automationJson,
          );
          await source.addWeaponWithAutomation(
            weapon: 'Battleaxe',
            attribute: '',
            reach: '5 ft',
            bonus: '',
            damage: '1d8',
            damagetype: 'Slashing',
            description: 'Versatile weapon.',
            attunement: 0,
            weight: '4',
            value: '10',
            properties: 'Versatile',
            automation: itemAutomationJson,
          );
          final spells = await source.getAllSpells();
          expect(spells.single['automation'], automationJson);
          final weapons = await source.getWeapons();
          expect(weapons.single['automation'], itemAutomationJson);

          final bytes = await source.exportProfileArchive(profile);
          final archive = ZipDecoder().decodeBytes(bytes);
          final xml = utf8.decode(
            archive.files
                .firstWhere((item) => item.name == 'profile.xml')
                .content,
          );
          expect(xml, contains('<automation>'));
          expect(xml, contains(automationJson));

          final archiveFile = File(p.join(sourceDir.path, 'aria.zip'));
          await archiveFile.writeAsBytes(bytes, flush: true);
          final target = ProfileManager(
            databasePathOverride: p.join(targetDir.path, 'characters.db'),
            mediaStore: NoteMediaStore(
              rootOverride: p.join(targetDir.path, 'media'),
            ),
          );
          try {
            await target.initialize();
            await target.createProfileFromXmlFile(archiveFile);
            final imported = target.profiles.firstWhere(
              (item) => item.name == 'Aria',
            );
            await target.selectProfile(imported);
            final importedSpells = await target.getAllSpells();
            expect(importedSpells.single['automation'], automationJson);
            final importedWeapons = await target.getWeapons();
            expect(importedWeapons.single['automation'], itemAutomationJson);
          } finally {
            await target.closeDB();
          }
        } finally {
          await source.closeDB();
          if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
          if (await targetDir.exists()) await targetDir.delete(recursive: true);
        }
      },
    );

    test('manual persisted character entries get heuristic fallback', () async {
      final dir = await Directory.systemTemp.createTemp('dnd_manual_fallback');
      final manager = ProfileManager(
        databasePathOverride: p.join(dir.path, 'characters.db'),
        mediaStore: NoteMediaStore(rootOverride: p.join(dir.path, 'media')),
      );
      try {
        await manager.initialize();
        await manager.createProfile('Rogue');
        final profile = manager.profiles.firstWhere((p) => p.name == 'Rogue');
        await manager.selectProfile(profile);
        await manager.addSpell(
          spellName: 'Fire Bolt',
          status: Defines.spellKnown,
          level: 0,
          description: 'Make a ranged spell attack. On a hit, the target takes 1d10 fire damage. This spell\'s damage increases by 1d10 when you reach 5th level (2d10), 11th level (3d10), and 17th level (4d10).',
          reach: '120 feet',
          duration: 'Instantaneous',
        );
        await manager.addWeapon(
          weapon: 'Dagger',
          attribute: '',
          reach: '20/60 ft',
          bonus: '',
          damage: '1d4',
          damagetype: 'Piercing',
          description: 'A light thrown weapon.',
          attunement: 0,
          weight: '1',
          value: '2',
          properties: 'Finesse, Light, Thrown',
        );
        final spellRow = (await manager.getAllSpells()).single;
        expect(spellRow['automation'], isNull);
        final spellAuto = buildSpellRollAutomation(
          spellRow,
          _snapshot(level: 5),
        )!;
        expect(spellAuto.setupAt(0).attackEnabled, isTrue);
        expect(spellAuto.setupAt(0).damageGroups.single.type, DiceType.d10);
        expect(spellAuto.setupAt(0).damageGroups.single.count, 2);

        final weaponRow = (await manager.getWeapons()).single;
        expect(weaponRow['automation'], isNull);
        final weaponAuto = buildAutomaticWeaponRollSetup(
          weaponRow,
          _snapshot(str: 10, dex: 18),
        )!;
        expect(weaponAuto.attackAbility, 'DEX');
        expect(weaponAuto.damageAbility, 'DEX');
        expect(weaponAuto.damageGroups.single.type, DiceType.d4);
        expect(weaponAuto.attackProficient, isTrue);
      } finally {
        await manager.closeDB();
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    });

    test('legacy character XML without automation still imports', () {
      final manager = ProfileManager();
      final spells = manager.parseSpells('''
<spell><name>Old Spell</name><description>Old.</description></spell>
''');
      expect(spells.single['name'], 'Old Spell');
      expect(spells.single['automation'], '');
      final weapons = manager.parseWeapons('''
<weapons><weapon><name>Old Sword</name><damage>1d8</damage></weapon></weapons>
''');
      expect(weapons.single['name'], 'Old Sword');
      expect(weapons.single['automation'], '');
      final malformed = manager.parseSpells('''
<spell><name>Broken</name><description>Still there.</description><automation>{bad</automation></spell>
''');
      expect(malformed.single['automation'], '');
    });
  });
}
