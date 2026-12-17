import 'dart:io';

import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

DiceRollResult _result({
  required String id,
  required int total,
  int? characterId,
  String? characterName,
  String? sessionId,
  String? sessionName,
  RollContextKind kind = RollContextKind.skillCheck,
  String contextName = 'Stealth',
}) {
  return DiceRollResult(
    id: id,
    createdAt: DateTime.utc(2026, 1, 1, 12, 0),
    expression: DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: const [RollModifierSource(key: 'DEX', value: 3)],
    ),
    rolledGroups: const [
      RolledGroup(type: DiceType.d20, dice: [RolledDie(value: 12)]),
    ],
    total: total,
    mode: RollMode.normal,
    contextKind: kind,
    contextName: contextName,
    characterId: characterId,
    characterName: characterName,
    sessionId: sessionId,
    sessionName: sessionName,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;
  late ProfileManager manager;
  late int heroId;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('dnd_dice_');
    manager = ProfileManager(
      databasePathOverride: p.join(tempDir.path, 'characters.db'),
      mediaStore: NoteMediaStore(rootOverride: p.join(tempDir.path, 'media')),
    );
    await manager.initialize();
    await manager.createProfile('Hero');
    heroId = manager.profiles.single.id;
    manager.selectedID = heroId;
    manager.selectedProfile = 'Hero';
  });

  tearDown(() async {
    await manager.closeDB();
    await databaseFactory.deleteDatabase(p.join(tempDir.path, 'characters.db'));
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('saves, restores and filters roll history across restarts', () async {
    final first = _result(
      id: 'one',
      total: 15,
      characterId: heroId,
      characterName: 'Hero',
    );
    final session = _result(
      id: 'two',
      total: 18,
      characterId: heroId,
      characterName: 'Hero',
      sessionId: 'session-1',
      sessionName: 'Friday',
    );
    final custom = _result(id: 'three', total: 9);
    await manager.saveRollResult(first);
    await manager.saveRollResult(session);
    await manager.saveRollResult(custom);

    expect((await manager.loadRollResults()).map((r) => r.id).toSet(), {
      'one',
      'two',
      'three',
    });
    expect(
      (await manager.loadRollResults(characterId: heroId))
          .map((r) => r.id)
          .toSet(),
      {'one', 'two'},
    );
    final sessionRows = await manager.loadRollResults(sessionId: 'session-1');
    expect(sessionRows.single.id, 'two');
    expect(sessionRows.single.sessionName, 'Friday');
    expect(sessionRows.single.expression.modifierSources.single.key, 'DEX');
    expect(sessionRows.single.rolledGroups.single.dice.single.value, 12);

    await manager.closeDB();
    manager.currentDb = await databaseFactory.openDatabase(
      p.join(tempDir.path, 'characters.db'),
    );
    final restored = await manager.loadRollResults();
    expect(restored.length, 3);
  });

  test(
    'clear applies character, session and all scopes independently',
    () async {
      await manager.saveRollResult(
        _result(id: 'hero', total: 10, characterId: heroId),
      );
      await manager.saveRollResult(
        _result(id: 'session', total: 11, characterId: heroId, sessionId: 's1'),
      );
      await manager.saveRollResult(_result(id: 'custom', total: 12));

      await manager.clearRollResults(sessionId: 's1');
      expect((await manager.loadRollResults()).map((r) => r.id).toSet(), {
        'hero',
        'custom',
      });

      await manager.clearRollResults(characterId: heroId);
      expect((await manager.loadRollResults()).single.id, 'custom');

      await manager.clearRollResults(all: true);
      expect(await manager.loadRollResults(), isEmpty);
    },
  );

  test('saved weapon and spell setups persist and can be deleted', () async {
    expect(await manager.loadRollSetup(RollSetupKind.weapon, 7), isNull);
    const setup = WeaponRollSetup(
      attackAbility: 'STR',
      attackProficient: true,
      attackBonus: 1,
      damageAbility: 'STR',
      damageBonus: 2,
      damageGroups: [DiceGroup(type: DiceType.d8, count: 1)],
    );
    await manager.saveRollSetup(RollSetupKind.weapon, 7, setup.toJson());
    final loaded = WeaponRollSetup.fromJson(
      (await manager.loadRollSetup(RollSetupKind.weapon, 7))!,
    );
    expect(loaded.attackAbility, 'STR');
    expect(loaded.attackProficient, isTrue);
    expect(loaded.damageGroups.single.type, DiceType.d8);

    await manager.saveRollSetup(
      RollSetupKind.weapon,
      7,
      const WeaponRollSetup().toJson(),
    );
    expect(
      WeaponRollSetup.fromJson(
        (await manager.loadRollSetup(RollSetupKind.weapon, 7))!,
      ).attackAbility,
      isNull,
    );

    const spellSetup = SpellRollSetup(
      attackEnabled: true,
      damageEnabled: true,
      damageGroups: [DiceGroup(type: DiceType.d10, count: 2)],
    );
    await manager.saveRollSetup(RollSetupKind.spell, 9, spellSetup.toJson());
    expect(
      SpellRollSetup.fromJson(
        (await manager.loadRollSetup(RollSetupKind.spell, 9))!,
      ).damageGroups.single.count,
      2,
    );
    await manager.deleteRollSetup(RollSetupKind.spell, 9);
    expect(await manager.loadRollSetup(RollSetupKind.spell, 9), isNull);
  });

  test(
    'deleting a character removes its tagged rolls and setups only',
    () async {
      await manager.saveRollResult(
        _result(id: 'hero', total: 10, characterId: heroId),
      );
      await manager.saveRollResult(_result(id: 'custom', total: 12));
      await manager.saveRollSetup(
        RollSetupKind.weapon,
        5,
        const WeaponRollSetup().toJson(),
      );

      final profile = manager.profiles.single;
      await manager.deleteProfile(profile);
      expect((await manager.loadRollResults()).single.id, 'custom');
      expect(await manager.loadRollSetup(RollSetupKind.weapon, 5), isNull);
    },
  );

  test(
    'roll history survives JSON round-trip with advantage and critical flags',
    () {
      final result = DiceRollResult(
        id: 'roundtrip',
        createdAt: DateTime.utc(2026, 2, 3, 4, 5, 6),
        expression: DiceExpression(
          groups: const [DiceGroup(type: DiceType.d20, count: 1)],
          modifierSources: const [
            RollModifierSource(key: 'situational', value: -2),
          ],
        ),
        rolledGroups: const [
          RolledGroup(
            type: DiceType.d20,
            dice: [RolledDie(value: 20), RolledDie(value: 4, kept: false)],
          ),
        ],
        total: 18,
        mode: RollMode.advantage,
        contextKind: RollContextKind.weaponAttack,
        contextName: 'Longsword',
        characterId: 2,
        characterName: 'Aria',
        sessionId: 's',
        sessionName: 'Session',
        sourceKind: RollSetupKind.weapon,
        sourceId: 5,
        isCritical: false,
      );
      final decoded = DiceRollResult.fromJson(result.toJson());
      expect(decoded.total, 18);
      expect(decoded.mode, RollMode.advantage);
      expect(decoded.attackOutcome, RollAttackOutcome.natural20);
      expect(decoded.rolledGroups.single.dice.last.kept, isFalse);
      expect(decoded.rolledGroups.single.dice.first.value, 20);
      expect(decoded.sourceKind, RollSetupKind.weapon);
    },
  );

  test('invalid setup JSON decodes safely', () {
    expect(decodeRollSetupJson('not json'), isNull);
    expect(decodeRollSetupJson('[]'), isNull);
  });
}
