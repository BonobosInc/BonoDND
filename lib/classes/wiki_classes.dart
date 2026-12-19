import 'package:dnd/classes/wiki_provenance.dart';

class ClassData implements Nameable {
  @override
  final String name;
  final String hd;
  final String proficiency;
  final String spellAbility;
  final String numSkills;
  final String armor;
  final String weapons;
  final String tools;
  final String wealth;
  final List<Autolevel> autolevels;
  final String? creatorJson;
  final int? id;
  final WikiEntryMeta? meta;

  ClassData({
    required this.name,
    required this.hd,
    required this.proficiency,
    required this.spellAbility,
    required this.numSkills,
    required this.autolevels,
    this.armor = '',
    this.weapons = '',
    this.tools = '',
    this.wealth = '',
    this.creatorJson,
    this.id,
    this.meta,
  });
}

class Autolevel {
  final String level;
  final List<FeatureData>? features;
  final Slots? slots;

  Autolevel({required this.level, this.features, this.slots});
}

class Slots {
  final List<int> slots;

  Slots({required this.slots});
}

class FeatureData {
  final String name;
  final String description;
  String? type;

  FeatureData({required this.name, required this.description, this.type});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FeatureData &&
        name == other.name &&
        description == other.description;
  }

  @override
  int get hashCode => name.hashCode ^ description.hashCode;
}

class RaceData implements Nameable {
  @override
  final String name;
  final String size;
  final int speed;
  final String ability;
  final String proficiency;
  final String spellAbility;
  final List<FeatureData> traits;
  final String? creatorJson;
  final int? id;
  final WikiEntryMeta? meta;

  RaceData({
    required this.name,
    required this.size,
    required this.speed,
    required this.ability,
    required this.proficiency,
    required this.spellAbility,
    required this.traits,
    this.creatorJson,
    this.id,
    this.meta,
  });
}

class BackgroundData implements Nameable {
  @override
  final String name;
  final String proficiency;
  final List<FeatureData> traits;
  final String? creatorJson;
  final int? id;
  final WikiEntryMeta? meta;

  BackgroundData({
    required this.name,
    required this.proficiency,
    required this.traits,
    this.creatorJson,
    this.id,
    this.meta,
  });
}

class Trait {
  final String name;
  final String description;

  Trait({required this.name, required this.description});
}

class CAction {
  final String name;
  final String description;
  final String? attack;

  CAction({required this.name, required this.description, this.attack = ""});
}

class Legendary {
  final String name;
  final String description;

  Legendary({required this.name, required this.description});
}

class FeatModifier {
  final String text;
  final String category;

  const FeatModifier({required this.text, this.category = ''});

  Map<String, dynamic> toJson() => {'text': text, 'category': category};

  factory FeatModifier.fromJson(dynamic value) {
    if (value is Map) {
      return FeatModifier(
        text: value['text']?.toString() ?? '',
        category: value['category']?.toString() ?? '',
      );
    }
    return FeatModifier(text: value?.toString() ?? '');
  }
}

class ItemData implements Nameable {
  @override
  final String name;
  final String type;
  final String weight;
  final String value;
  final String text;
  final String magic;
  final String detail;
  final String dmg1;
  final String dmg2;
  final String dmgType;
  final String property;
  final String range;
  final String ac;
  final String strength;
  final String stealth;
  final String automation;
  final int? id;
  final WikiEntryMeta? meta;

  ItemData({
    required this.name,
    required this.type,
    required this.weight,
    required this.value,
    required this.text,
    this.magic = '',
    this.detail = '',
    this.dmg1 = '',
    this.dmg2 = '',
    this.dmgType = '',
    this.property = '',
    this.range = '',
    this.ac = '',
    this.strength = '',
    this.stealth = '',
    this.automation = '',
    this.id,
    this.meta,
  });

  bool get isArmorLike {
    if (ac.trim().isNotEmpty ||
        strength.trim().isNotEmpty ||
        stealth.trim().isNotEmpty) {
      return true;
    }
    return const {'LA', 'MA', 'HA', 'S'}.contains(type.trim());
  }
}

