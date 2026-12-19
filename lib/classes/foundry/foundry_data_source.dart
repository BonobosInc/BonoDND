import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/foundry/foundry_client.dart';
import 'package:dnd/classes/foundry/foundry_models.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/configs/defines.dart';

class FoundryCharacterDataSource implements CharacterDataSource {
  FoundryActor actor;
  final FoundryClient client;

  final List<Map<String, dynamic>> _trackers = [];
  final List<Map<String, dynamic>> _conditions = [];
  final List<Creature> _creatures = [];
  int _nextId = 1;

  FoundryCharacterDataSource({required this.actor, required this.client});

  static const _foundrySkillToDefines = {
    'acr': Defines.skillAcrobatics,
    'ani': Defines.skillAnimalHandling,
    'arc': Defines.skillArcana,
    'ath': Defines.skillAthletics,
    'dec': Defines.skillDeception,
    'his': Defines.skillHistory,
    'ins': Defines.skillInsight,
    'itm': Defines.skillIntimidation,
    'inv': Defines.skillInvestigation,
    'med': Defines.skillMedicine,
    'nat': Defines.skillNature,
    'prc': Defines.skillPerception,
    'prf': Defines.skillPerformance,
    'per': Defines.skillPersuasion,
    'rel': Defines.skillReligion,
    'slt': Defines.skillSleightOfHand,
    'ste': Defines.skillStealth,
    'sur': Defines.skillSurvival,
  };

  static const _slotToFoundry = {
    Defines.slotOne: 'spell1',
    Defines.slotTwo: 'spell2',
    Defines.slotThree: 'spell3',
    Defines.slotFour: 'spell4',
    Defines.slotFive: 'spell5',
    Defines.slotSix: 'spell6',
    Defines.slotSeven: 'spell7',
    Defines.slotEight: 'spell8',
    Defines.slotNine: 'spell9',
  };

  int _abilityValue(String key) => actor.abilities[key]?.value ?? 10;

