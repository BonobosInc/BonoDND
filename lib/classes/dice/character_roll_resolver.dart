import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/configs/defines.dart';

const List<String> rollAbilityKeys = ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'];

const Map<String, String> abilityStatFields = {
  'STR': Defines.statSTR,
  'DEX': Defines.statDEX,
  'CON': Defines.statCON,
  'INT': Defines.statINT,
  'WIS': Defines.statWIS,
  'CHA': Defines.statCHA,
};

int rollProficiencyBonusForLevel(int level) {
  if (level < 1) return 0;
  return 2 + ((level - 1) ~/ 4);
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString().trim() ?? '') ?? fallback;
}

int? _optionalInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value == null) return null;
  return int.tryParse(value.toString().trim());
}

class CharacterRollSnapshot {
  CharacterRollSnapshot({
    required this.stats,
    required this.saves,
    required this.skills,
    required this.info,
    this.proficiencies = const {},
  });

  final Map<String, dynamic> stats;
  final Map<String, dynamic> saves;
  final List<Map<String, dynamic>> skills;
  final Map<String, dynamic> info;
  final Map<String, dynamic> proficiencies;

  int get level => _asInt(stats[Defines.statLevel]);

  int get proficiencyBonus {
    final stored = _asInt(stats[Defines.statProficiencyBonus]);
    if (stored > 0) return stored;
    return rollProficiencyBonusForLevel(level);
  }

  String? get spellcastingAbilityKey {
    final raw = (info[Defines.infoSpellcastingAbility] ?? '').toString().trim();
    if (raw.isEmpty) return null;
    return abilityNamesToKeys[raw.toLowerCase()] ??
        (abilityStatFields.containsKey(raw.toUpperCase())
            ? raw.toUpperCase()
            : null);
  }

  int get spellcastingAbilityModifier {
    final key = spellcastingAbilityKey;
    if (key == null) return 0;
    return abilityModifierFor(key);
  }

  int get spellSaveDc {
    final stored = _asInt(stats[Defines.statSpellSaveDC]);
    if (stored > 0) return stored;
    final ability = spellcastingAbilityKey;
    if (ability == null) return 8 + proficiencyBonus;
    return 8 + proficiencyBonus + abilityModifierFor(ability);
  }

  int abilityScore(String abilityKey) {
    final field = abilityStatFields[abilityKey.toUpperCase()];
    if (field == null) return 10;
    return _asInt(stats[field], fallback: 10);
  }

  int abilityModifierFor(String abilityKey) =>
      abilityModifier(abilityScore(abilityKey));

  Map<String, dynamic>? skillRow(String skillField) {
    for (final row in skills) {
      if (row['skill']?.toString() == skillField) return row;
    }
    return null;
  }

  int skillBonus(String skillField, String abilityKey) {
    final row = skillRow(skillField);
    final sourceTotal = _optionalInt(row?['total']);
    if (sourceTotal != null) return sourceTotal;
    final proficiency = _asInt(row?['proficiency']);
    final expertise = _asInt(row?['expertise']);
    final jack = _asInt(skillRow(Defines.skillJackofAllTrades)?['proficiency']);
    var bonus = abilityModifierFor(abilityKey);
    if (jack == 1 && proficiency != 1 && expertise != 1) {
      bonus += 1;
    } else if (proficiency == 1) {
      bonus += proficiencyBonus;
      if (expertise == 1) bonus += proficiencyBonus;
    }
    return bonus;
  }

