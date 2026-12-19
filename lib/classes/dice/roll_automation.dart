import 'dart:convert';

import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/weapon_property_codes.dart';
import 'package:dnd/configs/defines.dart';

/// Decodes optional `<automation>` metadata. Invalid or non-object JSON is
/// ignored so legacy or malformed entries never break import or rolling.
Map<String, dynamic>? decodeRollAutomationMap(dynamic raw) {
  if (raw == null) return null;
  dynamic decoded;
  if (raw is Map) {
    decoded = raw;
  } else {
    final text = raw.toString().trim();
    if (text.isEmpty) return null;
    try {
      decoded = jsonDecode(text);
    } catch (_) {
      return null;
    }
  }
  if (decoded is! Map) return null;
  return Map<String, dynamic>.from(decoded);
}

/// Returns normalized compact JSON for valid object metadata, or an empty
/// string when the value is absent/malformed.
String normalizeRollAutomationJson(dynamic raw) {
  final map = decodeRollAutomationMap(raw);
  if (map == null || map.isEmpty) return '';
  return jsonEncode(map);
}

List<String> _stringList(dynamic value) {
  if (value is List) {
    return value
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
  if (value is String && value.trim().isNotEmpty) return [value.trim()];
  return const [];
}

int _asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

int _parseSignedInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty) return 0;
  final match = RegExp(r'[+-]?\d+').firstMatch(text);
  return match == null ? 0 : int.tryParse(match.group(0)!) ?? 0;
}

String _cleanFormula(String? raw) {
  final text = raw?.trim() ?? '';
  if (text.isEmpty) return '';
  return text.replaceAll(RegExp(r'\s*([+-])\s*'), r'$1');
}

class SpellAutomationConfig {
  const SpellAutomationConfig({
    this.attack = false,
    this.saveAbilities = const [],
    this.primaryFormula,
    this.primaryKind = 'damage',
    this.primaryDamageType,
    this.addSpellcastingModifier = false,
    this.cantripScaling = const {},
    this.upcastIncrement,
    this.upcastSlotStep = 1,
  });

  final bool attack;
  final List<String> saveAbilities;
  final String? primaryFormula;
  final String primaryKind;
  final String? primaryDamageType;
  final bool addSpellcastingModifier;
  final Map<int, String> cantripScaling;
  final String? upcastIncrement;
  final int upcastSlotStep;

  bool get hasAnyData =>
      attack ||
      saveAbilities.isNotEmpty ||
      (primaryFormula != null && primaryFormula!.isNotEmpty) ||
      cantripScaling.isNotEmpty ||
      (upcastIncrement != null && upcastIncrement!.isNotEmpty);

  factory SpellAutomationConfig.fromMap(Map<String, dynamic> map) {
    final primaryRaw = map['primary'];
    final primary = primaryRaw is Map
        ? Map<String, dynamic>.from(primaryRaw)
        : const <String, dynamic>{};
    final formula = _cleanFormula(primary['formula']?.toString());
    final scaling = <int, String>{};
    final scalingRaw = map['cantripScaling'];
    if (scalingRaw is Map) {
      for (final entry in scalingRaw.entries) {
        final level = int.tryParse(entry.key.toString());
        final value = _cleanFormula(entry.value?.toString());
        if (level != null && value.isNotEmpty) scaling[level] = value;
      }
    }
    final upcastRaw = map['upcast'];
    final upcast = upcastRaw is Map
        ? Map<String, dynamic>.from(upcastRaw)
        : const <String, dynamic>{};
    final increment = _cleanFormula(upcast['increment']?.toString());
    return SpellAutomationConfig(
      attack: map['attack'] == true,
      saveAbilities: _stringList(map['saveAbilities'])
          .map((value) => value.toLowerCase())
          .toList(growable: false),
      primaryFormula: formula.isEmpty ? null : formula,
      primaryKind:
          (primary['kind']?.toString().trim().toLowerCase() == 'healing')
          ? 'healing'
          : 'damage',
      primaryDamageType:
          primary['damageType']?.toString().trim().isEmpty == false
          ? primary['damageType'].toString().trim().toLowerCase()
          : null,
      addSpellcastingModifier: primary['addSpellcastingModifier'] == true,
      cantripScaling: Map.unmodifiable(scaling),
      upcastIncrement: increment.isEmpty ? null : increment,
      upcastSlotStep: _asInt(upcast['slotStep'], fallback: 1).clamp(1, 9),
    );
  }

