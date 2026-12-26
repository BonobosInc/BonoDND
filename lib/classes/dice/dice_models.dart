enum DiceType {
  d4(4, 'd4'),
  d6(6, 'd6'),
  d8(8, 'd8'),
  d10(10, 'd10'),
  d12(12, 'd12'),
  d20(20, 'd20'),
  d100(100, 'd100');

  const DiceType(this.sides, this.id);

  final int sides;
  final String id;

  String get notation => 'd$sides';

  static DiceType? tryParse(Object? value) {
    if (value is DiceType) return value;
    final raw = value?.toString().trim().toLowerCase();
    if (raw == null || raw.isEmpty) return null;
    for (final type in DiceType.values) {
      if (type.id == raw || type.sides.toString() == raw) return type;
    }
    return null;
  }
}

enum RollMode {
  normal('normal'),
  advantage('advantage'),
  disadvantage('disadvantage');

  const RollMode(this.id);

  final String id;

  static RollMode fromId(Object? value) {
    final raw = value?.toString();
    return RollMode.values.firstWhere(
      (mode) => mode.id == raw,
      orElse: () => RollMode.normal,
    );
  }
}

enum RollContextKind {
  custom('custom'),
  abilityCheck('abilityCheck'),
  savingThrow('savingThrow'),
  skillCheck('skillCheck'),
  initiative('initiative'),
  weaponAttack('weaponAttack'),
  weaponDamage('weaponDamage'),
  spellAttack('spellAttack'),
  spellDamage('spellDamage');

  const RollContextKind(this.id);

  final String id;

  bool get isAttack =>
      this == RollContextKind.weaponAttack ||
      this == RollContextKind.spellAttack;

  bool get isDamage =>
      this == RollContextKind.weaponDamage ||
      this == RollContextKind.spellDamage;

  static RollContextKind fromId(Object? value) {
    final raw = value?.toString();
    return RollContextKind.values.firstWhere(
      (kind) => kind.id == raw,
      orElse: () => RollContextKind.custom,
    );
  }
}

enum RollSetupKind {
  weapon('weapon'),
  spell('spell');

  const RollSetupKind(this.id);

  final String id;

  static RollSetupKind fromId(Object? value) {
    final raw = value?.toString();
    return RollSetupKind.values.firstWhere(
      (kind) => kind.id == raw,
      orElse: () => RollSetupKind.weapon,
    );
  }
}

enum RollAttackOutcome { none, natural20, natural1 }

class DiceGroup {
  const DiceGroup({required this.type, required this.count, this.label});

  final DiceType type;
  final int count;
  final String? label;

  String get notation => '${count}d${type.sides}';