  @override
  Future<List<Map<String, dynamic>>> getStats() async {
    final walk = actor.movement['walk'];
    return [
      {
        Defines.statCurrentHP: actor.hp.value,
        Defines.statMaxHP: actor.hp.max,
        Defines.statTempHP: actor.hp.temp,
        Defines.statArmor: actor.ac,
        Defines.statSTR: _abilityValue('str'),
        Defines.statDEX: _abilityValue('dex'),
        Defines.statCON: _abilityValue('con'),
        Defines.statINT: _abilityValue('int'),
        Defines.statWIS: _abilityValue('wis'),
        Defines.statCHA: _abilityValue('cha'),
        Defines.statLevel: actor.level,
        Defines.statXP: actor.xp['value'] ?? 0,
        Defines.statInspiration: actor.inspiration ? 1 : 0,
        Defines.statProficiencyBonus: actor.proficiencyBonus,
        Defines.statInitiative: actor.initiative,
        Defines.statInitiativeBonus: 0,
        Defines.statMovement: walk != null ? '${walk}ft' : '0ft',
        Defines.statCurrentHitDice: actor.hitDice['value'] ?? 0,
        Defines.statMaxHitDice: actor.hitDice['max'] ?? 0,
        Defines.statHitDiceFactor:
            (actor.hitDice['sizes'] as List?)?.join('/') ?? '',
        Defines.statSpellSaveDC: actor.spellSaveDc ?? 0,
        Defines.statSpellAttackBonus: actor.spellAttackBonus ?? 0,
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async {
    return [
      {
        Defines.infoName: actor.name,
        Defines.infoRace: actor.race,
        Defines.infoClass: actor.characterClass,
        Defines.infoBackground: actor.background,
        Defines.infoAlignment: actor.alignment,
        Defines.infoPersonalityTraits: actor.personality,
        Defines.infoIdeals: actor.ideals,
        Defines.infoBonds: actor.bonds,
        Defines.infoFlaws: actor.flaws,
        Defines.infoBackstory: _plain(actor.biography),
        Defines.infoSize: actor.size,
        Defines.infoAge: actor.age,
        Defines.infoSex: actor.gender,
        Defines.infoHeight: actor.height,
        Defines.infoWeight: actor.weight,
        Defines.infoEyeColour: actor.eyes,
        Defines.infoHairColour: actor.hair,
        Defines.infoSkinColour: actor.skin,
        Defines.infoGod: actor.faith,
        Defines.infoAppearance: _plain(actor.appearance),
        Defines.infoSpellcastingClass: actor.characterClass,
        Defines.infoSpellcastingAbility: actor.spellcasting ?? '',
      },
    ];
  }

  @override
  Future<void> addSpellWithAutomation({
    required String spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
    String? automation,
  }) => addSpell(
    spellName: spellName,
    status: status,
    level: level,
    description: description,
    reach: reach,
    duration: duration,
  );

  @override
  Future<void> addWeaponWithAutomation({
    required String weapon,
    String? attribute,
    String? reach,
    String? bonus,
    String? damage,
    String? damagetype,
    String? description,
    int? attunement,
    String? weight,
    String? value,
    String? properties,
    String? automation,
  }) => addWeapon(
    weapon: weapon,
    attribute: attribute,
    reach: reach,
    bonus: bonus,
    damage: damage,
    damagetype: damagetype,
    description: description,
    attunement: attunement,
    weight: weight,
    value: value,
    properties: properties,
  );

  @override
  bool get isReadOnly => true;

  @override
  bool get listAllSpells => true;

  @override
  Set<String> get supportedInfoFields => const {
    Defines.infoRace,
    Defines.infoBackground,
    Defines.infoAlignment,
    Defines.infoPersonalityTraits,
    Defines.infoIdeals,
    Defines.infoBonds,
    Defines.infoFlaws,
    Defines.infoBackstory,
    Defines.infoAge,
    Defines.infoSex,
    Defines.infoHeight,
    Defines.infoWeight,
    Defines.infoEyeColour,
    Defines.infoHairColour,
    Defines.infoSkinColour,
    Defines.infoGod,
    Defines.infoAppearance,
  };

  @override
  Future<List<Map<String, dynamic>>> getSavingThrows() async {
    return [
      {
        Defines.saveStr: actor.abilities['str']?.proficient ?? 0,
        Defines.saveDex: actor.abilities['dex']?.proficient ?? 0,
        Defines.saveCon: actor.abilities['con']?.proficient ?? 0,
        Defines.saveInt: actor.abilities['int']?.proficient ?? 0,
        Defines.saveWis: actor.abilities['wis']?.proficient ?? 0,
        Defines.saveCha: actor.abilities['cha']?.proficient ?? 0,
        'saveBonus_${Defines.saveStr}': actor.abilities['str']?.save,
        'saveBonus_${Defines.saveDex}': actor.abilities['dex']?.save,
        'saveBonus_${Defines.saveCon}': actor.abilities['con']?.save,
        'saveBonus_${Defines.saveInt}': actor.abilities['int']?.save,
        'saveBonus_${Defines.saveWis}': actor.abilities['wis']?.save,
        'saveBonus_${Defines.saveCha}': actor.abilities['cha']?.save,
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getSkills() async {
    final skills = <Map<String, dynamic>>[];
    for (final entry in actor.skills.entries) {
      final definesKey = _foundrySkillToDefines[entry.key];
      if (definesKey == null) continue;
      skills.add({
        'skill': definesKey,
        'proficiency': entry.value.value >= 1 ? 1 : 0,
        'expertise': entry.value.value >= 2 ? 1 : 0,
        'total': entry.value.total,
        'passive': entry.value.passive,
      });
    }
    skills.add({'skill': Defines.skillJackofAllTrades, 'proficiency': 0});
    return skills;
  }

  @override
  Future<List<Map<String, dynamic>>> getSpellSlots() async {
    final slots = <Map<String, dynamic>>[];
    slots.add({'spellslot': Defines.slotZero, 'total': 0, 'spent': 0});
    for (final entry in _slotToFoundry.entries) {
      final foundrySlot = actor.spellSlots[entry.value];
      if (foundrySlot == null) {
        slots.add({'spellslot': entry.key, 'total': 0, 'spent': 0});
      } else {
        slots.add({
          'spellslot': entry.key,
          'total': foundrySlot.max,
          'spent': foundrySlot.value,
        });
      }
    }
    return slots;
  }

  static const _fieldToFoundryPath = {
    Defines.statCurrentHP: 'system.attributes.hp.value',
    Defines.statMaxHP: 'system.attributes.hp.max',
    Defines.statTempHP: 'system.attributes.hp.temp',
    Defines.statArmor: 'system.attributes.ac.value',
    Defines.statSTR: 'system.abilities.str.value',
    Defines.statDEX: 'system.abilities.dex.value',
    Defines.statCON: 'system.abilities.con.value',
    Defines.statINT: 'system.abilities.int.value',
    Defines.statWIS: 'system.abilities.wis.value',
    Defines.statCHA: 'system.abilities.cha.value',
    Defines.statLevel: 'system.details.level',
    Defines.statMovement: 'system.attributes.movement.walk',
    Defines.statCurrentHitDice: 'system.attributes.hd.value',
  };

  @override
  Future<void> updateStats({
    required String field,
    required dynamic value,
  }) async {
    final path = _fieldToFoundryPath[field];
    if (path != null) {
      dynamic sendValue = value;
      if (field == Defines.statMovement && value is String) {
        sendValue = int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
      }
      _applyLocalUpdate(field, value);
      await client.updateActorField(actor.id, {path: sendValue});
    }
  }

  void _applyLocalUpdate(String field, dynamic value) {
    final intVal = value is int ? value : (value is num ? value.toInt() : null);
    switch (field) {
      case Defines.statCurrentHP:
        if (intVal != null) actor.hp.value = intVal;
      case Defines.statMaxHP:
        if (intVal != null) actor.hp.max = intVal;
      case Defines.statTempHP:
        if (intVal != null) actor.hp.temp = intVal;
      case Defines.statArmor:
        if (intVal != null) actor.ac = intVal;
      case Defines.statLevel:
        if (intVal != null) actor.level = intVal;
      case Defines.statSTR:
        _updateAbility('str', intVal);
      case Defines.statDEX:
        _updateAbility('dex', intVal);
      case Defines.statCON:
        _updateAbility('con', intVal);
      case Defines.statINT:
        _updateAbility('int', intVal);
      case Defines.statWIS:
        _updateAbility('wis', intVal);
      case Defines.statCHA:
        _updateAbility('cha', intVal);
      case Defines.statMovement:
        final walkVal = value is String
            ? int.tryParse(value.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0
            : (intVal ?? 0);
        actor.movement['walk'] = walkVal;
      case Defines.statCurrentHitDice:
        if (intVal != null) actor.hitDice['value'] = intVal;
    }
  }

  void _updateAbility(String key, int? val) {
    if (val == null) return;
    final old = actor.abilities[key];
    if (old == null) return;
    final newMod = ((val - 10) / 2).floor();
    actor.abilities[key] = FoundryAbility(
      value: val,
      mod: newMod,
      save: old.save,
      proficient: old.proficient,
    );
  }

  @override
  Future<void> updateSavingThrows({
    required String field,
    required dynamic value,
  }) async {}

  @override
  Future<void> updateSkills({
    required String skill,
    int? proficiency,
    int? expertise,
  }) async {}

  @override
  Future<void> updateSpellSlots({
    required String spellslot,
    int? total,
    int? spent,
  }) async {
    final foundryKey = _slotToFoundry[spellslot];
    if (foundryKey == null) return;
    final currentSlot = actor.spellSlots[foundryKey];
    if (currentSlot == null) return;
    final maxVal = total ?? currentSlot.max;
    final available = (spent ?? currentSlot.value).clamp(0, maxVal);
    actor.spellSlots[foundryKey] = FoundrySpellSlot(
      value: available,
      max: maxVal,
      override: currentSlot.override,
    );
    await client.updateActorField(actor.id, {
      'system.spells.$foundryKey.value': available,
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getTracker() async => _trackers;

  @override
  Future<void> addTracker({
    required String tracker,
    int? value,
    int? max,
    String? type,
  }) async {
    _trackers.add({
      'ID': _nextId++,
      'trackername': tracker,
      'value': value ?? 0,
      'max': max ?? 0,
      'type': type ?? 'never',
    });
  }

  @override
  Future<void> updateTracker({
    required dynamic uuid,
    String? tracker,
    int? value,
    int? max,
    String? type,
  }) async {
    final idx = _trackers.indexWhere((t) => t['ID'] == uuid);
    if (idx == -1) return;
    final t = Map<String, dynamic>.from(_trackers[idx]);
    if (tracker != null) t['trackername'] = tracker;
    if (value != null) t['value'] = value;
    if (max != null) t['max'] = max;
    if (type != null) t['type'] = type;
    _trackers[idx] = t;
  }

  @override
  Future<void> removeTracker(int uuid) async {
    _trackers.removeWhere((t) => t['ID'] == uuid);
  }

  @override
  Future<List<Map<String, dynamic>>> getConditions() async => _conditions;

  @override
  Future<void> addCondition({required String condition}) async {
    _conditions.add({'ID': _nextId++, 'condition': condition});
  }

  @override
  Future<void> updateCondition({
    required dynamic uuid,
    String? condition,
  }) async {
    final idx = _conditions.indexWhere((c) => c['ID'] == uuid);
    if (idx == -1) return;
    if (condition != null) {
      _conditions[idx] = {'ID': uuid, 'condition': condition};
    }
  }

  @override
  Future<void> removeCondition(int uuid) async {
    _conditions.removeWhere((c) => c['ID'] == uuid);
  }

  @override
  Future<List<Creature>> getCreatures() async => _creatures;

  @override
  Future<void> addCreature(Creature creature) async {
    _creatures.add(creature);
  }

  @override
  Future<void> updateCreature(Creature creature) async {
    final idx = _creatures.indexWhere((c) => c.uuid == creature.uuid);
    if (idx != -1) _creatures[idx] = creature;
  }

  @override
  Future<void> removeCreature(int uuid) async {
    _creatures.removeWhere((c) => c.uuid == uuid);
  }

  @override
  Future<void> closeDB() async {}

  @override
  Future<List<Map<String, dynamic>>> getItems() async {
    const bagTypes = {
      'equipment',
      'consumable',
      'loot',
      'tool',
      'container',
      'backpack',
    };
    return actor.items.where((i) => bagTypes.contains(i.type)).map((i) {
      return {
        'ID': i.id,
        Defines.bagBag: i.name,
        'itemname': i.name,
        'description': _plain(i.description),
        'type': _itemBucket(i.type),
        'amount': i.quantity,
        'attunement': i.attunement,
      };
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getBagItems() async {
    return [
      {
        Defines.bagPlatin: actor.currency['pp'] ?? 0,
        Defines.bagGold: actor.currency['gp'] ?? 0,
        Defines.bagElectrum: actor.currency['ep'] ?? 0,
        Defines.bagSilver: actor.currency['sp'] ?? 0,
        Defines.bagCopper: actor.currency['cp'] ?? 0,
      },
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getItemTypes() async {
    return const [
      {'ID': 1, 'type_name': 'Ausrüstung', 'is_default': 1},
      {'ID': 2, 'type_name': 'Gegenstände', 'is_default': 1},
      {'ID': 3, 'type_name': 'Sonstige', 'is_default': 1},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getWeapons() async {
    return actor.items.where((i) => i.type == 'weapon').map((i) {
      final damage = _formatWeaponDamage(i.typeData);
      return {
        'ID': i.id,
        Defines.weaponName: i.name,
        Defines.weaponAttr: '',
        Defines.weaponReach: _formatRange(i.typeData['range']),
        Defines.weaponBonus: i.typeData['attackBonus']?.toString() ?? '',
        Defines.weaponDamage: damage.$1,
        Defines.weaponDamageType: damage.$2,
        Defines.weaponDescription: _plain(i.description),
        Defines.weaponAttunement: i.attunement,
      };
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getAllSpells() async {
    return actor.items.where((i) => i.type == 'spell').map((i) {
      final level = (i.typeData['level'] as num?)?.toInt() ?? 0;
      final preparation = i.typeData['preparation'];
      final prepared =
          level == 0 || (preparation is Map && preparation['prepared'] == true);
      return {
        'ID': i.id,
        'spellname': i.name,
        'level': level,
        'status': prepared ? Defines.spellPrep : Defines.spellKnown,
        'description': _plain(i.description),
        'reach': _formatSpellRange(i.typeData['range']),
        'duration': _formatDuration(i.typeData['duration']),
      };
    }).toList();
  }

  @override
  Future<Map<String, dynamic>> getSpell(dynamic uuid) async {
    final item = actor.items
        .where((i) => i.type == 'spell' && i.id == uuid)
        .firstOrNull;
    if (item == null) {
      return {'description': '', 'reach': '', 'duration': ''};
    }
    return {
      'description': _plain(item.description),
      'reach': _formatSpellRange(item.typeData['range']),
      'duration': _formatDuration(item.typeData['duration']),
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getFeats() async {
    return actor.items.where((i) => i.type == 'feat').map((i) {
      return {
        'ID': i.id,
        'featname': i.name,
        'description': _plain(i.description),
        'type': 'Sonstige',
      };
    }).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getProficiencies() async {
    return [
      {
        Defines.profArmor: _formatTrait(actor.traits['armorProf']),
        Defines.profWeaponList: _formatTrait(actor.traits['weaponProf']),
        Defines.profTools: _formatTrait(actor.traits['toolProf']),
        Defines.profLanguages: _formatTrait(actor.traits['languages']),
      },
    ];
  }

  static const _currencyToFoundry = {
    Defines.bagPlatin: 'pp',
    Defines.bagGold: 'gp',
    Defines.bagElectrum: 'ep',
    Defines.bagSilver: 'sp',
    Defines.bagCopper: 'cp',
  };

  @override
  Future<void> updateBag({
    required String field,
    required dynamic value,
  }) async {
    final key = _currencyToFoundry[field];
    if (key == null) return;
    final amount = value is int
        ? value
        : (value is num ? value.toInt() : int.tryParse(value.toString()) ?? 0);
    actor.currency[key] = amount;
    await client.updateActorField(actor.id, {'system.currency.$key': amount});
  }

  static const _infoToFoundryPath = {
    Defines.infoRace: 'system.details.race',
    Defines.infoBackground: 'system.details.background',
    Defines.infoAlignment: 'system.details.alignment',
    Defines.infoPersonalityTraits: 'system.details.trait',
    Defines.infoIdeals: 'system.details.ideal',
    Defines.infoBonds: 'system.details.bond',
    Defines.infoFlaws: 'system.details.flaw',
    Defines.infoBackstory: 'system.details.biography.value',
    Defines.infoAge: 'system.details.age',
    Defines.infoSex: 'system.details.gender',
    Defines.infoHeight: 'system.details.height',
    Defines.infoWeight: 'system.details.weight',
    Defines.infoEyeColour: 'system.details.eyes',
    Defines.infoHairColour: 'system.details.hair',
    Defines.infoSkinColour: 'system.details.skin',
    Defines.infoGod: 'system.details.faith',
    Defines.infoAppearance: 'system.details.appearance',
  };

  @override
  Future<void> updateProfileInfo({
    required String field,
    required dynamic value,
  }) async {
    final path = _infoToFoundryPath[field];
    if (path == null) return;
    final text = value?.toString() ?? '';
    _applyLocalInfoUpdate(field, text);
    await client.updateActorField(actor.id, {path: text});
  }

  void _applyLocalInfoUpdate(String field, String value) {
    switch (field) {
      case Defines.infoRace:
        actor.race = value;
      case Defines.infoBackground:
        actor.background = value;
      case Defines.infoAlignment:
        actor.alignment = value;
      case Defines.infoPersonalityTraits:
        actor.personality = value;
      case Defines.infoIdeals:
        actor.ideals = value;
      case Defines.infoBonds:
        actor.bonds = value;
      case Defines.infoFlaws:
        actor.flaws = value;
      case Defines.infoBackstory:
        actor.biography = value;
      case Defines.infoAge:
        actor.age = value;
      case Defines.infoSex:
        actor.gender = value;
      case Defines.infoHeight:
        actor.height = value;
      case Defines.infoWeight:
        actor.weight = value;
      case Defines.infoEyeColour:
        actor.eyes = value;
      case Defines.infoHairColour:
        actor.hair = value;
      case Defines.infoSkinColour:
        actor.skin = value;
      case Defines.infoGod:
        actor.faith = value;
      case Defines.infoAppearance:
        actor.appearance = value;
    }
  }

  @override
  Future<void> updateProficiencies({
    required String field,
    required dynamic value,
  }) async {}

  @override
  Future<void> addWeapon({
    required String weapon,
    String? attribute,
    String? reach,
    String? bonus,
    String? damage,
    String? damagetype,
    String? description,
    int? attunement,
    String? weight,
    String? value,
    String? properties,
  }) async {}

  @override
  Future<void> updateWeapons({
    required dynamic uuid,
    String? weapon,
    String? attribute,
    String? reach,
    String? bonus,
    String? damage,
    String? damagetype,
    String? description,
    int? attunement,
    String? weight,
    String? value,
    String? properties,
  }) async {}

  @override
  Future<void> removeweapon(dynamic uuid) async {}

  @override
  Future<void> addSpell({
    required String spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  }) async {}

  @override
  Future<void> updateSpell({
    required dynamic uuid,
    String? spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  }) async {}

  @override
  Future<void> removeSpell(dynamic uuid) async {}

  @override
  Future<void> addFeat({
    required String featName,
    String? description,
    String? type,
  }) async {}

  @override
  Future<void> updateFeat({
    required dynamic uuid,
    String? featName,
    String? description,
    String? type,
  }) async {}

  @override
  Future<void> removeFeat(dynamic uuid) async {}

  @override
  Future<void> addItem({
    required String itemname,
    String? description,
    String? type,
    int? amount,
    int? attunement,
    String? weight,
    String? value,
  }) async {}

  @override
  Future<void> updateItem({
    required dynamic uuid,
    String? itemname,
    String? description,
    String? type,
    int? amount,
    int? attunement,
    String? weight,
    String? value,
  }) async {}

  @override
  Future<void> removeItem(dynamic uuid) async {}

  @override
  Future<void> addItemType({required String typeName}) async {}

  @override
  Future<void> removeItemType(dynamic typeId) async {}

  @override
  Future<List<CharacterNote>> getNotes() async => [];

  @override
  Future<CharacterNote?> getNote(int id) async => null;

  @override
  Future<int> addNote({
    required String title,
    required String content,
    String? category,
    bool pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<void> updateNote({
    required int id,
    required String title,
    required String content,
    String? category,
    DateTime? updatedAt,
  }) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<void> setNotePinned({required int id, required bool pinned}) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<void> deleteNote(int id) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<NoteDocument> loadNoteDocument(CharacterNote note) async {
    return NoteDocument.legacy(note.content);
  }

  @override
  Future<int> saveNoteDocument({
    int? noteId,
    required String title,
    required String content,
    String? category,
    bool pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    required List<NoteBlock> blocks,
  }) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<NoteAttachment> addImageAttachment({
    required int noteId,
    required ProcessedNoteImage image,
    String fileName = '',
  }) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<NoteAttachment> saveDrawingAttachment({
    required int noteId,
    int? attachmentId,
    required NoteDrawingDocument document,
  }) async {
    throw UnsupportedError('Notes are read-only for Foundry characters');
  }

  @override
  Future<NoteAttachment> saveImageAnnotation({
    required int noteId,
    required int attachmentId,
    required NoteDrawingDocument? document,
  }) async {
    throw UnsupportedError('Notes are read-only in Foundry mode');
  }

  @override
  Future<void> deleteUnusedAttachment(int attachmentId) async {}

  @override
  Future<void> cleanupNoteMedia() async {}

  String _itemBucket(String? type) {
    switch (type) {
      case 'equipment':
        return 'Ausrüstung';
      case 'consumable':
      case 'loot':
      case 'tool':
        return 'Gegenstände';
      default:
        return 'Sonstige';
    }
  }

  (String, String) _formatWeaponDamage(Map<String, dynamic> typeData) {
    final damages = typeData['damages'];
    if (damages is List && damages.isNotEmpty) {
      final formulas = <String>[];
      final types = <String>[];
      for (final d in damages) {
        if (d is Map) {
          final f = d['formula']?.toString() ?? '';
          if (f.isNotEmpty) formulas.add(f);
          final t = d['damageType']?.toString() ?? '';
          if (t.isNotEmpty && !types.contains(t)) types.add(t);
        }
      }
      if (formulas.isNotEmpty) {
        return (formulas.join(' / '), types.join(', '));
      }
    }
    return _formatDamage(typeData['damage']);
  }

  (String, String) _formatDamage(dynamic damage) {
    if (damage is String) return (damage, '');
    if (damage is! Map) return ('', '');

    // dnd5e 4.0+: { base: {...}, versatile: {...} }
    final base = damage['base'];
    if (base is Map) {
      final main = _damageFormula(base);
      final type = _damageTypes(base['types']);
      final versatile = damage['versatile'];
      var result = main;
      if (versatile is Map) {
        final v = _damageFormula(versatile);
        if (v.isNotEmpty) result = result.isEmpty ? v : '$result / $v';
      }
      return (result, type);
    }

    // Legacy: { parts: [...] }
    final parts = damage['parts'];
    if (parts is List) {
      final numbers = <String>[];
      String type = '';
      for (final p in parts) {
        if (p is List) {
          if (p.isNotEmpty) {
            final f = p[0]?.toString() ?? '';
            if (f.isNotEmpty) numbers.add(f);
            if (type.isEmpty && p.length > 1) type = p[1]?.toString() ?? '';
          }
        } else if (p is Map) {
          final f = p['number']?.toString() ?? '';
          if (f.isNotEmpty) numbers.add(f);
          if (type.isEmpty) type = p['type']?.toString() ?? '';
        }
      }
      final versatile = damage['versatile'];
      if (versatile is String && versatile.isNotEmpty) numbers.add(versatile);
      return (numbers.join(' / '), type);
    }

    return ('', '');
  }

  String _damageFormula(Map data) {
    final custom = data['custom'];
    if (custom is Map && custom['enabled'] == true) {
      final f = custom['formula']?.toString() ?? '';
      if (f.isNotEmpty) return f;
    }
    final number = (data['number'] as num?)?.toInt() ?? 0;
    final denom = (data['denomination'] as num?)?.toInt() ?? 0;
    final bonus = data['bonus']?.toString() ?? '';
    var formula = (number > 0 && denom > 0) ? '${number}d$denom' : '';
    if (bonus.isNotEmpty) {
      formula = formula.isEmpty ? bonus : '$formula + $bonus';
    }
    return formula;
  }

  String _damageTypes(dynamic types) {
    if (types is List) {
      return types
          .map((t) => t.toString())
          .where((t) => t.isNotEmpty)
          .join(', ');
    }
    if (types is Map) {
      return types.keys.map((t) => t.toString()).join(', ');
    }
    return '';
  }

  String _formatRange(dynamic range) {
    if (range is Map) {
      final value = range['value'];
      if (value == null) return '';
      final units = range['units']?.toString() ?? 'ft';
      return '$value $units';
    }
    return range?.toString() ?? '';
  }

  String _formatSpellRange(dynamic range) {
    if (range is Map) {
      final value = range['value'];
      if (value == null) return '';
      if (value is num && value == -1) return 'Self';
      final units = range['units']?.toString() ?? '';
      return units.isEmpty ? '$value' : '$value $units';
    }
    return range?.toString() ?? '';
  }

  String _formatDuration(dynamic duration) {
    if (duration is Map) {
      final value = duration['value'];
      final units = duration['units']?.toString() ?? '';
      if (value == null) return units;
      return '$value $units'.trim();
    }
    return duration?.toString() ?? '';
  }

  String _formatTrait(dynamic trait) {
    if (trait is Map) {
      final custom = trait['custom']?.toString() ?? '';
      if (custom.isNotEmpty) return custom;
      final value = trait['value'];
      if (value is List) return value.map((e) => e.toString()).join(', ');
      return value?.toString() ?? '';
    }
    return trait?.toString() ?? '';
  }

  String _plain(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .trim();
  }
}