  static SpellAutomationConfig fromLegacyDescription({
    required String description,
    required int level,
  }) {
    final text = description.trim();
    if (text.isEmpty) return const SpellAutomationConfig();
    final lower = text.toLowerCase();
    final attack = lower.contains('spell attack');

    final saves = <String>[];
    final saveRe = RegExp(
      r'\b(strength|dexterity|constitution|intelligence|wisdom|charisma)\s+saving throw\b',
      caseSensitive: false,
    );
    for (final match in saveRe.allMatches(text)) {
      final value = match.group(1)!.toLowerCase();
      if (!saves.contains(value)) saves.add(value);
    }

    String? formula;
    var kind = 'damage';
    var addModifier = false;

    final healRe = RegExp(
      r'(?:regains?|restores?)\b[^.]{0,140}?(\d+d\d+(?:\s*[+-]\s*\d+)?)',
      caseSensitive: false,
    );
    final healMatch = healRe.firstMatch(text);
    if (healMatch != null) {
      formula = _cleanFormula(healMatch.group(1));
      kind = 'healing';
      final start = (healMatch.start - 40).clamp(0, text.length);
      final end = (healMatch.end + 120).clamp(0, text.length);
      addModifier = text
          .substring(start, end)
          .toLowerCase()
          .contains('spellcasting ability modifier');
    }

    if (formula == null) {
      final damageRe = RegExp(
        r'(?:takes?|deals?|taking)\s+(?:an extra\s+)?(\d+d\d+(?:\s*[+-]\s*\d+)?)(?:\s+[a-z]+)?\s+damage',
        caseSensitive: false,
      );
      var match = damageRe.firstMatch(text);
      if (match == null) {
        final genericDamageRe = RegExp(
          r'(\d+d\d+(?:\s*[+-]\s*\d+)?)(?:\s+[a-z]+)?\s+damage',
          caseSensitive: false,
        );
        match = genericDamageRe.firstMatch(text);
      }
      if (match != null) {
        formula = _cleanFormula(match.group(1));
        final start = (match.start - 40).clamp(0, text.length);
        final end = (match.end + 120).clamp(0, text.length);
        addModifier = text
            .substring(start, end)
            .toLowerCase()
            .contains('spellcasting ability modifier');
      }
    }

    final scaling = <int, String>{};
    if (level == 0 && formula != null) {
      for (final levelValue in [5, 11, 17]) {
        final pattern = RegExp(
          '$levelValue(?:th|st|nd|rd)\\s+level\\s*\\(([^)]+)\\)',
          caseSensitive: false,
        );
        final match = pattern.firstMatch(text);
        if (match != null) {
          final scaled = _cleanFormula(match.group(1));
          if (RegExp(
            r'^\d*d\d+(?:[+-]\d+)?$',
            caseSensitive: false,
          ).hasMatch(scaled)) {
            scaling[levelValue] = scaled;
          }
        }
      }
      if (scaling.isNotEmpty) scaling[1] = formula;
    }

    String? upcastIncrement;
    var slotStep = 1;
    if (level > 0 && formula != null) {
      final upcastRe = RegExp(
        r'(?:damage|healing)\s+increases?\s+by\s+(\d+d\d+(?:\s*[+-]\s*\d+)?)',
        caseSensitive: false,
      );
      final upcastMatch = upcastRe.firstMatch(text);
      if (upcastMatch != null) {
        upcastIncrement = _cleanFormula(upcastMatch.group(1));
        if (lower.contains('every two slot levels')) slotStep = 2;
      }
    }

    return SpellAutomationConfig(
      attack: attack,
      saveAbilities: List.unmodifiable(saves),
      primaryFormula: formula,
      primaryKind: kind,
      addSpellcastingModifier: formula != null && addModifier,
      cantripScaling: Map.unmodifiable(scaling),
      upcastIncrement: upcastIncrement,
      upcastSlotStep: slotStep,
    );
  }
}

class ItemAutomationConfig {
  const ItemAutomationConfig({
    this.weaponType = '',
    this.category = '',
    this.dmg1 = '',
    this.dmg2 = '',
    this.damageType = '',
    this.properties = const [],
    this.range = '',
    this.bonusAttack = 0,
    this.bonusDamage = 0,
  });

