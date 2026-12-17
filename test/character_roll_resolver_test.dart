import 'dart:io';

import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/configs/defines.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('snapshot preserves Foundry totals and local proficiency rules', () {
    final snapshot = CharacterRollSnapshot(
      stats: const {
        Defines.statSTR: 16,
        Defines.statDEX: 14,
        Defines.statLevel: 5,
        Defines.statProficiencyBonus: 3,
        Defines.statInitiative: 2,
        Defines.statInitiativeBonus: 1,
        Defines.statSpellAttackBonus: 8,
      },
      saves: const {'STR': 1, 'saveBonus_WIS': 9},
      skills: const [
        {'skill': Defines.skillStealth, 'proficiency': 0, 'total': 11},
        {'skill': Defines.skillAthletics, 'proficiency': 1, 'expertise': 1},
        {'skill': Defines.skillArcana, 'proficiency': 0, 'expertise': 0},
        {'skill': Defines.skillJackofAllTrades, 'proficiency': 1},
      ],
      info: const {Defines.infoSpellcastingAbility: 'Intelligence'},
    );
    expect(snapshot.proficiencyBonus, 3);
    expect(snapshot.abilityCheck('STR').modifier, 3);
    expect(snapshot.savingThrow('STR').modifier, 6);
    expect(snapshot.savingThrow('WIS').modifier, 9);
    expect(snapshot.skillCheck(Defines.skillStealth, 'DEX').modifier, 11);
    expect(snapshot.skillCheck(Defines.skillAthletics, 'STR').modifier, 9);
    expect(snapshot.skillCheck(Defines.skillArcana, 'INT').modifier, 1);
    expect(snapshot.initiative().modifier, 3);
    expect(snapshot.spellAttack().modifier, 8);
  });

  test(
    'spell attack derives from casting ability when stored bonus is zero',
    () {
      final snapshot = CharacterRollSnapshot(
        stats: const {
          Defines.statINT: 18,
          Defines.statLevel: 5,
          Defines.statProficiencyBonus: 3,
          Defines.statSpellAttackBonus: 0,
        },
        saves: const {},
        skills: const [],
        info: const {Defines.infoSpellcastingAbility: 'Intelligence'},
      );
      expect(snapshot.spellAttack().modifier, 7);
    },
  );

  test('weapon setup combines ability, proficiency, flat bonus and damage', () {
    final snapshot = CharacterRollSnapshot(
      stats: const {
        Defines.statSTR: 16,
        Defines.statDEX: 12,
        Defines.statProficiencyBonus: 3,
      },
      saves: const {},
      skills: const [],
      info: const {},
    );
    const setup = WeaponRollSetup(
      attackAbility: 'STR',
      attackProficient: true,
      attackBonus: 1,
      damageAbility: 'DEX',
      damageBonus: 2,
      damageGroups: [DiceGroup(type: DiceType.d8, count: 1)],
    );
    expect(snapshot.weaponAttack(setup).modifier, 7);
    final damage = snapshot.weaponDamage(setup);
    expect(damage.groups.single.type, DiceType.d8);
    expect(damage.modifier, 3);
  });

  test(
    'resolver reads a real local character through CharacterDataSource',
    () async {
      final tempDir = await Directory.systemTemp.createTemp('dnd_resolver_');
      final manager = ProfileManager(
        databasePathOverride: p.join(tempDir.path, 'characters.db'),
        mediaStore: NoteMediaStore(rootOverride: p.join(tempDir.path, 'media')),
      );
      try {
        await manager.initialize();
        await manager.createProfile('Hero');
        manager.selectedID = manager.profiles.single.id;
        manager.selectedProfile = 'Hero';
        await manager.updateStats(field: Defines.statSTR, value: 16);
        await manager.updateStats(field: Defines.statDEX, value: 14);
        await manager.updateStats(field: Defines.statLevel, value: 5);
        await manager.updateStats(
          field: Defines.statProficiencyBonus,
          value: 3,
        );
        await manager.updateStats(
          field: Defines.statSpellAttackBonus,
          value: 7,
        );
        await manager.updateSavingThrows(field: Defines.saveDex, value: 1);
        await manager.updateSkills(
          skill: Defines.skillStealth,
          proficiency: 1,
          expertise: 1,
        );

        final realSnapshot = await CharacterRollResolver(manager)
            .loadSnapshot();
        expect(realSnapshot.abilityCheck('STR').modifier, 3);
        expect(realSnapshot.savingThrow('DEX').modifier, 5);
        expect(
          realSnapshot.skillCheck(Defines.skillStealth, 'DEX').modifier,
          8,
        );
        expect(realSnapshot.spellAttack().modifier, 7);
      } finally {
        await manager.closeDB();
        await databaseFactory.deleteDatabase(
          p.join(tempDir.path, 'characters.db'),
        );
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      }
    },
  );
}
