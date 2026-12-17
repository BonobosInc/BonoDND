import 'dart:math';

import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:flutter_test/flutter_test.dart';

class _SequenceRandom implements Random {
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

DiceExpression _expr(List<DiceGroup> groups, {int modifier = 0}) {
  return DiceExpression(
    groups: groups,
    modifierSources: modifier == 0
        ? const []
        : [RollModifierSource(key: 'modifier', value: modifier)],
  );
}

void main() {
  group('DiceRollEngine', () {
    test('all supported dice stay within their inclusive ranges', () {
      final engine = DiceRollEngine(random: Random(42));
      for (final type in DiceType.values) {
        final seen = <int>{};
        for (var i = 0; i < 300; i++) {
          final result = engine.roll(
            expression: _expr([DiceGroup(type: type, count: 1)]),
            contextKind: RollContextKind.custom,
            contextName: '',
          );
          final value = result.rolledGroups.single.dice.single.value;
          expect(value, inInclusiveRange(1, type.sides));
          seen.add(value);
        }
        if (type != DiceType.d100) {
          expect(seen, contains(1), reason: '${type.id} should reach 1');
          expect(
            seen,
            contains(type.sides),
            reason: '${type.id} should reach max',
          );
        }
      }
    });

    test('d100 is a genuine 1-100 result and never returns zero', () {
      final low = DiceRollEngine(random: _SequenceRandom([0])).roll(
        expression: _expr([DiceGroup(type: DiceType.d100, count: 1)]),
        contextKind: RollContextKind.custom,
        contextName: '',
      );
      final high = DiceRollEngine(random: _SequenceRandom([99])).roll(
        expression: _expr([DiceGroup(type: DiceType.d100, count: 1)]),
        contextKind: RollContextKind.custom,
        contextName: '',
      );
      expect(low.total, 1);
      expect(high.total, 100);
    });

    test('mixed pools keep every die and add negative modifiers', () {
      final engine = DiceRollEngine(random: _SequenceRandom([0, 1, 2, 3, 4]));
      final result = engine.roll(
        expression: _expr([
          const DiceGroup(type: DiceType.d6, count: 2),
          const DiceGroup(type: DiceType.d8, count: 2),
          const DiceGroup(type: DiceType.d100, count: 1),
        ], modifier: -3),
        contextKind: RollContextKind.custom,
        contextName: '',
      );
      expect(result.rolledGroups[0].dice.map((d) => d.value), [1, 2]);
      expect(result.rolledGroups[1].dice.map((d) => d.value), [3, 4]);
      expect(result.rolledGroups[2].dice.single.value, 5);
      expect(result.total, 1 + 2 + 3 + 4 + 5 - 3);
      expect(result.expression.modifier, -3);
    });

    test('advantage keeps the higher d20 and records both dice', () {
      final engine = DiceRollEngine(random: _SequenceRandom([7, 15]));
      final result = engine.roll(
        expression: _expr([
          const DiceGroup(type: DiceType.d20, count: 1),
        ], modifier: -1),
        contextKind: RollContextKind.skillCheck,
        contextName: 'Stealth',
        mode: RollMode.advantage,
      );
      final dice = result.rolledGroups.single.dice;
      expect(dice.length, 2);
      expect(dice.map((d) => d.value), [8, 16]);
      expect(dice.where((d) => d.kept).single.value, 16);
      expect(result.total, 15);
    });

    test('disadvantage keeps the lower d20', () {
      final engine = DiceRollEngine(random: _SequenceRandom([14, 3]));
      final result = engine.roll(
        expression: _expr([
          const DiceGroup(type: DiceType.d20, count: 1),
        ], modifier: 4),
        contextKind: RollContextKind.abilityCheck,
        contextName: 'Strength',
        mode: RollMode.disadvantage,
      );
      final dice = result.rolledGroups.single.dice;
      expect(dice.where((d) => d.kept).single.value, 4);
      expect(result.total, 8);
    });

    test('advantage works with non-d20 bonus dice but not multiple d20s', () {
      final engine = DiceRollEngine(random: _SequenceRandom([4, 12, 2]));
      final result = engine.roll(
        expression: _expr([
          const DiceGroup(type: DiceType.d20, count: 1),
          const DiceGroup(type: DiceType.d4, count: 1, label: '@bonus'),
        ]),
        contextKind: RollContextKind.abilityCheck,
        contextName: 'Dexterity',
        mode: RollMode.advantage,
      );
      expect(result.total, 13 + 3);

      expect(
        () => engine.roll(
          expression: _expr([const DiceGroup(type: DiceType.d20, count: 2)]),
          contextKind: RollContextKind.custom,
          contextName: '',
          mode: RollMode.advantage,
        ),
        throwsA(isA<DiceExpressionException>()),
      );
      expect(
        () => engine.roll(
          expression: _expr([const DiceGroup(type: DiceType.d6, count: 1)]),
          contextKind: RollContextKind.custom,
          contextName: '',
          mode: RollMode.disadvantage,
        ),
        throwsA(isA<DiceExpressionException>()),
      );
    });

    test('validates empty pools and the 100 die limit', () {
      final engine = DiceRollEngine(random: Random(1));
      expect(
        () => engine.roll(
          expression: DiceExpression(),
          contextKind: RollContextKind.custom,
          contextName: '',
        ),
        throwsA(isA<DiceExpressionException>()),
      );
      final max = engine.roll(
        expression: _expr([const DiceGroup(type: DiceType.d6, count: 100)]),
        contextKind: RollContextKind.custom,
        contextName: '',
      );
      expect(max.rolledGroups.single.dice.length, 100);
      expect(max.total, inInclusiveRange(100, 600));
      expect(
        () => engine.roll(
          expression: _expr([const DiceGroup(type: DiceType.d6, count: 101)]),
          contextKind: RollContextKind.custom,
          contextName: '',
        ),
        throwsA(isA<DiceExpressionException>()),
      );
    });

    test('attack outcomes and critical dice follow 5e rules', () {
      final twenty = DiceRollEngine(random: _SequenceRandom([19])).roll(
        expression: _expr([const DiceGroup(type: DiceType.d20, count: 1)]),
        contextKind: RollContextKind.weaponAttack,
        contextName: 'Longsword',
      );
      final one = DiceRollEngine(random: _SequenceRandom([0])).roll(
        expression: _expr([const DiceGroup(type: DiceType.d20, count: 1)]),
        contextKind: RollContextKind.spellAttack,
        contextName: 'Fire Bolt',
      );
      final check = DiceRollEngine(random: _SequenceRandom([19])).roll(
        expression: _expr([const DiceGroup(type: DiceType.d20, count: 1)]),
        contextKind: RollContextKind.skillCheck,
        contextName: 'Stealth',
      );
      expect(twenty.attackOutcome, RollAttackOutcome.natural20);
      expect(one.attackOutcome, RollAttackOutcome.natural1);
      expect(check.attackOutcome, RollAttackOutcome.none);
      expect(check.keptD20Value, 20);

      final damage = _expr([
        const DiceGroup(type: DiceType.d8, count: 2),
      ], modifier: 3);
      final critical = doubleDiceForCritical(damage);
      expect(critical.groups.single.count, 4);
      expect(critical.modifier, 3);
    });

    test('parses common weapon formulas', () {
      final parsed = parseDiceFormula('2d6 + 1d4 - 2');
      expect(parsed.groups[0].type, DiceType.d6);
      expect(parsed.groups[0].count, 2);
      expect(parsed.groups[1].type, DiceType.d4);
      expect(parsed.modifier, -2);
      final versatile = parseDiceFormula('1d8 + 3 / 1d10 + 3');
      expect(versatile.groups.single.count, 1);
      expect(versatile.modifier, 3);
      expect(parseDiceFormula('').isEmpty, isTrue);
    });
  });
}