  final String weaponType;
  final String category;
  final String dmg1;
  final String dmg2;
  final String damageType;
  final List<String> properties;
  final String range;
  final int bonusAttack;
  final int bonusDamage;

  factory ItemAutomationConfig.fromMap(Map<String, dynamic> map) {
    return ItemAutomationConfig(
      weaponType: (map['weaponType'] ?? '').toString().trim().toUpperCase(),
      category: (map['category'] ?? '').toString().trim().toLowerCase(),
      dmg1: _cleanFormula(map['dmg1']?.toString()),
      dmg2: _cleanFormula(map['dmg2']?.toString()),
      damageType: (map['damageType'] ?? '').toString().trim(),
      properties: _stringList(map['properties']),
      range: (map['range'] ?? '').toString().trim(),
      bonusAttack: _asInt(map['bonusAttack']) != 0
          ? _asInt(map['bonusAttack'])
          : _parseSignedInt(map['bonusWeapon']),
      bonusDamage: _asInt(map['bonusDamage']) != 0
          ? _asInt(map['bonusDamage'])
          : _parseSignedInt(map['bonusWeapon']),
    );
  }

  factory ItemAutomationConfig.fromLegacyRow(Map<String, dynamic> row) {
    final properties = (row[Defines.weaponProperties] ?? '')
        .toString()
        .split(',')
        .map((part) => normalizeWeaponPropertyToken(part))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    final description = (row[Defines.weaponDescription] ?? '').toString();
    final name = (row[Defines.weaponName] ?? '').toString();
    var category = '';
    final profMatch = RegExp(
      r'Proficiency:\s*(simple|martial)',
      caseSensitive: false,
    ).firstMatch(description);
    if (profMatch != null) {
      category = profMatch.group(1)!.toLowerCase();
    }
    var bonus = 0;
    final bonusMatch = RegExp(
      r'([+-]\d+)\s+bonus to (?:attack and damage rolls|attack rolls(?: and damage rolls)?|weapon attacks)',
      caseSensitive: false,
    ).firstMatch(description);
    if (bonusMatch != null) {
      bonus = _parseSignedInt(bonusMatch.group(1));
    }
    if (bonus == 0) {
      final nameMatch = RegExp(
        r'\s(?:\+|plus)\s*(\d+)\s*$',
        caseSensitive: false,
      ).firstMatch(name);
      if (nameMatch != null) bonus = int.tryParse(nameMatch.group(1)!) ?? 0;
    }
    final range = (row[Defines.weaponReach] ?? '').toString().trim();
    String dmg2 = '';
    final versatileMatch = RegExp(
      r'Versatile:\s*(\d+d\d+(?:\s*[+-]\s*\d+)?)',
      caseSensitive: false,
    ).firstMatch(description);
    if (versatileMatch != null) {
      dmg2 = _cleanFormula(versatileMatch.group(1));
    }
    final lowerDesc = description.toLowerCase();
    String weaponType = '';
    if (lowerDesc.contains('ranged weapon') ||
        properties.any((p) => p.toLowerCase().contains('ammunition'))) {
      weaponType = 'R';
    }
    return ItemAutomationConfig(
      weaponType: weaponType,
      category: category,
      dmg1: _cleanFormula(row[Defines.weaponDamage]?.toString()),
      dmg2: dmg2,
      damageType: (row[Defines.weaponDamageType] ?? '').toString().trim(),
      properties: properties,
      range: range,
      bonusAttack: bonus,
      bonusDamage: bonus,
    );
  }
}

class SpellRollAutomation {
  const SpellRollAutomation({
    required this.config,
    required this.baseLevel,
    required this.characterLevel,
  });

  final SpellAutomationConfig config;
  final int baseLevel;
  final int characterLevel;

  bool get hasUpcast =>
      baseLevel > 0 &&
      baseLevel < 9 &&
      config.upcastIncrement != null &&
      config.upcastIncrement!.isNotEmpty;

  List<int> get castLevels => hasUpcast
      ? [for (var level = baseLevel; level <= 9; level++) level]
      : const [];

  List<String> get saveAbilities => config.saveAbilities;

