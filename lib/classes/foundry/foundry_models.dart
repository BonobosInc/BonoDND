class FoundryActorSummary {
  final String id;
  final String name;
  final String type;
  final String? imgUrl;
  final int level;
  final String characterClass;
  final String race;
  final int hpValue;
  final int hpMax;
  final int ac;

  FoundryActorSummary({
    required this.id,
    required this.name,
    required this.type,
    this.imgUrl,
    this.level = 0,
    this.characterClass = '',
    this.race = '',
    this.hpValue = 0,
    this.hpMax = 0,
    this.ac = 0,
  });

  factory FoundryActorSummary.fromJson(Map<String, dynamic> json) {
    final hp = json['hp'] ?? {};
    return FoundryActorSummary(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'character',
      imgUrl: json['img'],
      level: json['level'] ?? 0,
      characterClass: json['class'] ?? '',
      race: json['race'] ?? '',
      hpValue: hp['value'] ?? 0,
      hpMax: hp['max'] ?? 0,
      ac: json['ac'] ?? 0,
    );
  }
}

class FoundryActor {
  final String id;
  String name;
  String type;
  String? imgUrl;
  Map<String, FoundryAbility> abilities;
  FoundryHp hp;
  int ac;
  int initiative;
  Map<String, dynamic> movement;
  String? spellcasting;
  int proficiencyBonus;
  Map<String, dynamic> hitDice;
  Map<String, dynamic> deathSaves;
  int exhaustion;
  bool inspiration;
  Map<String, dynamic> senses;
  int? spellSaveDc;
  int? spellAttackBonus;
  int level;
  String race;
  String characterClass;
  String background;
  String alignment;
  String subclass;
  String personality;
  String ideals;
  String bonds;
  String flaws;
  String biography;
  String size;
  String creatureType;
  String age;
  String gender;
  String height;
  String weight;
  String eyes;
  String hair;
  String skin;
  String faith;
  String appearance;
  Map<String, dynamic> xp;
  Map<String, FoundrySkill> skills;
  Map<String, dynamic> traits;
  Map<String, int> currency;
  Map<String, FoundrySpellSlot> spellSlots;
  List<FoundryItem> items;

  FoundryActor({
    required this.id,
    required this.name,
    required this.type,
    this.imgUrl,
    required this.abilities,
    required this.hp,
    required this.ac,
    this.initiative = 0,
    this.movement = const {},
    this.spellcasting,
    this.proficiencyBonus = 0,
    this.hitDice = const {},
    this.deathSaves = const {},
    this.exhaustion = 0,
    this.inspiration = false,
    this.senses = const {},
    this.spellSaveDc,
    this.spellAttackBonus,
    this.level = 0,
    this.race = '',
    this.characterClass = '',
    this.background = '',
    this.alignment = '',
    this.subclass = '',
    this.personality = '',
    this.ideals = '',
    this.bonds = '',
    this.flaws = '',
    this.biography = '',
    this.size = '',
    this.creatureType = '',
    this.age = '',
    this.gender = '',
    this.height = '',
    this.weight = '',
    this.eyes = '',
    this.hair = '',
    this.skin = '',
    this.faith = '',
    this.appearance = '',
    this.xp = const {},
    this.skills = const {},
    this.traits = const {},
    this.currency = const {},
    this.spellSlots = const {},
    this.items = const [],
  });

