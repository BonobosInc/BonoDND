import 'dart:convert';

import 'package:dnd/classes/wiki_classes.dart';

/// Structured creator metadata exported in the optional `<creator>` payload of
/// compendium XML. All parsing is defensive: older compendiums have no payload
/// and malformed payloads must never break the creator.
class CreatorMechanics {
  final int schema;
  final int? hitDie;
  final CreatorAbilityRules? ability;
  final List<CreatorProficiencyGrant> proficiencyGrants;
  final List<CreatorProficiencyGrant> expertiseGrants;
  final List<CreatorSpellGrant> spellGrants;
  final List<OriginFeatRef> originFeats;
  final List<EquipmentGroup> equipmentGroups;
  final CreatorSpellcasting? spellcasting;
  final bool manual;

  const CreatorMechanics({
    this.schema = 1,
    this.hitDie,
    this.ability,
    this.proficiencyGrants = const [],
    this.expertiseGrants = const [],
    this.spellGrants = const [],
    this.originFeats = const [],
    this.equipmentGroups = const [],
    this.spellcasting,
    this.manual = false,
  });

  static CreatorMechanics? parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return CreatorMechanics.fromMap(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  factory CreatorMechanics.forClass(ClassData data) =>
      parse(data.creatorJson) ?? const CreatorMechanics();

  factory CreatorMechanics.forRace(RaceData data) =>
      parse(data.creatorJson) ?? const CreatorMechanics();

  factory CreatorMechanics.forBackground(BackgroundData data) =>
      parse(data.creatorJson) ?? const CreatorMechanics();

  factory CreatorMechanics.forFeat(FeatData data) =>
      parse(data.creatorJson) ?? const CreatorMechanics();

  factory CreatorMechanics.fromMap(Map<String, dynamic> map) {
    final abilityMap = map['ability'];
    return CreatorMechanics(
      schema: _asInt(map['schema']) ?? 1,
      hitDie: _asInt(map['hitDie']),
      ability: abilityMap is Map
          ? CreatorAbilityRules.fromMap(Map<String, dynamic>.from(abilityMap))
          : null,
      proficiencyGrants: _listOfMaps(
        map['proficiencyGrants'],
      ).map(CreatorProficiencyGrant.fromMap).toList(),
      expertiseGrants: _listOfMaps(
        map['expertiseGrants'],
      ).map(CreatorProficiencyGrant.fromMap).toList(),
      spellGrants: _listOfMaps(
        map['spellGrants'],
      ).map(CreatorSpellGrant.fromMap).toList(),
      originFeats: _listOfMaps(
        map['originFeats'],
      ).map(OriginFeatRef.fromMap).toList(),
      equipmentGroups: _listOfMaps(
        map['equipmentGroups'],
      ).map(EquipmentGroup.fromMap).toList(),
      spellcasting: map['spellcasting'] is Map
          ? CreatorSpellcasting.fromMap(
              Map<String, dynamic>.from(map['spellcasting'] as Map),
            )
          : null,
      manual: map['manual'] == true,
    );
  }
}

class CreatorAbilityRules {
  final Map<String, int> fixed;
  final List<AbilityChoice> choices;

  const CreatorAbilityRules({this.fixed = const {}, this.choices = const []});

  bool get isEmpty => fixed.isEmpty && choices.isEmpty;
  bool get isNotEmpty => !isEmpty;

  factory CreatorAbilityRules.fromMap(Map<String, dynamic> map) {
    final fixed = <String, int>{};
    final rawFixed = map['fixed'];
    if (rawFixed is Map) {
      rawFixed.forEach((key, value) {
        final amount = _asInt(value);
        if (amount != null && amount != 0) fixed[key.toString()] = amount;
      });
    }
    final choices = _listOfMaps(
      map['choices'],
    ).map(AbilityChoice.fromMap).toList();
    return CreatorAbilityRules(fixed: fixed, choices: choices);
  }

  /// Flatten fixed bonuses into one alternative so the custom allocator can
  /// treat legacy fixed bonuses like any other bonus pattern.
  List<AbilityChoice> get allPatterns {
    final result = <AbilityChoice>[];
    if (fixed.isNotEmpty) {
      final amounts = fixed.values.toList()..sort((a, b) => b.compareTo(a));
      result.add(
        AbilityChoice(
          from: fixed.keys.toList(),
          amounts: amounts,
        ),
      );
    }
    result.addAll(choices);
    return result;
  }
}

class AbilityChoice {
  final List<String> from;
  final List<int> amounts;

  const AbilityChoice({required this.from, required this.amounts});