  SpellRollSetup setupAt(int castLevel) {
    String? formula = config.primaryFormula;
    var repetitions = 0;
    if (baseLevel == 0 && config.cantripScaling.isNotEmpty) {
      final level = characterLevel < 1 ? 1 : characterLevel;
      final keys = config.cantripScaling.keys.toList()..sort();
      var chosen = keys.first;
      for (final key in keys) {
        if (level >= key) chosen = key;
      }
      formula = config.cantripScaling[chosen] ?? formula;
    } else if (hasUpcast && castLevel > baseLevel) {
      final delta = castLevel - baseLevel;
      repetitions = delta ~/ config.upcastSlotStep.clamp(1, 9);
    }

    if (formula == null || formula.isEmpty) {
      return SpellRollSetup(attackEnabled: config.attack);
    }

    var expression = parseDiceFormula(formula);
    if (repetitions > 0 && config.upcastIncrement != null) {
      expression = _combineExpressions(
        expression,
        parseDiceFormula(config.upcastIncrement!),
        repetitions,
      );
    }
    return SpellRollSetup(
      attackEnabled: config.attack,
      damageEnabled: expression.groups.isNotEmpty,
      damageBonus: expression.modifier,
      damageGroups: expression.groups,
      addSpellcastingModifier: config.addSpellcastingModifier,
    );
  }

  bool get hasUsableSetup => isSpellRollSetupUsable(setupAt(baseLevel));
}

DiceExpression _combineExpressions(
  DiceExpression base,
  DiceExpression increment,
  int repetitions,
) {
  final groups = List<DiceGroup>.from(base.groups);
  var modifier = base.modifier;
  for (var index = 0; index < repetitions; index++) {
    for (final group in increment.groups) {
      final existing = groups.indexWhere(
        (candidate) =>
            candidate.type == group.type && candidate.label == group.label,
      );
      if (existing >= 0) {
        groups[existing] = groups[existing].copyWith(
          count: groups[existing].count + group.count,
        );
      } else {
        groups.add(group);
      }
    }
    modifier += increment.modifier;
  }
  return DiceExpression(
    groups: groups,
    modifierSources: modifier == 0
        ? const []
        : [RollModifierSource(key: 'damageBonus', value: modifier)],
  );
}

SpellRollAutomation? buildSpellRollAutomation(
  Map<String, dynamic> spellRow,
  CharacterRollSnapshot snapshot,
) {
  final automationMap = decodeRollAutomationMap(spellRow['automation']);
  final level = _asInt(spellRow['level'], fallback: 0).clamp(0, 9);
  final config = automationMap != null
      ? SpellAutomationConfig.fromMap(automationMap)
      : SpellAutomationConfig.fromLegacyDescription(
          description: (spellRow['description'] ?? '').toString(),
          level: level,
        );
  if (!config.hasAnyData) return null;
  return SpellRollAutomation(
    config: config,
    baseLevel: level,
    characterLevel: snapshot.level,
  );
}

