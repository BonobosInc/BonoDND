import 'dart:math';

import 'package:dnd/classes/dice/dice_models.dart';
import 'package:uuid/uuid.dart';

const int kMaxDicePerRoll = 100;

class DiceExpressionException implements Exception {
  const DiceExpressionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class DiceRollEngine {
  DiceRollEngine({Random? random, Uuid? uuid, DateTime Function()? clock})
    : _random = random ?? Random.secure(),
      _uuid = uuid ?? const Uuid(),
      _clock = clock ?? DateTime.now;

  final Random _random;
  final Uuid _uuid;
  final DateTime Function() _clock;

  DiceRollResult roll({
    required DiceExpression expression,
    required RollContextKind contextKind,
    required String contextName,
    RollMode mode = RollMode.normal,
    int? characterId,
    String? characterName,
    String? sessionId,
    String? sessionName,
    RollSetupKind? sourceKind,
    int? sourceId,
    bool isCritical = false,
  }) {
    validate(expression, mode: mode);
    final rolledGroups = <RolledGroup>[];
    var total = 0;

    for (final group in expression.groups) {
      final rolledDice = <RolledDie>[];
      if (group.type == DiceType.d20 &&
          mode != RollMode.normal &&
          group.count == 1) {
        final first = _rollDie(DiceType.d20);
        final second = _rollDie(DiceType.d20);
        final keepFirst = mode == RollMode.advantage
            ? first >= second
            : first <= second;
        rolledDice
          ..add(RolledDie(value: first, kept: keepFirst))
          ..add(RolledDie(value: second, kept: !keepFirst));
        total += keepFirst ? first : second;
      } else {
        for (var i = 0; i < group.count; i++) {
          final value = _rollDie(group.type);
          rolledDice.add(RolledDie(value: value));
          total += value;
        }
      }
      rolledGroups.add(
        RolledGroup(type: group.type, dice: rolledDice, label: group.label),
      );
    }

    total += expression.modifier;

    return DiceRollResult(
      id: _uuid.v4(),
      createdAt: _clock().toUtc(),
      expression: expression,
      rolledGroups: rolledGroups,
      total: total,
      mode: mode,
      contextKind: contextKind,
      contextName: contextName,
      characterId: characterId,
      characterName: characterName,
      sessionId: sessionId,
      sessionName: sessionName,
      sourceKind: sourceKind,
      sourceId: sourceId,
      isCritical: isCritical,
    );
  }

  int _rollDie(DiceType type) => _random.nextInt(type.sides) + 1;

  static void validate(
    DiceExpression expression, {
    RollMode mode = RollMode.normal,
  }) {
    if (expression.isEmpty) {
      throw const DiceExpressionException('Choose at least one die.');
    }
    final totalDice = expression.totalDice;
    if (totalDice < 1 || totalDice > kMaxDicePerRoll) {
      throw const DiceExpressionException(
        'A roll must contain between 1 and $kMaxDicePerRoll dice.',
      );
    }
    for (final group in expression.groups) {
      if (group.count < 1) {
        throw const DiceExpressionException('Dice count must be positive.');
      }
    }
    if (mode != RollMode.normal && !expression.supportsRollMode) {
      throw const DiceExpressionException(
        'Advantage and disadvantage require exactly one d20.',
      );
    }
  }
}

DiceExpression doubleDiceForCritical(DiceExpression expression) {
  return expression.copyWith(
    groups: expression.groups
        .map((group) => group.copyWith(count: group.count * 2))
        .toList(),
  );
}

DiceExpression parseDiceFormula(String raw, {int? modifier}) {
  final input = raw.split('/').first.trim();
  if (input.isEmpty) return DiceExpression();
  final groups = <DiceGroup>[];
  var parsedModifier = 0;
  final pattern = RegExp(r'([+-]?)\s*(?:(\d*)\s*[dD]\s*(\d+)|(\d+))');
  for (final match in pattern.allMatches(input)) {
    final sign = match.group(1) == '-' ? -1 : 1;
    final dieSides = match.group(3);
    if (dieSides != null) {
      final type = DiceType.tryParse(dieSides);
      final countText = match.group(2) ?? '';
      final count = countText.isEmpty ? 1 : int.tryParse(countText) ?? 1;
      if (type != null && count > 0) {
        final existing = groups.indexWhere((group) => group.type == type);
        if (existing >= 0) {
          groups[existing] = groups[existing].copyWith(
            count: groups[existing].count + count,
          );
        } else {
          groups.add(DiceGroup(type: type, count: count));
        }
      }
    } else {
      parsedModifier += sign * (int.tryParse(match.group(4) ?? '') ?? 0);
    }
  }
  final finalModifier = modifier ?? parsedModifier;
  return DiceExpression(
    groups: groups,
    modifierSources: finalModifier == 0
        ? const []
        : [
            RollModifierSource(
              key: modifier == null ? 'modifier' : 'bonus',
              value: finalModifier,
            ),
          ],
  );
}