  factory FoundryActor.fromJson(Map<String, dynamic> json) {
    final system = json['system'] ?? {};
    final attrs = system['attributes'] ?? {};
    final details = system['details'] ?? {};

    final abilitiesMap = <String, FoundryAbility>{};
    final abilitiesJson = system['abilities'] ?? {};
    for (final key in ['str', 'dex', 'con', 'int', 'wis', 'cha']) {
      if (abilitiesJson[key] != null) {
        abilitiesMap[key] = FoundryAbility.fromJson(abilitiesJson[key]);
      }
    }

    final skillsMap = <String, FoundrySkill>{};
    final skillsJson = system['skills'] ?? {};
    for (final entry in (skillsJson as Map<String, dynamic>).entries) {
      skillsMap[entry.key] = FoundrySkill.fromJson(entry.value);
    }

    final currencyMap = <String, int>{};
    final currencyJson = system['currency'] ?? {};
    for (final entry in (currencyJson as Map<String, dynamic>).entries) {
      final v = entry.value;
      if (v is int) {
        currencyMap[entry.key] = v;
      } else if (v is num) {
        currencyMap[entry.key] = v.toInt();
      }
    }

    final spellSlotsMap = <String, FoundrySpellSlot>{};
    final spellsJson = system['spells'] ?? {};
    for (final entry in (spellsJson as Map<String, dynamic>).entries) {
      if (entry.value is Map) {
        spellSlotsMap[entry.key] =
            FoundrySpellSlot.fromJson(Map<String, dynamic>.from(entry.value));
      }
    }

    final itemsList = (json['items'] as List?)
            ?.where((i) => i is Map)
            .map((i) => FoundryItem.fromJson(Map<String, dynamic>.from(i)))
            .toList() ??
        [];

    return FoundryActor(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? 'character',
      imgUrl: json['img'],
      abilities: abilitiesMap,
      hp: FoundryHp.fromJson(
          attrs['hp'] is Map ? Map<String, dynamic>.from(attrs['hp']) : {}),
      ac: _toInt(attrs['ac']?['value']),
      initiative: _toInt(attrs['init']?['total']),
      movement: Map<String, dynamic>.from(attrs['movement'] ?? {}),
      spellcasting: attrs['spellcasting']?.toString(),
      proficiencyBonus: _toInt(attrs['prof']),
      hitDice: attrs['hd'] is Map ? Map<String, dynamic>.from(attrs['hd']) : {},
      deathSaves: attrs['death'] is Map
          ? Map<String, dynamic>.from(attrs['death'])
          : {},
      exhaustion: _toInt(attrs['exhaustion']),
      inspiration: attrs['inspiration'] == true,
      senses: attrs['senses'] is Map
          ? Map<String, dynamic>.from(attrs['senses'])
          : {},
      spellSaveDc: _toNullableInt(attrs['spelldc']),
      spellAttackBonus: _toNullableInt(attrs['spellattack']),
      level: _toInt(details['level']),
      race: details['race']?.toString() ?? '',
      characterClass: details['class']?.toString() ?? '',
      background: details['background']?.toString() ?? '',
      alignment: details['alignment']?.toString() ?? '',
      subclass: details['subclass']?.toString() ?? '',
      personality: details['trait']?.toString() ?? '',
      ideals: details['ideal']?.toString() ?? '',
      bonds: details['bond']?.toString() ?? '',
      flaws: details['flaw']?.toString() ?? '',
      biography: details['biography'] is Map
          ? details['biography']['value']?.toString() ?? ''
          : details['biography']?.toString() ?? '',
      size: system['traits']?['size']?.toString() ?? '',
      creatureType: details['type'] is Map
          ? details['type']['value']?.toString() ?? ''
          : details['type']?.toString() ?? '',
      age: details['age']?.toString() ?? '',
      gender: details['gender']?.toString() ?? '',
      height: details['height']?.toString() ?? '',
      weight: details['weight']?.toString() ?? '',
      eyes: details['eyes']?.toString() ?? '',
      hair: details['hair']?.toString() ?? '',
      skin: details['skin']?.toString() ?? '',
      faith: details['faith']?.toString() ?? '',
      appearance: details['appearance']?.toString() ?? '',
      xp: details['xp'] is Map ? Map<String, dynamic>.from(details['xp']) : {},
      skills: skillsMap,
      traits: system['traits'] is Map
          ? Map<String, dynamic>.from(system['traits'])
          : {},
      currency: currencyMap,
      spellSlots: spellSlotsMap,
      items: itemsList,
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  static int? _toNullableInt(dynamic v) {
    if (v == null) return null;
    return _toInt(v);
  }
}

class FoundryAbility {
  final int value;
  final int mod;
  final int save;
  final int proficient;

  FoundryAbility({
    required this.value,
    required this.mod,
    required this.save,
    required this.proficient,
  });

  factory FoundryAbility.fromJson(Map<String, dynamic> json) {
    return FoundryAbility(
      value: FoundryActor._toInt(json['value']),
      mod: FoundryActor._toInt(json['mod']),
      save: FoundryActor._toInt(json['save']),
      proficient: FoundryActor._toInt(json['proficient']),
    );
  }
}

class FoundryHp {
  int value;
  int max;
  int temp;

  FoundryHp({required this.value, required this.max, this.temp = 0});

  factory FoundryHp.fromJson(Map<String, dynamic> json) {
    return FoundryHp(
      value: FoundryActor._toInt(json['value']),
      max: FoundryActor._toInt(json['max']),
      temp: FoundryActor._toInt(json['temp']),
    );
  }
}

class FoundrySkill {
  final int value;
  final int total;
  final int passive;

  FoundrySkill({
    required this.value,
    required this.total,
    required this.passive,
  });

  factory FoundrySkill.fromJson(Map<String, dynamic> json) {
    return FoundrySkill(
      value: FoundryActor._toInt(json['value']),
      total: FoundryActor._toInt(json['total']),
      passive: FoundryActor._toInt(json['passive']),
    );
  }
}

class FoundrySpellSlot {
  final int value;
  final int max;
  final int? override;

  FoundrySpellSlot({
    required this.value,
    required this.max,
    this.override,
  });

  factory FoundrySpellSlot.fromJson(Map<String, dynamic> json) {
    return FoundrySpellSlot(
      value: FoundryActor._toInt(json['value']),
      max: FoundryActor._toInt(json['max']),
      override:
          json['override'] is num ? (json['override'] as num).toInt() : null,
    );
  }
}

class FoundryItem {
  final String id;
  final String name;
  final String type;
  final String? imgUrl;
  final String description;
  final int quantity;
  final double weight;
  final bool equipped;
  final int attunement;
  final Map<String, dynamic> typeData;

  FoundryItem({
    required this.id,
    required this.name,
    required this.type,
    this.imgUrl,
    this.description = '',
    this.quantity = 1,
    this.weight = 0,
    this.equipped = false,
    this.attunement = 0,
    this.typeData = const {},
  });

  factory FoundryItem.fromJson(Map<String, dynamic> json) {
    final system = json['system'] ?? {};
    final typeSpecific = <String, dynamic>{};

    if (json['type'] == 'weapon') {
      typeSpecific['damage'] = system['damage'];
      typeSpecific['damages'] = system['damages'];
      typeSpecific['range'] = system['range'];
      typeSpecific['actionType'] = system['actionType'];
      typeSpecific['properties'] = system['properties'];
      typeSpecific['proficient'] = system['proficient'];
      typeSpecific['attackBonus'] = system['attackBonus'];
    } else if (json['type'] == 'spell') {
      typeSpecific['level'] = system['level'];
      typeSpecific['school'] = system['school'];
      typeSpecific['components'] = system['components'];
      typeSpecific['range'] = system['range'];
      typeSpecific['duration'] = system['duration'];
      typeSpecific['activation'] = system['activation'];
      typeSpecific['preparation'] = system['preparation'];
    } else if (json['type'] == 'equipment') {
      typeSpecific['armor'] = system['armor'];
      typeSpecific['equipmentType'] = system['type'];
    }

    return FoundryItem(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      imgUrl: json['img'],
      description: system['description']?['value'] ?? '',
      quantity: FoundryActor._toInt(system['quantity'] ?? 1),
      weight: _toDouble(system['weight']),
      equipped: system['equipped'] ?? false,
      attunement: _coerceAttunement(system['attunement']),
      typeData: typeSpecific,
    );
  }

  static int _coerceAttunement(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      switch (value) {
        case 'required':
          return 1;
        case 'attuned':
          return 2;
        default:
          return 0;
      }
    }
    return 0;
  }

  static double _toDouble(dynamic value) {
    if (value is Map) return _toDouble(value['value']);
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