WeaponRollSetup? buildAutomaticWeaponRollSetup(
  Map<String, dynamic> weaponRow,
  CharacterRollSnapshot snapshot,
) {
  final automationMap = decodeRollAutomationMap(weaponRow['automation']);
  final config = automationMap != null
      ? ItemAutomationConfig.fromMap(automationMap)
      : ItemAutomationConfig.fromLegacyRow(weaponRow);
  final storedDamage = _cleanFormula(
    weaponRow[Defines.weaponDamage]?.toString(),
  );
  final storedAttribute = (weaponRow[Defines.weaponAttr] ?? '')
      .toString()
      .trim()
      .toUpperCase();
  final storedBonusText = (weaponRow[Defines.weaponBonus] ?? '')
      .toString()
      .trim();
  final properties = config.properties.isNotEmpty
      ? config.properties
      : (weaponRow[Defines.weaponProperties] ?? '')
            .toString()
            .split(',')
            .map((part) => normalizeWeaponPropertyToken(part))
            .where((part) => part.isNotEmpty)
            .toList(growable: false);
  final automationHasData =
      automationMap != null &&
      (config.dmg1.isNotEmpty ||
          config.dmg2.isNotEmpty ||
          config.weaponType.isNotEmpty ||
          config.category.isNotEmpty ||
          config.properties.isNotEmpty ||
          config.bonusAttack != 0 ||
          config.bonusDamage != 0);
  final hasMeaningfulData =
      automationHasData ||
      storedDamage.isNotEmpty ||
      storedAttribute.isNotEmpty ||
      storedBonusText.isNotEmpty ||
      properties.isNotEmpty ||
      (weaponRow[Defines.weaponReach] ?? '').toString().trim().isNotEmpty;
  if (!hasMeaningfulData) return null;

  final lowerProps = properties.map((p) => p.toLowerCase()).toList();
  final finesse = lowerProps.any((p) => p.contains('finesse') || p == 'f');
  final thrown = lowerProps.any((p) => p.contains('thrown') || p == 't');
  final ranged =
      config.weaponType == 'R' ||
      lowerProps.any(
        (p) => p.contains('ammunition') || p == 'a' || p == 'af',
      ) ||
      (config.weaponType.isEmpty &&
          !finesse &&
          !thrown &&
          config.range.contains('/'));

  String ability;
  if (abilityStatFields.containsKey(storedAttribute)) {
    ability = storedAttribute;
  } else if (finesse) {
    ability =
        snapshot.abilityModifierFor('STR') >= snapshot.abilityModifierFor('DEX')
        ? 'STR'
        : 'DEX';
  } else if (ranged) {
    ability = 'DEX';
  } else {
    ability = 'STR';
  }

  final proficient = _resolveWeaponProficiency(
    weaponRow[Defines.weaponName]?.toString() ?? '',
    config,
    snapshot.proficiencies,
  );

  final hasStoredBonus = storedBonusText.isNotEmpty;
  final attackBonus = hasStoredBonus
      ? _parseSignedInt(storedBonusText)
      : config.bonusAttack;
  final enhancementDamage = hasStoredBonus ? 0 : config.bonusDamage;

  final damageFormula = storedDamage.isNotEmpty ? storedDamage : config.dmg1;
  final oneHanded = parseDiceFormula(damageFormula);
  final twoHanded = parseDiceFormula(config.dmg2);
  final hasTwoHanded =
      twoHanded.groups.isNotEmpty &&
      (lowerProps.any((p) => p.contains('versatile') || p == 'v') ||
          config.dmg2.isNotEmpty);

  final setup = WeaponRollSetup(
    attackAbility: ability,
    attackProficient: proficient,
    attackBonus: attackBonus,
    damageAbility: ability,
    damageBonus: oneHanded.modifier + enhancementDamage,
    damageGroups: oneHanded.groups,
    alternateDamageGroups: hasTwoHanded ? twoHanded.groups : const [],
    alternateDamageBonus: hasTwoHanded
        ? twoHanded.modifier + enhancementDamage
        : 0,
    twoHanded: false,
  );
  return isWeaponRollSetupUsable(setup) ? setup : null;
}

bool _resolveWeaponProficiency(
  String weaponName,
  ItemAutomationConfig config,
  Map<String, dynamic> proficiencies,
) {
  final simple = (proficiencies[Defines.profSimpleWeapon] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  final martial = (proficiencies[Defines.profMartialWeapon] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  final other = (proficiencies[Defines.profOtherWeapon] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  final list = (proficiencies[Defines.profWeaponList] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  final category = config.category.toLowerCase();
  final name = weaponName
      .toLowerCase()
      .replaceAll(RegExp(r'\s*\+\s*\d+\s*$'), '')
      .trim();

  bool truthy(String value) =>
      value == '1' || value == 'true' || value == 'yes';
  bool explicitFalse(String value) =>
      value == '0' || value == 'false' || value == 'no';

  if (category == 'simple' && truthy(simple)) return true;
  if (category == 'martial' && truthy(martial)) return true;
  if (truthy(other)) return true;
  if (list.isNotEmpty) {
    if (name.isNotEmpty && list.contains(name)) return true;
    if (category.isNotEmpty && list.contains(category)) return true;
    if (list.contains('simple') && category == 'simple') return true;
    if (list.contains('martial') && category == 'martial') return true;
  }
  if (category == 'simple' && explicitFalse(simple)) return false;
  if (category == 'martial' && explicitFalse(martial)) return false;
  // Err toward proficient when the sheet does not clearly prove otherwise.
  return true;
}

bool isWeaponRollSetupUsable(WeaponRollSetup setup) {
  return setup.damageGroups.isNotEmpty ||
      setup.attackAbility != null ||
      setup.attackProficient ||
      setup.attackBonus != 0;
}

bool isSpellRollSetupUsable(SpellRollSetup setup) {
  return setup.attackEnabled ||
      (setup.damageEnabled && setup.damageGroups.isNotEmpty);
}
