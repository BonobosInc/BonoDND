import 'dart:math' as math;

import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/views/dice/dice_tray.dart';
import 'package:dnd/views/dice/dice_tray_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _SequenceRandom implements math.Random {
  _SequenceRandom(this.values);

  final List<int> values;
  int _index = 0;

  @override
  int nextInt(int max) {
    final value = values[_index++];
    if (value < 0 || value >= max) {
      throw StateError('Queued value $value is outside 0..${max - 1}');
    }
    return value;
  }

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => nextInt(1000) / 1000;
}

class _FailingRollStorage extends InMemoryRollStorage {
  bool failSaves = true;

  @override
  Future<void> saveRollResult(DiceRollResult result) async {
    if (failSaves) throw StateError('simulated save failure');
    return super.saveRollResult(result);
  }
}

CharacterRollSnapshot _snapshot() {
  return CharacterRollSnapshot(
    stats: const {
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statProficiencyBonus: 2,
      Defines.statInitiative: 2,
      Defines.statSpellAttackBonus: 5,
    },
    saves: const {},
    skills: const [],
    info: const {},
  );
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    theme: DndTheme.dark(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: MediaQuery(
      data: const MediaQueryData(size: Size(430, 900), disableAnimations: true),
      child: home,
    ),
  );
}