  DiceExpression abilityCheck(String abilityKey) {
    final key = abilityKey.toUpperCase();
    final mod = abilityModifierFor(key);
    return DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: [if (mod != 0) RollModifierSource(key: key, value: mod)],
    );
  }

  DiceExpression savingThrow(String abilityKey) {
    final key = abilityKey.toUpperCase();
    final override = _optionalInt(saves['saveBonus_$key']);
    if (override != null) {
      return DiceExpression(
        groups: const [DiceGroup(type: DiceType.d20, count: 1)],
        modifierSources: [
          if (override != 0)
            RollModifierSource(key: 'foundryTotal', value: override),
        ],
      );
    }
    final proficient = _asInt(saves[key]) == 1;
    final mod = abilityModifierFor(key);
    final sources = <RollModifierSource>[
      if (mod != 0) RollModifierSource(key: key, value: mod),
      if (proficient && proficiencyBonus != 0)
        RollModifierSource(key: 'proficiency', value: proficiencyBonus),
    ];
    return DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: sources,
    );
  }

  DiceExpression skillCheck(String skillField, String abilityKey) {
    final row = skillRow(skillField);
    final sourceTotal = _optionalInt(row?['total']);
    final bonus = skillBonus(skillField, abilityKey.toUpperCase());
    return DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: [
        if (bonus != 0)
          RollModifierSource(
            key: sourceTotal != null ? 'foundryTotal' : 'skill',
            value: bonus,
          ),
      ],
    );
  }

  DiceExpression initiative() {
    final stored = _optionalInt(stats[Defines.statInitiative]);
    final base = stored ?? abilityModifierFor('DEX');
    final extra = _asInt(stats[Defines.statInitiativeBonus]);
    return DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: [
        if (base != 0) RollModifierSource(key: 'initiative', value: base),
        if (extra != 0)
          RollModifierSource(key: 'initiativeBonus', value: extra),
      ],
    );
  }

  DiceExpression weaponAttack(WeaponRollSetup setup) {
    final sources = <RollModifierSource>[];
    if (setup.attackProficient && proficiencyBonus != 0) {
      sources.add(
        RollModifierSource(key: 'proficiency', value: proficiencyBonus),
      );
    }
    final ability = setup.attackAbility?.toUpperCase();
    if (ability != null && abilityStatFields.containsKey(ability)) {
      final mod = abilityModifierFor(ability);
      if (mod != 0) {
        sources.insert(0, RollModifierSource(key: ability, value: mod));
      }
    }
    if (setup.attackBonus != 0) {
      sources.add(
        RollModifierSource(key: 'weaponBonus', value: setup.attackBonus),
      );
    }
    return DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: sources,
    );
  }

  DiceExpression weaponDamage(WeaponRollSetup setup) {
    final sources = <RollModifierSource>[];
    final ability = setup.damageAbility?.toUpperCase();
    if (ability != null && abilityStatFields.containsKey(ability)) {
      final mod = abilityModifierFor(ability);
      if (mod != 0) sources.add(RollModifierSource(key: ability, value: mod));
    }
    if (setup.damageBonus != 0) {
      sources.add(
        RollModifierSource(key: 'damageBonus', value: setup.damageBonus),
      );
    }
    return DiceExpression(groups: setup.damageGroups, modifierSources: sources);
  }

  DiceExpression spellAttack() {
    final stored = _optionalInt(stats[Defines.statSpellAttackBonus]);
    var bonus = stored;
    if (bonus == null || bonus == 0) {
      final ability =
          abilityNamesToKeys[(info[Defines.infoSpellcastingAbility]
                      ?.toString() ??
                  '')
              .trim()
              .toLowerCase()];
      if (ability != null) {
        bonus = abilityModifierFor(ability) + proficiencyBonus;
      }
    }
    final resolved = bonus ?? 0;
    return DiceExpression(
      groups: const [DiceGroup(type: DiceType.d20, count: 1)],
      modifierSources: [
        if (resolved != 0)
          RollModifierSource(key: 'spellAttack', value: resolved),
      ],
    );
  }

  DiceExpression spellDamage(SpellRollSetup setup) {
    final abilityModifier = setup.addSpellcastingModifier
        ? spellcastingAbilityModifier
        : 0;
    return DiceExpression(
      groups: setup.damageGroups,
      modifierSources: [
        if (setup.damageBonus != 0)
          RollModifierSource(key: 'damageBonus', value: setup.damageBonus),
        if (abilityModifier != 0)
          RollModifierSource(
            key: 'spellcastingAbility',
            value: abilityModifier,
          ),
      ],
    );
  }
}

class CharacterRollResolver {
  const CharacterRollResolver(this.source);

  final CharacterDataSource source;

  Future<CharacterRollSnapshot> loadSnapshot() async {
    final results = await Future.wait([
      source.getStats(),
      source.getSavingThrows(),
      source.getSkills(),
      source.getProfileInfo(),
      source.getProficiencies(),
    ]);
    Map<String, dynamic> firstRow(List<Map<String, dynamic>> rows) =>
        rows.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(rows.first);
    return CharacterRollSnapshot(
      stats: firstRow(results[0]),
      saves: firstRow(results[1]),
      skills: results[2].map((row) => Map<String, dynamic>.from(row)).toList(),
      info: firstRow(results[3]),
      proficiencies: firstRow(results[4]),
    );
  }
}