class Creature {
  int? id;
  WikiEntryMeta? meta;
  int uuid;
  String name;
  String size;
  String type;
  String alignment;
  int ac;
  int currentHP;
  int maxHP;
  String speed;
  int str;
  int dex;
  int con;
  int intScore;
  int wis;
  int cha;
  String saves;
  String skills;
  final String resistances;
  final String vulnerabilities;
  final String immunities;
  final String conditionImmunities;
  final String senses;
  final int passivePerception;
  final String languages;
  final String cr;
  final String acText;
  final String hpText;
  final String spells;
  final String slots;
  final String environment;
  List<Trait> traits;
  List<CAction> actions;
  List<Legendary> legendaryActions;

  Creature({
    required this.name,
    this.size = "",
    this.type = "",
    this.alignment = "",
    this.ac = 0,
    this.speed = "",
    this.str = 0,
    this.dex = 0,
    this.con = 0,
    this.intScore = 0,
    this.wis = 0,
    this.cha = 0,
    this.currentHP = 0,
    this.maxHP = 0,
    this.saves = '',
    this.skills = '',
    this.resistances = '',
    this.vulnerabilities = '',
    this.immunities = '',
    this.conditionImmunities = '',
    this.senses = '',
    this.passivePerception = 0,
    this.languages = '',
    this.cr = '',
    this.acText = '',
    this.hpText = '',
    this.spells = '',
    this.slots = '',
    this.environment = '',
    this.traits = const [],
    this.actions = const [],
    this.legendaryActions = const [],
    this.uuid = 0,
    this.id,
    this.meta,
  });
}

class FeatData implements Nameable {
  @override
  final String name;
  final String? prerequisite;
  final String text;
  final String? modifier;
  final String proficiency;
  final List<FeatModifier> modifiers;
  final String? creatorJson;
  final int? id;
  final WikiEntryMeta? meta;

  FeatData({
    required this.name,
    this.prerequisite,
    required this.text,
    this.modifier,
    this.proficiency = '',
    this.modifiers = const [],
    this.creatorJson,
    this.id,
    this.meta,
  });
}

class SpellData implements Nameable {
  @override
  final String name;
  final List<String> classes;
  final String level;
  final String school;
  final String ritual;
  final String time;
  final String range;
  final String components;
  final String duration;
  final String text;
  final List<String> rolls;
  final String automation;
  final int? id;
  final WikiEntryMeta? meta;

  SpellData({
    required this.name,
    required this.classes,
    required this.level,
    required this.school,
    required this.ritual,
    required this.time,
    required this.range,
    required this.components,
    required this.duration,
    required this.text,
    this.rolls = const [],
    this.automation = '',
    this.id,
    this.meta,
  });
}

abstract class Nameable {
  String get name;
}

// ---------------------------------------------------------------------------
// Generic helpers for entry identity/provenance.
// ---------------------------------------------------------------------------

int? wikiEntryId(dynamic entry) {
  if (entry is ClassData) return entry.id;
  if (entry is RaceData) return entry.id;
  if (entry is BackgroundData) return entry.id;
  if (entry is FeatData) return entry.id;
  if (entry is SpellData) return entry.id;
  if (entry is Creature) return entry.id;
  if (entry is ItemData) return entry.id;
  return null;
}

WikiEntryMeta? wikiEntryMeta(dynamic entry) {
  if (entry is ClassData) return entry.meta;
  if (entry is RaceData) return entry.meta;
  if (entry is BackgroundData) return entry.meta;
  if (entry is FeatData) return entry.meta;
  if (entry is SpellData) return entry.meta;
  if (entry is Creature) return entry.meta;
  if (entry is ItemData) return entry.meta;
  return null;
}

WikiEntryMeta wikiEntryMetaOrDefault(dynamic entry) {
  return wikiEntryMeta(entry) ?? WikiEntryMeta.legacy();
}