  factory AbilityChoice.fromMap(Map<String, dynamic> map) {
    return AbilityChoice(
      from: (map['from'] is List)
          ? (map['from'] as List).map((e) => e.toString()).toList()
          : const [],
      amounts: (map['amounts'] is List)
          ? (map['amounts'] as List)
                .map((e) => _asInt(e) ?? 1)
                .toList()
          : const [1],
    );
  }

  int get total => amounts.fold(0, (a, b) => a + b);
}

class CreatorProficiencyGrant {
  final String kind;
  final List<String> fixed;
  final List<ProficiencyChoice> choices;

  const CreatorProficiencyGrant({
    required this.kind,
    this.fixed = const [],
    this.choices = const [],
  });

  factory CreatorProficiencyGrant.fromMap(Map<String, dynamic> map) {
    return CreatorProficiencyGrant(
      kind: map['kind']?.toString() ?? 'skill',
      fixed: _stringList(map['fixed']),
      choices: _listOfMaps(
        map['choices'],
      ).map(ProficiencyChoice.fromMap).toList(),
    );
  }
}

class ProficiencyChoice {
  final int count;
  final List<String> from;

  const ProficiencyChoice({required this.count, required this.from});

  factory ProficiencyChoice.fromMap(Map<String, dynamic> map) {
    return ProficiencyChoice(
      count: _asInt(map['choose']) ?? 1,
      from: _stringList(map['from']),
    );
  }
}

class CreatorSpellGrant {
  final String id;
  final String name;
  final String? variant;
  final String? ability;
  final List<String> abilityChoices;
  final List<GrantedSpellRule> rules;

  const CreatorSpellGrant({
    required this.id,
    required this.name,
    this.variant,
    this.ability,
    this.abilityChoices = const [],
    this.rules = const [],
  });

  factory CreatorSpellGrant.fromMap(Map<String, dynamic> map) {
    return CreatorSpellGrant(
      id: map['id']?.toString() ?? 'grant',
      name: map['name']?.toString() ?? 'Granted Spells',
      variant: map['variant']?.toString(),
      ability: map['ability']?.toString(),
      abilityChoices: _stringList(map['abilityChoices']),
      rules: _listOfMaps(
        map['rules'],
      ).map(GrantedSpellRule.fromMap).toList(),
    );
  }
}

class GrantedSpellRule {
  final String kind;
  final int count;
  final Map<String, dynamic> filter;
  final String? frequency;

  const GrantedSpellRule({
    required this.kind,
    required this.count,
    this.filter = const {},
    this.frequency,
  });

  factory GrantedSpellRule.fromMap(Map<String, dynamic> map) {
    return GrantedSpellRule(
      kind: map['kind']?.toString() ?? 'known',
      count: _asInt(map['count']) ?? 1,
      filter: map['filter'] is Map
          ? Map<String, dynamic>.from(map['filter'] as Map)
          : const {},
      frequency: map['frequency']?.toString(),
    );
  }

  int? get level => _asInt(filter['level']);
  bool get levelNot => filter['levelNot'] == true;
  String? get className => filter['className']?.toString();
  String? get spellName => filter['name']?.toString();
  String? get school => filter['school']?.toString();
}

class OriginFeatRef {
  final String name;
  final String displayName;
  final String source;
  final String? preset;

  const OriginFeatRef({
    required this.name,
    required this.displayName,
    this.source = '',
    this.preset,
  });

  factory OriginFeatRef.fromMap(Map<String, dynamic> map) {
    final name = map['name']?.toString() ?? '';
    return OriginFeatRef(
      name: name,
      displayName: map['displayName']?.toString() ?? name,
      source: map['source']?.toString() ?? '',
      preset: map['preset']?.toString(),
    );
  }
}

class CreatorSpellcasting {
  final String ability;
  final String mode;
  final bool rulesMissing;
  final Map<int, CreatorSpellLevel> levels;

  const CreatorSpellcasting({
    required this.ability,
    required this.mode,
    this.rulesMissing = false,
    this.levels = const {},
  });

  factory CreatorSpellcasting.fromMap(Map<String, dynamic> map) {
    final levels = <int, CreatorSpellLevel>{};
    final rawLevels = map['levels'];
    if (rawLevels is Map) {
      rawLevels.forEach((key, value) {
        final level = int.tryParse(key.toString());
        if (level != null && value is Map) {
          levels[level] = CreatorSpellLevel.fromMap(
            level,
            Map<String, dynamic>.from(value),
            map['mode']?.toString() ?? 'prepared',
          );
        }
      });
    }
    return CreatorSpellcasting(
      ability: map['ability']?.toString() ?? '',
      mode: map['mode']?.toString() ?? 'prepared',
      rulesMissing: map['rulesMissing'] == true,
      levels: levels,
    );
  }
}

class CreatorSpellLevel {
  final int cantrips;
  final int? value;
  final SpellCountFormula? formula;
  final bool fallback;