  DiceGroup copyWith({DiceType? type, int? count, String? label}) {
    return DiceGroup(
      type: type ?? this.type,
      count: count ?? this.count,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.id,
    'count': count,
    if (label != null && label!.isNotEmpty) 'label': label,
  };

  factory DiceGroup.fromJson(Map<String, dynamic> json) {
    final type = DiceType.tryParse(json['type']);
    if (type == null) throw const FormatException('Unknown dice type');
    return DiceGroup(
      type: type,
      count: (json['count'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString(),
    );
  }
}

/// A canonical modifier source key plus a display fallback.
///
/// Keys such as `STR` or `proficiency` can be localized when displayed.
class RollModifierSource {
  const RollModifierSource({
    required this.key,
    required this.value,
    this.label,
  });

  final String key;
  final int value;
  final String? label;

  Map<String, dynamic> toJson() => {
    'key': key,
    'value': value,
    if (label != null && label!.isNotEmpty) 'label': label,
  };

  factory RollModifierSource.fromJson(Map<String, dynamic> json) {
    return RollModifierSource(
      key: json['key']?.toString() ?? 'other',
      value: (json['value'] as num?)?.toInt() ?? 0,
      label: json['label']?.toString(),
    );
  }
}

class DiceExpression {
  DiceExpression({
    List<DiceGroup> groups = const [],
    List<RollModifierSource> modifierSources = const [],
  }) : groups = List.unmodifiable(groups),
       modifierSources = List.unmodifiable(modifierSources);

  final List<DiceGroup> groups;
  final List<RollModifierSource> modifierSources;

  int get modifier =>
      modifierSources.fold(0, (sum, source) => sum + source.value);

  int get totalDice => groups.fold(0, (sum, group) => sum + group.count);

  bool get isEmpty => groups.isEmpty;

  int get d20Count => groups
      .where((group) => group.type == DiceType.d20)
      .fold(0, (sum, group) => sum + group.count);

  /// Advantage/disadvantage is only valid when exactly one d20 is rolled.
  bool get supportsRollMode => d20Count == 1;

  DiceExpression copyWith({
    List<DiceGroup>? groups,
    List<RollModifierSource>? modifierSources,
  }) {
    return DiceExpression(
      groups: groups ?? this.groups,
      modifierSources: modifierSources ?? this.modifierSources,
    );
  }

  DiceExpression addDie(DiceType type, {String? label, int count = 1}) {
    final next = List<DiceGroup>.from(groups);
    final index = next.indexWhere(
      (group) => group.type == type && group.label == label,
    );
    if (index >= 0) {
      next[index] = next[index].copyWith(count: next[index].count + count);
    } else {
      next.add(DiceGroup(type: type, count: count, label: label));
    }
    return copyWith(groups: next);
  }

  DiceExpression removeDieGroup(int index) {
    final next = List<DiceGroup>.from(groups)..removeAt(index);
    return copyWith(groups: next);
  }

  DiceExpression withModifierKey(
    String key,
    int value, {
    String? label,
    bool replace = false,
  }) {
    final next = List<RollModifierSource>.from(modifierSources);
    final index = next.indexWhere((source) => source.key == key);
    if (index >= 0) {
      if (value == 0) {
        next.removeAt(index);
      } else if (replace) {
        next[index] = RollModifierSource(
          key: key,
          value: value,
          label: label ?? next[index].label,
        );
      } else {
        next[index] = RollModifierSource(
          key: key,
          value: next[index].value + value,
          label: label ?? next[index].label,
        );
      }
    } else if (value != 0) {
      next.add(RollModifierSource(key: key, value: value, label: label));
    }
    return copyWith(modifierSources: next);
  }

  Map<String, dynamic> toJson() => {
    'groups': groups.map((group) => group.toJson()).toList(),
    'modifierSources': modifierSources
        .map((source) => source.toJson())
        .toList(),
  };

  factory DiceExpression.fromJson(Map<String, dynamic> json) {
    return DiceExpression(
      groups: (json['groups'] as List? ?? const [])
          .whereType<Map>()
          .map((group) => DiceGroup.fromJson(Map<String, dynamic>.from(group)))
          .toList(),
      modifierSources: (json['modifierSources'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (source) =>
                RollModifierSource.fromJson(Map<String, dynamic>.from(source)),
          )
          .toList(),
    );
  }
}

class RolledDie {
  const RolledDie({required this.value, this.kept = true});

  final int value;
  final bool kept;

  Map<String, dynamic> toJson() => {'value': value, 'kept': kept};

  factory RolledDie.fromJson(Map<String, dynamic> json) {
    return RolledDie(
      value: (json['value'] as num?)?.toInt() ?? 0,
      kept: json['kept'] as bool? ?? true,
    );
  }
}

class RolledGroup {
  const RolledGroup({required this.type, required this.dice, this.label});

  final DiceType type;
  final List<RolledDie> dice;
  final String? label;

  Map<String, dynamic> toJson() => {
    'type': type.id,
    'dice': dice.map((die) => die.toJson()).toList(),
    if (label != null && label!.isNotEmpty) 'label': label,
  };

  factory RolledGroup.fromJson(Map<String, dynamic> json) {
    final type = DiceType.tryParse(json['type']);
    if (type == null) throw const FormatException('Unknown rolled die type');
    return RolledGroup(
      type: type,
      dice: (json['dice'] as List? ?? const [])
          .whereType<Map>()
          .map((die) => RolledDie.fromJson(Map<String, dynamic>.from(die)))
          .toList(),
      label: json['label']?.toString(),
    );
  }
}

class DiceRollResult {
  const DiceRollResult({
    required this.id,
    required this.createdAt,
    required this.expression,
    required this.rolledGroups,
    required this.total,
    required this.mode,
    required this.contextKind,
    required this.contextName,
    this.characterId,
    this.characterName,
    this.sessionId,
    this.sessionName,
    this.sourceKind,
    this.sourceId,
    this.isCritical = false,
  });

  final String id;
  final DateTime createdAt;
  final DiceExpression expression;
  final List<RolledGroup> rolledGroups;
  final int total;
  final RollMode mode;
  final RollContextKind contextKind;
  final String contextName;
  final int? characterId;
  final String? characterName;
  final String? sessionId;
  final String? sessionName;
  final RollSetupKind? sourceKind;
  final int? sourceId;
  final bool isCritical;

  int? get keptD20Value {
    for (final group in rolledGroups) {
      if (group.type != DiceType.d20) continue;
      for (final die in group.dice) {
        if (die.kept) return die.value;
      }
    }
    return null;
  }

  RollAttackOutcome get attackOutcome {
    if (!contextKind.isAttack) return RollAttackOutcome.none;
    final value = keptD20Value;
    if (value == 20) return RollAttackOutcome.natural20;
    if (value == 1) return RollAttackOutcome.natural1;
    return RollAttackOutcome.none;
  }

  DiceRollResult copyWith({
    String? sessionId,
    String? sessionName,
    bool clearSession = false,
  }) {
    return DiceRollResult(
      id: id,
      createdAt: createdAt,
      expression: expression,
      rolledGroups: rolledGroups,
      total: total,
      mode: mode,
      contextKind: contextKind,
      contextName: contextName,
      characterId: characterId,
      characterName: characterName,
      sessionId: clearSession ? null : sessionId ?? this.sessionId,
      sessionName: clearSession ? null : sessionName ?? this.sessionName,
      sourceKind: sourceKind,
      sourceId: sourceId,
      isCritical: isCritical,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'expression': expression.toJson(),
    'rolledGroups': rolledGroups.map((group) => group.toJson()).toList(),
    'total': total,
    'mode': mode.id,
    'contextKind': contextKind.id,
    'contextName': contextName,
    if (characterId != null) 'characterId': characterId,
    if (characterName != null) 'characterName': characterName,
    if (sessionId != null) 'sessionId': sessionId,
    if (sessionName != null) 'sessionName': sessionName,
    if (sourceKind != null) 'sourceKind': sourceKind!.id,
    if (sourceId != null) 'sourceId': sourceId,
    'isCritical': isCritical,
  };

  factory DiceRollResult.fromJson(Map<String, dynamic> json) {
    final expressionJson = json['expression'];
    if (expressionJson is! Map) {
      throw const FormatException('Missing roll expression');
    }
    final createdAtRaw = json['createdAt']?.toString() ?? '';
    final createdAt =
        DateTime.tryParse(createdAtRaw)?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final sourceKindRaw = json['sourceKind']?.toString();
    return DiceRollResult(
      id: json['id']?.toString() ?? '',
      createdAt: createdAt,
      expression: DiceExpression.fromJson(
        Map<String, dynamic>.from(expressionJson),
      ),
      rolledGroups: (json['rolledGroups'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (group) => RolledGroup.fromJson(Map<String, dynamic>.from(group)),
          )
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      mode: RollMode.fromId(json['mode']),
      contextKind: RollContextKind.fromId(json['contextKind']),
      contextName: json['contextName']?.toString() ?? '',
      characterId: (json['characterId'] as num?)?.toInt(),
      characterName: json['characterName']?.toString(),
      sessionId: json['sessionId']?.toString(),
      sessionName: json['sessionName']?.toString(),
      sourceKind: sourceKindRaw == null || sourceKindRaw.isEmpty
          ? null
          : RollSetupKind.fromId(sourceKindRaw),
      sourceId: (json['sourceId'] as num?)?.toInt(),
      isCritical: json['isCritical'] as bool? ?? false,
    );
  }
}

class WeaponRollSetup {
  const WeaponRollSetup({
    this.attackAbility,
    this.attackProficient = false,
    this.attackBonus = 0,
    this.damageAbility,
    this.damageBonus = 0,
    this.damageGroups = const [],
    this.alternateDamageGroups = const [],
    this.alternateDamageBonus = 0,
    this.twoHanded = false,
  });

  final String? attackAbility;
  final bool attackProficient;
  final int attackBonus;
  final String? damageAbility;
  final int damageBonus;
  final List<DiceGroup> damageGroups;
  final List<DiceGroup> alternateDamageGroups;
  final int alternateDamageBonus;
  final bool twoHanded;

  WeaponRollSetup copyWith({
    String? attackAbility,
    bool clearAttackAbility = false,
    bool? attackProficient,
    int? attackBonus,
    String? damageAbility,
    bool clearDamageAbility = false,
    int? damageBonus,
    List<DiceGroup>? damageGroups,
    List<DiceGroup>? alternateDamageGroups,
    int? alternateDamageBonus,
    bool? twoHanded,
  }) {
    return WeaponRollSetup(
      attackAbility: clearAttackAbility
          ? null
          : attackAbility ?? this.attackAbility,
      attackProficient: attackProficient ?? this.attackProficient,
      attackBonus: attackBonus ?? this.attackBonus,
      damageAbility: clearDamageAbility
          ? null
          : damageAbility ?? this.damageAbility,
      damageBonus: damageBonus ?? this.damageBonus,
      damageGroups: damageGroups ?? this.damageGroups,
      alternateDamageGroups:
          alternateDamageGroups ?? this.alternateDamageGroups,
      alternateDamageBonus: alternateDamageBonus ?? this.alternateDamageBonus,
      twoHanded: twoHanded ?? this.twoHanded,
    );
  }

  Map<String, dynamic> toJson() => {
    if (attackAbility != null) 'attackAbility': attackAbility,
    'attackProficient': attackProficient,
    'attackBonus': attackBonus,
    if (damageAbility != null) 'damageAbility': damageAbility,
    'damageBonus': damageBonus,
    'damageGroups': damageGroups.map((group) => group.toJson()).toList(),
    'alternateDamageGroups': alternateDamageGroups
        .map((group) => group.toJson())
        .toList(),
    'alternateDamageBonus': alternateDamageBonus,
    'twoHanded': twoHanded,
  };

  factory WeaponRollSetup.fromJson(Map<String, dynamic> json) {
    return WeaponRollSetup(
      attackAbility: json['attackAbility']?.toString(),
      attackProficient: json['attackProficient'] as bool? ?? false,
      attackBonus: (json['attackBonus'] as num?)?.toInt() ?? 0,
      damageAbility: json['damageAbility']?.toString(),
      damageBonus: (json['damageBonus'] as num?)?.toInt() ?? 0,
      damageGroups: (json['damageGroups'] as List? ?? const [])
          .whereType<Map>()
          .map((group) => DiceGroup.fromJson(Map<String, dynamic>.from(group)))
          .toList(),
      alternateDamageGroups:
          (json['alternateDamageGroups'] as List? ?? const [])
              .whereType<Map>()
              .map(
                (group) => DiceGroup.fromJson(Map<String, dynamic>.from(group)),
              )
              .toList(),
      alternateDamageBonus:
          (json['alternateDamageBonus'] as num?)?.toInt() ?? 0,
      twoHanded: json['twoHanded'] as bool? ?? false,
    );
  }
}

class SpellRollSetup {
  const SpellRollSetup({
    this.attackEnabled = false,
    this.damageEnabled = false,
    this.damageBonus = 0,
    this.damageGroups = const [],
    this.addSpellcastingModifier = false,
    this.castLevel,
  });

  final bool attackEnabled;
  final bool damageEnabled;
  final int damageBonus;
  final List<DiceGroup> damageGroups;
  final bool addSpellcastingModifier;

  /// Cast level this setup was saved at, when applicable. Stored alongside
  /// spell damage dice so upcast deltas are not applied twice after reopening.
  final int? castLevel;

  SpellRollSetup copyWith({
    bool? attackEnabled,
    bool? damageEnabled,
    int? damageBonus,
    List<DiceGroup>? damageGroups,
    bool? addSpellcastingModifier,
    int? castLevel,
  }) {
    return SpellRollSetup(
      attackEnabled: attackEnabled ?? this.attackEnabled,
      damageEnabled: damageEnabled ?? this.damageEnabled,
      damageBonus: damageBonus ?? this.damageBonus,
      damageGroups: damageGroups ?? this.damageGroups,
      addSpellcastingModifier:
          addSpellcastingModifier ?? this.addSpellcastingModifier,
      castLevel: castLevel ?? this.castLevel,
    );
  }

  Map<String, dynamic> toJson() => {
    'attackEnabled': attackEnabled,
    'damageEnabled': damageEnabled,
    'damageBonus': damageBonus,
    'damageGroups': damageGroups.map((group) => group.toJson()).toList(),
    'addSpellcastingModifier': addSpellcastingModifier,
    if (castLevel != null) 'castLevel': castLevel,
  };

  factory SpellRollSetup.fromJson(Map<String, dynamic> json) {
    return SpellRollSetup(
      attackEnabled: json['attackEnabled'] as bool? ?? false,
      damageEnabled: json['damageEnabled'] as bool? ?? false,
      damageBonus: (json['damageBonus'] as num?)?.toInt() ?? 0,
      damageGroups: (json['damageGroups'] as List? ?? const [])
          .whereType<Map>()
          .map((group) => DiceGroup.fromJson(Map<String, dynamic>.from(group)))
          .toList(),
      addSpellcastingModifier:
          json['addSpellcastingModifier'] as bool? ?? false,
      castLevel: (json['castLevel'] as num?)?.toInt(),
    );
  }
}

class DiceSessionContext {
  const DiceSessionContext({required this.id, required this.name});

  final String id;
  final String name;
}