void main() {
  test('manual controller validates, rolls, repeats and persists', () async {
    final storage = InMemoryRollStorage();
    final controller = DiceTrayController(
      DiceTrayLaunch(
        kind: DiceTrayKind.manual,
        storage: storage,
        engine: DiceRollEngine(random: _SequenceRandom([2, 3, 4, 5])),
        characterId: 4,
        characterName: 'Aria',
      ),
    );
    addTearDown(controller.dispose);
    await controller.loadHistory();

    expect(controller.canRoll, isFalse);
    controller.setManualDie(DiceType.d6, 2);
    controller.setManualModifier(-1);
    expect(controller.currentExpression.modifier, -1);
    expect(controller.canRoll, isTrue);

    final first = await controller.rollCurrent();
    expect(first.total, 3 + 4 - 1);
    expect(first.characterId, 4);
    expect(first.rolledGroups.single.dice.length, 2);
    expect(controller.stageResult!.id, first.id);
    expect(controller.activeHistoryCount, 1);

    final repeated = await controller.repeatRoll(first);
    expect(repeated!.id, isNot(first.id));
    expect(repeated.total, 5 + 6 - 1);
    expect(
      repeated.expression.groups.single.notation,
      first.expression.groups.single.notation,
    );
    expect(repeated.contextKind, RollContextKind.custom);
    expect((await storage.loadRollResults()).length, 2);

    controller.resetManual();
    expect(controller.canRoll, isFalse);
    expect(controller.manualExpression.modifier, 0);
  });

  test(
    'advantage is limited to single d20 expressions and labels kept die',
    () async {
      final snapshot = _snapshot();
      final controller = DiceTrayController(
        DiceTrayLaunch(
          kind: DiceTrayKind.check,
          storage: InMemoryRollStorage(),
          engine: DiceRollEngine(random: _SequenceRandom([1, 4])),
          snapshot: snapshot,
          checkExpression: snapshot.abilityCheck('DEX'),
          checkContextKind: RollContextKind.abilityCheck,
          contextName: 'Dexterity',
        ),
      );
      addTearDown(controller.dispose);

      expect(controller.modeAllowed, isTrue);
      controller.setMode(RollMode.advantage);
      final result = await controller.rollCurrent();
      final dice = result.rolledGroups.single.dice;
      expect(dice.map((d) => d.value), [2, 5]);
      expect(dice.last.kept, isTrue);
      expect(result.total, 7);
      expect(result.mode, RollMode.advantage);

      controller.addTempDie(DiceType.d20);
      expect(controller.modeAllowed, isFalse);
      expect(controller.effectiveMode, RollMode.normal);
      controller.setMode(RollMode.disadvantage);
      expect(controller.effectiveMode, RollMode.normal);

      controller.removeTempDie(DiceType.d20);
      controller.setMode(RollMode.advantage);
      controller.setSituationalModifier(2);
      controller.clearTemporaryAdjustments();
      expect(controller.situationalModifier, 0);
      expect(controller.tempDiceGroups, isEmpty);
      expect(controller.mode, RollMode.advantage);
    },
  );

  test('critical damage doubles damage dice but not flat modifiers', () async {
    const setup = WeaponRollSetup(
      attackAbility: 'STR',
      attackProficient: true,
      attackBonus: 0,
      damageAbility: 'STR',
      damageBonus: 1,
      damageGroups: [DiceGroup(type: DiceType.d8, count: 1)],
    );
    final controller = DiceTrayController(
      DiceTrayLaunch(
        kind: DiceTrayKind.weapon,
        storage: InMemoryRollStorage(),
        engine: DiceRollEngine(random: _SequenceRandom([19, 3, 5])),
        snapshot: _snapshot(),
        weaponSetup: setup,
        sourceId: 11,
        setupSaved: true,
        contextName: 'Longsword',
        characterId: 1,
        characterName: 'Aria',
      ),
    );
    addTearDown(controller.dispose);

    final attack = await controller.rollCurrent();
    expect(attack.contextKind, RollContextKind.weaponAttack);
    expect(attack.attackOutcome, RollAttackOutcome.natural20);
    expect(controller.canRollCriticalDamage, isTrue);

    final critical = await controller.rollCriticalDamage();
    expect(critical!.isCritical, isTrue);
    expect(critical.contextKind, RollContextKind.weaponDamage);
    expect(critical.expression.groups.single.count, 2);
    expect(critical.rolledGroups.single.dice.map((d) => d.value), [4, 6]);
    expect(critical.total, 4 + 6 + 3 + 1);
  });

  test(
    'temporary and bonus dice stay out of base setup and repeat config',
    () async {
      final snapshot = _snapshot();
      final storage = InMemoryRollStorage();
      final controller = DiceTrayController(
        DiceTrayLaunch(
          kind: DiceTrayKind.check,
          storage: storage,
          engine: DiceRollEngine(random: _SequenceRandom([9, 2, 1, 3])),
          snapshot: snapshot,
          checkExpression: snapshot.abilityCheck('STR'),
          checkContextKind: RollContextKind.abilityCheck,
          contextName: 'Strength',
        ),
      );
      addTearDown(controller.dispose);
      controller.addTempDie(DiceType.d4);
      controller.setSituationalModifier(1);
      expect(controller.currentExpression.groups.length, 2);
      expect(controller.currentExpression.modifier, 3 + 1);

      final first = await controller.rollCurrent();
      expect(first.total, 10 + 3 + 1 + 3);
      final repeated = await controller.repeatRoll(first);
      expect(repeated!.total, 10);
      expect(repeated.expression.groups.length, 2);
      expect(repeated.expression.modifier, 4);
      expect(repeated.contextKind, RollContextKind.abilityCheck);
    },
  );

  testWidgets('tray builds a pool, shows result and repeats into history', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final storage = InMemoryRollStorage();
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: DiceTrayPanel(
            launch: DiceTrayLaunch(
              kind: DiceTrayKind.manual,
              storage: storage,
              characterId: 1,
              characterName: 'Aria',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('diceTile-d6')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diceTile-d6')));
    await tester.pump();
    expect(find.text('2d6'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('diceRollButton')));
    await tester.pumpAndSettle();
    expect((await storage.loadRollResults()).length, 1);
    expect(find.byType(DieToken), findsWidgets);

    await tester.tap(find.text('Repeat roll'));
    await tester.pumpAndSettle();
    expect((await storage.loadRollResults()).length, 2);
    expect(find.text('Earlier rolls'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tray renders configured advantage check with kept and dropped', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final snapshot = _snapshot();
    final storage = InMemoryRollStorage();
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: DiceTrayPanel(
            launch: DiceTrayLaunch(
              kind: DiceTrayKind.check,
              storage: storage,
              engine: DiceRollEngine(random: _SequenceRandom([1, 4])),
              snapshot: snapshot,
              checkExpression: snapshot.abilityCheck('DEX'),
              checkContextKind: RollContextKind.abilityCheck,
              contextName: 'Dexterity',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advantage'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diceRollButton')));
    await tester.pumpAndSettle();

    expect(find.text('kept'), findsOneWidget);
    expect(find.text('dropped'), findsOneWidget);
    expect(find.text('TOTAL'), findsOneWidget);
    expect((await storage.loadRollResults()).single.mode, RollMode.advantage);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'quick check launcher opens preconfigured tray and records context',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final snapshot = _snapshot();
      final storage = InMemoryRollStorage();
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => openCheckDiceTray(
                    context,
                    storage: storage,
                    snapshot: snapshot,
                    expression: snapshot.abilityCheck('STR'),
                    contextKind: RollContextKind.abilityCheck,
                    contextName: 'Strength',
                    characterId: 7,
                    characterName: 'Aria',
                  ),
                  child: const Text('Quick Strength'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Quick Strength'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('diceRollButton')), findsOneWidget);
      expect(find.text('Strength'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('diceRollButton')));
      await tester.pumpAndSettle();
      final rows = await storage.loadRollResults(characterId: 7);
      expect(rows.length, 1);
      expect(rows.single.contextKind, RollContextKind.abilityCheck);
      expect(rows.single.contextName, 'Strength');
      expect(rows.single.characterId, 7);
      expect(rows.single.expression.modifier, 3);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'history loads in pages with true count and explicit clear scopes',
    () async {
      final storage = InMemoryRollStorage();
      for (var i = 0; i < 55; i++) {
        await storage.saveRollResult(
          DiceRollResult(
            id: 'history-$i',
            createdAt: DateTime.utc(2026, 1, 1).add(Duration(minutes: i)),
            expression: DiceExpression(
              groups: const [DiceGroup(type: DiceType.d6, count: 1)],
            ),
            rolledGroups: const [
              RolledGroup(
                type: DiceType.d6,
                dice: [RolledDie(value: 4)],
              ),
            ],
            total: 4,
            mode: RollMode.normal,
            contextKind: RollContextKind.custom,
            contextName: 'Roll $i',
            characterId: i.isEven ? 1 : 2,
            sessionId: i % 5 == 0 ? 'session-1' : null,
          ),
        );
      }
      final controller = DiceTrayController(
        DiceTrayLaunch(
          kind: DiceTrayKind.manual,
          storage: storage,
          characterId: 1,
          characterName: 'Aria',
          session: const DiceSessionContext(id: 'session-1', name: 'Table'),
        ),
      );
      addTearDown(controller.dispose);

      await controller.loadHistory();
      expect(controller.filter, DiceTrayFilter.session);
      expect(controller.activeHistoryCount, 11);
      expect(controller.history.length, 11);
      expect(controller.hasMoreHistory, isFalse);

      await controller.selectFilter(DiceTrayFilter.all);
      expect(controller.activeHistoryCount, 55);
      expect(controller.history.length, DiceTrayController.historyPageSize);
      expect(controller.earlierHistory.length, 49);
      expect(controller.hasMoreHistory, isTrue);

      await controller.loadMoreHistory();
      expect(controller.activeHistoryCount, 55);
      expect(controller.history.length, 55);
      expect(controller.earlierHistory.length, 54);
      expect(controller.hasMoreHistory, isFalse);
    },
  );

  testWidgets('tray announces results, loads older rolls and clears all', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final storage = InMemoryRollStorage();
    for (var i = 0; i < 55; i++) {
      await storage.saveRollResult(
        DiceRollResult(
          id: 'ui-history-$i',
          createdAt: DateTime.utc(2026, 1, 1).add(Duration(minutes: i)),
          expression: DiceExpression(
            groups: const [DiceGroup(type: DiceType.d6, count: 1)],
          ),
          rolledGroups: const [
            RolledGroup(
              type: DiceType.d6,
              dice: [RolledDie(value: 3)],
            ),
          ],
          total: 3,
          mode: RollMode.normal,
          contextKind: RollContextKind.custom,
          contextName: '',
          characterId: 1,
        ),
      );
    }
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: DiceTrayPanel(
            launch: DiceTrayLaunch(
              kind: DiceTrayKind.manual,
              storage: storage,
              characterName: 'Aria',
              engine: DiceRollEngine(random: _SequenceRandom([2])),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('roll-history-load-more')),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('roll-history-load-more')),
    );
    await tester.tap(find.byKey(const ValueKey('roll-history-load-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('roll-history-load-more')), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('diceTile-d6')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('diceTile-d6')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diceRollButton')));
    await tester.pumpAndSettle();
    final live = find.byKey(const ValueKey('roll-stage-announcement'));
    expect(live, findsOneWidget);
    final semantics = tester.widget<Semantics>(live).properties;
    expect(semantics.liveRegion, isTrue);
    expect(semantics.label, contains('Roll result: Custom roll, total 3'));

    final clearButton = find.byTooltip('Clear roll history');
    await tester.ensureVisible(clearButton);
    await tester.tap(clearButton);
    await tester.pumpAndSettle();
    expect(find.text('Clear all roll history?'), findsOneWidget);
    expect(
      find.text(
        'Delete all 56 roll(s) for every character and session? This cannot be undone.',
      ),
      findsOneWidget,
    );
    expect(find.text('Clear all history'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test(
    'failed history save keeps the result and retry does not reroll',
    () async {
      final storage = _FailingRollStorage();
      final controller = DiceTrayController(
        DiceTrayLaunch(
          kind: DiceTrayKind.manual,
          storage: storage,
          engine: DiceRollEngine(random: _SequenceRandom([3])),
        ),
      );
      addTearDown(controller.dispose);
      controller.setManualDie(DiceType.d6, 1);

      final result = await controller.rollCurrent();
      expect(controller.stageResult?.id, result.id);
      expect(controller.hasUnsavedResult, isTrue);
      expect(controller.activeHistoryCount, 1);
      expect(await storage.loadRollResults(), isEmpty);

      storage.failSaves = false;
      expect(await controller.retrySaveUnsavedResult(), isTrue);
      expect(controller.hasUnsavedResult, isFalse);
      expect((await storage.loadRollResults()).single.id, result.id);
      expect(controller.stageResult?.id, result.id);
    },
  );
}