  const CreatorSpellLevel({
    this.cantrips = 0,
    this.value,
    this.formula,
    this.fallback = false,
  });

  factory CreatorSpellLevel.fromMap(
    int level,
    Map<String, dynamic> map,
    String mode,
  ) {
    int? value;
    SpellCountFormula? formula;
    final count = map[mode];
    if (count is Map) {
      value = _asInt(count['value']);
      final rawFormula = count['formula'];
      if (rawFormula is Map) {
        formula = SpellCountFormula.fromMap(
          Map<String, dynamic>.from(rawFormula),
        );
      }
    }
    return CreatorSpellLevel(
      cantrips: _asInt(map['cantrips']) ?? 0,
      value: value,
      formula: formula,
      fallback: map['fallback'] == true,
    );
  }
}

class SpellCountFormula {
  final int abilityMultiplier;
  final int levelMultiplier;
  final bool halfLevel;
  final bool roundUp;
  final int min;

  const SpellCountFormula({
    this.abilityMultiplier = 1,
    this.levelMultiplier = 0,
    this.halfLevel = false,
    this.roundUp = false,
    this.min = 1,
  });

  factory SpellCountFormula.fromMap(Map<String, dynamic> map) {
    return SpellCountFormula(
      abilityMultiplier: _asInt(map['abilityMultiplier']) ?? 1,
      levelMultiplier: _asInt(map['levelMultiplier']) ?? 0,
      halfLevel: map['halfLevel'] == true,
      roundUp: map['roundUp'] == true,
      min: _asInt(map['min']) ?? 1,
    );
  }

  int evaluate({required int level, required int abilityModifier}) {
    final half = roundUp ? (level / 2).ceil() : level ~/ 2;
    final levelPart = halfLevel ? half : level * levelMultiplier;
    final raw = abilityModifier * abilityMultiplier + levelPart;
    return raw < min ? min : raw;
  }
}

class EquipmentGroup {
  final String id;
  final List<EquipmentOption> options;

  const EquipmentGroup({required this.id, this.options = const []});

  factory EquipmentGroup.fromMap(Map<String, dynamic> map) {
    return EquipmentGroup(
      id: map['id']?.toString() ?? 'equipment',
      options: _listOfMaps(
        map['options'],
      ).map(EquipmentOption.fromMap).toList(),
    );
  }
}

class EquipmentOption {
  final String key;
  final String label;
  final List<EquipmentItemRef> items;
  final EquipmentCurrency currency;
  final List<FlexibleEquipment> flexible;

  const EquipmentOption({
    required this.key,
    required this.label,
    this.items = const [],
    this.currency = const EquipmentCurrency(),
    this.flexible = const [],
  });

  factory EquipmentOption.fromMap(Map<String, dynamic> map) {
    final rawCurrency = map['currency'];
    return EquipmentOption(
      key: map['key']?.toString() ?? 'a',
      label: map['label']?.toString() ?? '',
      items: _listOfMaps(
        map['items'],
      ).map(EquipmentItemRef.fromMap).toList(),
      currency: rawCurrency is Map
          ? EquipmentCurrency.fromMap(
              Map<String, dynamic>.from(rawCurrency),
            )
          : const EquipmentCurrency(),
      flexible: _listOfMaps(
        map['flexible'],
      ).map(FlexibleEquipment.fromMap).toList(),
    );
  }
}

class EquipmentItemRef {
  final String name;
  final String key;
  final String source;
  final int quantity;
  final bool custom;
  final String? displayName;

  const EquipmentItemRef({
    required this.name,
    this.key = '',
    this.source = '',
    this.quantity = 1,
    this.custom = false,
    this.displayName,
  });

  factory EquipmentItemRef.fromMap(Map<String, dynamic> map) {
    return EquipmentItemRef(
      name: map['name']?.toString() ?? '',
      key: map['key']?.toString() ?? '',
      source: map['source']?.toString() ?? '',
      quantity: _asInt(map['quantity']) ?? 1,
      custom: map['custom'] == true,
      displayName: map['displayName']?.toString(),
    );
  }
}

class FlexibleEquipment {
  final String type;
  final String category;
  final String label;
  final int count;

  const FlexibleEquipment({
    required this.type,
    required this.category,
    required this.label,
    this.count = 1,
  });

  factory FlexibleEquipment.fromMap(Map<String, dynamic> map) {
    return FlexibleEquipment(
      type: map['type']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      label: map['label']?.toString() ?? '',
      count: _asInt(map['count']) ?? 1,
    );
  }
}

class EquipmentCurrency {
  final int gp;
  final int sp;
  final int cp;

  const EquipmentCurrency({this.gp = 0, this.sp = 0, this.cp = 0});

  factory EquipmentCurrency.fromMap(Map<String, dynamic> map) {
    return EquipmentCurrency(
      gp: _asInt(map['gp']) ?? 0,
      sp: _asInt(map['sp']) ?? 0,
      cp: _asInt(map['cp']) ?? 0,
    );
  }

  bool get isZero => gp == 0 && sp == 0 && cp == 0;

  EquipmentCurrency operator +(EquipmentCurrency other) =>
      EquipmentCurrency(
        gp: gp + other.gp,
        sp: sp + other.sp,
        cp: cp + other.cp,
      );
}

// ---------------------------------------------------------------------------
// Shared helpers and legacy fallbacks
// ---------------------------------------------------------------------------

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

List<String> _stringList(dynamic value) {
  if (value is List) return value.map((e) => e.toString()).toList();
  return const [];
}

List<Map<String, dynamic>> _listOfMaps(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

int parseHitDieFaces(String raw, {int fallback = 8}) {
  final match = RegExp(r'(\d+)').firstMatch(raw);
  return match == null ? fallback : int.tryParse(match.group(1)!) ?? fallback;
}

int abilityModifier(int score) => ((score - 10) / 2).floor();

const List<String> abilityKeys = ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'];

const Map<String, String> abilityNamesToKeys = {
  'strength': 'STR',
  'str': 'STR',
  'dexterity': 'DEX',
  'dex': 'DEX',
  'constitution': 'CON',
  'con': 'CON',
  'intelligence': 'INT',
  'int': 'INT',
  'wisdom': 'WIS',
  'wis': 'WIS',
  'charisma': 'CHA',
  'cha': 'CHA',
};

const List<String> creatorSkillKeys = [
  'acrobatics',
  'animal_handling',
  'arcana',
  'athletics',
  'deception',
  'history',
  'insight',
  'intimidation',
  'investigation',
  'medicine',
  'nature',
  'perception',
  'performance',
  'persuasion',
  'religion',
  'sleight_of_hand',
  'stealth',
  'survival',
];

const Map<String, String> _skillNameToKey = {
  'acrobatics': 'acrobatics',
  'animal handling': 'animal_handling',
  'animalhandling': 'animal_handling',
  'arcana': 'arcana',
  'athletics': 'athletics',
  'deception': 'deception',
  'history': 'history',
  'insight': 'insight',
  'intimidation': 'intimidation',
  'investigation': 'investigation',
  'medicine': 'medicine',
  'nature': 'nature',
  'perception': 'perception',
  'performance': 'performance',
  'persuasion': 'persuasion',
  'religion': 'religion',
  'sleight of hand': 'sleight_of_hand',
  'sleightofhand': 'sleight_of_hand',
  'stealth': 'stealth',
  'survival': 'survival',
};

String? skillKeyFromName(String value) {
  final normalized = value.trim().toLowerCase().replaceAll('_', ' ');
  return _skillNameToKey[normalized] ?? _skillNameToKey[normalized.replaceAll(' ', '')];
}

/// Legacy fallback for compendiums without structured racial ability data.
CreatorAbilityRules? legacyAbilityRulesFromText(String raw) {
  if (raw.trim().isEmpty) return null;
  final regex = RegExp(
    r'(strength|dexterity|constitution|intelligence|wisdom|charisma|str|dex|con|int|wis|cha)\s*\+?(\d+)',
    caseSensitive: false,
  );
  final fixed = <String, int>{};
  for (final match in regex.allMatches(raw)) {
    final key = abilityNamesToKeys[match.group(1)!.toLowerCase()];
    final value = int.tryParse(match.group(2)!);
    if (key != null && value != null) fixed[key] = value;
  }
  if (fixed.isEmpty) return null;
  return CreatorAbilityRules(fixed: fixed);
}

/// Fixed skill names found in the legacy proficiency text. Entries such as
/// "Choose from ..." or "Any 2" are ignored (they cannot be represented
/// without the structured exporter payload).
List<String> legacyFixedSkillKeys(String raw) {
  final result = <String>[];
  for (final part in raw.split(',')) {
    final key = skillKeyFromName(part);
    if (key != null && !result.contains(key)) result.add(key);
  }
  return result;
}

Map<String, String> savingThrowFieldsByAbility = const {
  'Strength': 'STR',
  'Dexterity': 'DEX',
  'Constitution': 'CON',
  'Intelligence': 'INT',
  'Wisdom': 'WIS',
  'Charisma': 'CHA',
};
