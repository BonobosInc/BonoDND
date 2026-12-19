import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/server.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/classes/wiki_weapon.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/character/mainstats_view.dart';
import 'package:dnd/views/session/host.dart';
import 'package:dnd/views/spell_view.dart';
import 'package:dnd/views/weapon_view.dart';
import 'package:dnd/views/wiki/items_view.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/views/wiki_view.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';

const _phb2014 = WikiEntryMeta(
  source: 'PHB',
  sourceName: "Player's Handbook (2014)",
  edition: '2014',
  page: '241',
  origin: 'imported',
);

const _xphb2024 = WikiEntryMeta(
  source: 'XPHB',
  sourceName: "Player's Handbook (2024)",
  edition: '2024',
  page: '274',
  origin: 'imported',
);

const _mm2014 = WikiEntryMeta(
  source: 'MM',
  sourceName: 'Monster Manual (2014)',
  edition: '2014',
  page: '166',
  origin: 'imported',
);

const _mm2024 = WikiEntryMeta(
  source: 'XMM',
  sourceName: 'Monster Manual (2025)',
  edition: '2024',
  page: '180',
  origin: 'imported',
);

const _dmg2014 = WikiEntryMeta(
  source: 'DMG',
  sourceName: "Dungeon Master's Guide (2014)",
  edition: '2014',
  page: '268',
  origin: 'imported',
);

const _xdmg2024 = WikiEntryMeta(
  source: 'XDMG',
  sourceName: "Dungeon Master's Guide (2024)",
  edition: '2024',
  page: '73',
  origin: 'imported',
);

const _fireballAutomation =
    '{"schema":1,"kind":"spell","attack":false,"saveAbilities":["dexterity"],"primary":{"kind":"damage","formula":"8d6"}}';
const _battleaxeAutomation =
    '{"schema":1,"kind":"weapon","weaponType":"M","category":"martial","dmg1":"1d8","dmg2":"1d10","properties":["V"]}';

class _PickerParser extends WikiParser {
  @override
  Future<List<SpellData>> get spells async => [
    SpellData(
      name: 'Fireball',
      classes: const ['Wizard'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'old fireball text',
      id: 1,
      meta: _phb2014,
    ),
    SpellData(
      name: 'Fireball',
      classes: const ['Wizard'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '150 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'new fireball text',
      automation: _fireballAutomation,
      id: 2,
      meta: _xphb2024,
    ),
    SpellData(
      name: 'Burning Hands',
      classes: const ['Wizard'],
      level: '1',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: '15 feet',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'Burning hands 2024',
      id: 3,
      meta: _xphb2024,
    ),
    SpellData(
      name: 'Magic Missile',
      classes: const ['Wizard'],
      level: '1',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: '120 feet',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'Magic missile 2024',
      id: 4,
      meta: _xphb2024,
    ),
    SpellData(
      name: 'Cure Wounds',
      classes: const ['Cleric'],
      level: '1',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: 'Touch',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'Cleric spell 2014',
      id: 5,
      meta: _phb2014,
    ),
    SpellData(
      name: 'Cone of Cold',
      classes: const ['Wizard'],
      level: '5',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: '60 feet',
      components: 'V, S, M',
      duration: 'Instantaneous',
      text: 'High level wizard spell',
      id: 6,
      meta: _xphb2024,
    ),
    SpellData(
      name: 'Detect Magic',
      classes: const ['Wizard'],
      level: '1',
      school: 'D',
      ritual: 'YES',
      time: '1 action',
      range: 'Self',
      components: 'V, S',
      duration: 'Concentration, up to 10 minutes',
      text: 'Ritual spell',
      id: 7,
      meta: _xphb2024,
    ),
  ];

  @override
  Future<List<ClassData>> get classes async => [
    ClassData(
      name: 'Wizard',
      hd: '6',
      proficiency: '',
      spellAbility: 'Intelligence',
      numSkills: '2',
      autolevels: [
        Autolevel(
          level: '3',
          features: [
            FeatureData(
              name: 'Spellcasting',
              description: 'You can cast spells.',
            ),
            FeatureData(
              name: 'Arcane Recovery',
              description: 'Recover slots on a short rest.',
            ),
          ],
          slots: Slots(slots: const [4, 3, 2, 0, 0, 0, 0, 0, 0, 0]),
        ),
      ],
      id: 10,
      meta: _phb2014,
    ),
    ClassData(
      name: 'Wizard',
      hd: '6',
      proficiency: '',
      spellAbility: 'Intelligence',
      numSkills: '2',
      autolevels: [
        Autolevel(
          level: '3',
          features: [
            FeatureData(
              name: 'Spellcasting',
              description: 'You can cast spells (2024).',
            ),
          ],
          slots: Slots(slots: const [4, 3, 2, 0, 0, 0, 0, 0, 0, 0]),
        ),
      ],
      id: 11,
      meta: _xphb2024,
    ),
  ];

  @override
  Future<List<RaceData>> get races async => [
    RaceData(
      name: 'Elf',
      size: 'M',
      speed: 30,
      ability: 'Dex +2',
      proficiency: '',
      spellAbility: '',
      traits: [
        FeatureData(name: 'Darkvision', description: 'See in the dark.'),
      ],
      id: 20,
      meta: _phb2014,
    ),
    RaceData(
      name: 'Elf',
      size: 'M',
      speed: 30,
      ability: 'Dex +2',
      proficiency: '',
      spellAbility: '',
      traits: [
        FeatureData(name: 'Darkvision', description: 'See in the dark (2024).'),
      ],
      id: 21,
      meta: _xphb2024,
    ),
  ];

  @override
  Future<List<BackgroundData>> get backgrounds async => [
    BackgroundData(
      name: 'Acolyte',
      proficiency: '',
      traits: [
        FeatureData(
          name: 'Shelter of the Faithful',
          description: 'Temples offer shelter.',
        ),
      ],
      id: 30,
      meta: _phb2014,
    ),
  ];

  @override
  Future<List<FeatData>> get feats async => [
    FeatData(
      name: 'Actor',
      prerequisite: '',
      text: 'Skilled at mimicry and dramatics.',
      id: 40,
      meta: _phb2014,
    ),
  ];

  @override
  Future<List<Creature>> get creatures async => [
    Creature(
      name: 'Goblin',
      size: 'S',
      type: 'humanoid',
      alignment: 'neutral evil',
      ac: 15,
      maxHP: 7,
      currentHP: 7,
      cr: '1/4',
      traits: [Trait(name: 'Nimble Escape', description: 'Can disengage.')],
      id: 50,
      meta: _mm2014,
    ),
    Creature(
      name: 'Goblin',
      size: 'S',
      type: 'humanoid',
      alignment: 'neutral evil',
      ac: 15,
      maxHP: 7,
      currentHP: 7,
      cr: '1/4',
      traits: [Trait(name: 'Nimble Escape', description: 'Can disengage.')],
      id: 51,
      meta: _mm2024,
    ),
    Creature(
      name: 'Red Dragon',
      size: 'H',
      type: 'dragon',
      alignment: 'chaotic evil',
      ac: 19,
      maxHP: 256,
      currentHP: 256,
      cr: '10',
      id: 52,
      meta: _mm2014,
    ),
  ];

  @override
  Future<List<ItemData>> get items async => [
    ItemData(
      name: 'Longsword',
      type: 'M',
      weight: '3',
      value: '15',
      dmg1: '1d8',
      dmg2: '1d10',
      dmgType: 'S',
      property: 'M,V',
      text: 'A martial melee weapon.',
      id: 60,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Longsword',
      type: 'M',
      weight: '3',
      value: '15',
      dmg1: '1d8',
      dmg2: '1d10',
      dmgType: 'S',
      property: 'M,V',
      text: 'A martial melee weapon (2024).',
      id: 61,
      meta: _xphb2024,
    ),
    ItemData(
      name: 'Longbow',
      type: 'R',
      weight: '2',
      value: '50',
      dmg1: '1d8',
      dmgType: 'P',
      property: 'R,A',
      range: '150/600',
      text: 'A ranged weapon.',
      id: 62,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Dagger',
      type: 'M',
      weight: '1',
      value: '2',
      dmg1: '1d4',
      dmgType: 'P',
      property: 'M,F,L,T',
      range: '20/60',
      text: 'A light thrown weapon.',
      id: 63,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Battleaxe',
      type: 'M',
      weight: '4',
      value: '10',
      dmg1: '1d8',
      dmg2: '1d10',
      dmgType: 'S',
      property: 'M,V',
      text: 'A versatile battleaxe.',
      automation: _battleaxeAutomation,
      id: 64,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Flame Tongue',
      type: 'M',
      weight: '3',
      value: '5000',
      dmg1: '2d6',
      dmgType: 'F',
      property: 'M,V',
      magic: '1',
      detail: 'rare (requires attunement)',
      text: 'Flames run along this blade.',
      id: 65,
      meta: _xphb2024,
    ),
    ItemData(
      name: 'Legacy Mace',
      type: '',
      weight: '4',
      value: '5',
      dmg1: '1d6',
      dmgType: 'B',
      property: 'V',
      text: 'A simple weapon.',
      id: 66,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Simple Club',
      type: 'M',
      weight: '',
      value: '',
      text: '',
      id: 67,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Potion of Healing',
      type: 'P',
      weight: '0.5',
      value: '50',
      text: 'Restores hit points.',
      id: 70,
      meta: _phb2014,
    ),
    ItemData(
      name: 'Chain Mail',
      type: 'HA',
      weight: '55',
      value: '75',
      ac: '16',
      text: 'Heavy armor.',
      id: 71,
      meta: _phb2014,
    ),
  ];

  @override
  Future<Map<String, int>> getEntityCounts() async => {
    'classes': 2,
    'races': 2,
    'backgrounds': 1,
    'feats': 1,
    'spells': 7,
    'creatures': 3,
    'items': 10,
  };
}

class _DuplicateItemPickerParser extends _PickerParser {
  @override
  Future<List<ItemData>> get items async => [
    ...await super.items,
    ItemData(
      name: 'Antimatter Rifle',
      type: 'R',
      weight: '10',
      value: '',
      dmg1: '6d8',
      dmgType: 'N',
      property: 'R,AF|DMG,RLD,2H',
      text: 'Ammunition, reload and two-handed (2014).',
      id: 80,
      meta: _dmg2014,
    ),
    ItemData(
      name: 'Antimatter Rifle',
      type: 'R',
      weight: '10',
      value: '',
      dmg1: '6d8',
      dmgType: 'N',
      property: 'R,AF|XDMG,RLD|XDMG,2H|XPHB',
      text: 'Ammunition, reload and two-handed (2024).',
      id: 81,
      meta: _xdmg2024,
    ),
  ];
}

class _PickerManager extends ProfileManager {
  final List<Map<String, dynamic>> spells = [];
  final List<Map<String, dynamic>> addedItems = [];
  final List<Map<String, dynamic>> addedWeapons = [];
  final List<Creature> addedCreatures = [];
  int _nextId = 1;

  @override
  bool get isReadOnly => false;

  @override
  Future<List<Map<String, dynamic>>> getStats() async => [
    {
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statCON: 12,
      Defines.statINT: 18,
      Defines.statWIS: 15,
      Defines.statCHA: 12,
      Defines.statProficiencyBonus: 2,
      Defines.statLevel: 3,
      Defines.statXP: 900,
      Defines.statCurrentHP: 20,
      Defines.statMaxHP: 20,
      Defines.statTempHP: 0,
      Defines.statArmor: 14,
      Defines.statInspiration: 0,
      Defines.statInitiative: 2,
      Defines.statInitiativeBonus: 0,
      Defines.statMovement: 30,
      Defines.statCurrentHitDice: 3,
      Defines.statMaxHitDice: 3,
      Defines.statHitDiceFactor: 'd6',
      Defines.statSpellAttackBonus: 7,
      Defines.statSpellSaveDC: 15,
      Defines.statAttunmentCount: 0,
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getSavingThrows() async => [];
  @override
  Future<List<Map<String, dynamic>>> getSkills() async => [];
  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [
    {Defines.infoName: 'Hero', Defines.infoSpellcastingClass: 'Wizard'},
  ];
  @override
  Future<List<Map<String, dynamic>>> getProficiencies() async => [];
  @override
  Future<List<Map<String, dynamic>>> getBagItems() async => [];
  @override
  Future<List<Map<String, dynamic>>> getItems() async => List.of(addedItems);
  @override
  Future<List<Map<String, dynamic>>> getItemTypes() async => [
    {'ID': 1, 'type_name': 'Sonstige', 'is_default': 1},
  ];
  @override
  Future<List<Map<String, dynamic>>> getAllSpells() async => List.of(spells);
  @override
  Future<List<Map<String, dynamic>>> getSpellSlots() async => [
    {'spellslot': Defines.slotOne, 'total': 4, 'spent': 0},
  ];
  @override
  Future<List<Map<String, dynamic>>> getTracker() async => [];
  @override
  Future<List<Map<String, dynamic>>> getConditions() async => [];
  @override
  Future<List<Creature>> getCreatures() async => List.of(addedCreatures);
  @override
  Future<List<Map<String, dynamic>>> getWeapons() async =>
      List.of(addedWeapons);

  @override
  Future<void> addSpell({
    required String spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  }) async {
    spells.add({
      'ID': _nextId++,
      'spellname': spellName,
      'status': status,
      'level': level,
      'description': description,
      'reach': reach,
      'duration': duration,
    });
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
  }) async {
    await addSpell(
      spellName: spellName,
      status: status,
      level: level,
      description: description,
      reach: reach,
      duration: duration,
    );
    spells.last['automation'] = automation ?? '';
  }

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
  }) async {
    await addWeapon(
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
    addedWeapons.last['automation'] = automation ?? '';
  }

  @override
  Future<void> updateSpell({
    required dynamic uuid,
    String? spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  }) async {
    final index = spells.indexWhere((spell) => spell['ID'] == uuid);
    if (index < 0) return;
    spells[index] = {
      ...spells[index],
      'spellname': ?spellName,
      'status': ?status,
      'level': ?level,
      'description': ?description,
      'reach': ?reach,
      'duration': ?duration,
    };
  }

  @override
  Future<void> removeSpell(dynamic uuid) async {
    spells.removeWhere((spell) => spell['ID'] == uuid);
  }

  @override
  Future<void> addItem({
    required String itemname,
    String? description,
    String? type,
    int? amount,
    int? attunement,
    String? weight,
    String? value,
  }) async {
    addedItems.add({
      'ID': _nextId++,
      'itemname': itemname,
      'description': description,
      'type': type,
      'amount': amount,
      'attunement': attunement,
      Defines.itemWeight: weight,
      Defines.itemValue: value,
    });
  }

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
  }) async {
    final index = addedItems.indexWhere((item) => item['ID'] == uuid);
    if (index < 0) return;
    addedItems[index] = {
      ...addedItems[index],
      'itemname': ?itemname,
      'description': ?description,
      'type': ?type,
      'amount': ?amount,
      'attunement': ?attunement,
      Defines.itemWeight: ?weight,
      Defines.itemValue: ?value,
    };
  }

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
  }) async {
    addedWeapons.add({
      'ID': _nextId++,
      Defines.weaponName: weapon,
      Defines.weaponAttr: attribute ?? '',
      Defines.weaponReach: reach ?? '',
      Defines.weaponBonus: bonus ?? '',
      Defines.weaponDamage: damage ?? '',
      Defines.weaponDamageType: damagetype ?? '',
      Defines.weaponDescription: description ?? '',
      Defines.weaponAttunement: attunement ?? 0,
      Defines.weaponWeight: weight ?? '',
      Defines.weaponValue: value ?? '',
      Defines.weaponProperties: properties ?? '',
    });
  }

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
  }) async {
    final index = addedWeapons.indexWhere((item) => item['ID'] == uuid);
    if (index < 0) return;
    addedWeapons[index] = {
      ...addedWeapons[index],
      Defines.weaponName: ?weapon,
      Defines.weaponAttr: ?attribute,
      Defines.weaponReach: ?reach,
      Defines.weaponBonus: ?bonus,
      Defines.weaponDamage: ?damage,
      Defines.weaponDamageType: ?damagetype,
      Defines.weaponDescription: ?description,
      Defines.weaponAttunement: ?attunement,
      Defines.weaponWeight: ?weight,
      Defines.weaponValue: ?value,
      Defines.weaponProperties: ?properties,
    };
  }

  @override
  Future<void> removeweapon(dynamic uuid) async {
    addedWeapons.removeWhere((item) => item['ID'] == uuid);
  }

  @override
  Future<void> addCreature(Creature creature) async {
    addedCreatures.add(creature);
  }

  @override
  Future<void> updateCreature(Creature creature) async {}
  @override
  Future<void> removeCreature(int uuid) async {}
  @override
  Future<void> updateBag({
    required String field,
    required dynamic value,
  }) async {}
  @override
  Future<void> updateStats({
    required String field,
    required dynamic value,
  }) async {}
  @override
  Future<void> addTracker({
    String? tracker,
    int? value,
    int? max,
    String? type,
  }) async {}
  @override
  Future<void> addCondition({required String condition}) async {}
  @override
  Future<void> updateCondition({
    required dynamic uuid,
    String? condition,
  }) async {}
  @override
  Future<void> removeCondition(int uuid) async {}
}

class _RecordingServer extends DnDMulticastServer {
  final List<Map<String, dynamic>> addedMonsters = [];

  @override
  void addMonster(Map<String, dynamic> monster) {
    addedMonsters.add(monster);
  }
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: ThemeMode.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

Finder _rowCheckbox(String entryKey) => find.descendant(
  of: find.byKey(ValueKey('wiki-entry-$entryKey')),
  matching: find.byType(Checkbox),
);

String _keyFor(dynamic entry) => wikiPickerEntryKey(entry);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('picker session and weapon helpers', () {
    test('stable identity separates same-name editions and selection', () {
      final parser = _PickerParser();
      final entries = <dynamic>[];
      for (final meta in [_phb2014, _xphb2024]) {
        entries.add(
          SpellData(
            name: 'Fireball',
            classes: const ['Wizard'],
            level: '3',
            school: 'V',
            ritual: 'NO',
            time: '1 action',
            range: '150 feet',
            components: 'V, S, M',
            duration: 'Instantaneous',
            text: 'text',
            id: meta.edition == '2014' ? 1 : 2,
            meta: meta,
          ),
        );
      }
      final session = WikiPickerSession(
        mode: WikiPickerMode.multi,
        category: WikiCategory.spells,
        initialSelection: entries,
      );
      expect(_keyFor(entries[0]), isNot(_keyFor(entries[1])));
      expect(session.selectedCount, 2);
      session.setSelected(entries[0], false);
      expect(session.isSelected(entries[0]), isFalse);
      expect(session.isSelected(entries[1]), isTrue);
      expect(session.selectedEntries, [entries[1]]);
      session.clear();
      expect(session.selectedCount, 0);
      expect(parser.spells, completes);
    });

    test(
      'weapon detection and mapping cover codes, extras and missing fields',
      () {
        final loc = lookupAppLocalizations(const Locale('en'));
        expect(
          isWikiWeaponItem(
            ItemData(name: 'A', type: 'M', weight: '', value: '', text: ''),
          ),
          isTrue,
        );
        expect(
          isWikiWeaponItem(
            ItemData(name: 'A', type: 'R', weight: '', value: '', text: ''),
          ),
          isTrue,
        );
        expect(
          isWikiWeaponItem(
            ItemData(
              name: 'A',
              type: '',
              weight: '',
              value: '',
              text: '',
              dmg1: '1d6',
            ),
          ),
          isTrue,
        );
        expect(
          isWikiWeaponItem(
            ItemData(name: 'A', type: 'P', weight: '', value: '', text: ''),
          ),
          isFalse,
        );
        expect(wikiWeaponDamageTypeName('S'), 'Slashing');
        expect(wikiWeaponDamageTypeName('P'), 'Piercing');
        expect(wikiWeaponDamageTypeName('B'), 'Bludgeoning');
        expect(wikiWeaponDamageTypeName('F'), 'Fire');
        expect(wikiWeaponDamageTypeName('slashing'), 'Slashing');

        final battleaxe = ItemData(
          name: 'Battleaxe',
          type: 'M',
          weight: '4',
          value: '10',
          dmg1: '1d8',
          dmg2: '1d10',
          dmgType: 'S',
          property: 'M,V',
          text: 'A versatile battleaxe.',
        );
        expect(wikiWeaponPropertyLabels(battleaxe), ['Versatile']);

        final dagger2024 = ItemData(
          name: 'Dagger',
          type: 'M',
          weight: '1',
          value: '2',
          property: 'M,F|XPHB,L|XPHB,T|XPHB',
          text: 'A dagger.',
        );
        expect(wikiWeaponPropertyLabels(dagger2024), [
          'Finesse',
          'Light',
          'Thrown',
        ]);
        final rifle2024 = ItemData(
          name: 'Antimatter Rifle',
          type: 'R',
          weight: '10',
          value: '',
          property: 'R,AF|XDMG,RLD|XDMG,2H|XPHB',
          text: 'A futuristic rifle.',
        );
        expect(wikiWeaponPropertyLabels(rifle2024), [
          'Ammunition',
          'Reload',
          'Two-Handed',
        ]);
        expect(parseDndProperties('F|XPHB, L|XPHB, T|XPHB'), [
          'Finesse',
          'Light',
          'Thrown',
        ]);
        expect(parseDndProperties('Finesse, Custom|Edge'), [
          'Finesse',
          'Custom|Edge',
        ]);
        final data = mapWikiWeaponItemToCharacter(battleaxe, loc);
        expect(data.name, 'Battleaxe');
        expect(data.damage, '1d8');
        expect(data.damageType, 'Slashing');
        expect(data.reach, '');
        expect(data.attunement, 0);
        expect(data.weight, '4');
        expect(data.value, '10');
        expect(data.properties, ['Versatile']);
        expect(data.description, contains('Versatile: 1d10'));
        expect(data.description, isNot(contains('Properties:')));
        expect(data.description, isNot(contains('Weight:')));
        expect(data.description, isNot(contains('Value:')));
        expect(data.description, endsWith('A versatile battleaxe.'));

        final magic = mapWikiWeaponItemToCharacter(
          ItemData(
            name: 'Flame Tongue',
            type: 'M',
            weight: '3',
            value: '5000',
            dmg1: '2d6',
            dmgType: 'F',
            property: 'M,V',
            magic: '1',
            detail: 'rare (requires attunement)',
            text: 'Flames run along this blade.',
          ),
          loc,
        );
        expect(magic.damageType, 'Fire');
        expect(magic.attunement, 1);
        expect(magic.description, contains('rare (requires attunement)'));

        final legacy = mapWikiWeaponItemToCharacter(
          ItemData(
            name: 'Legacy Mace',
            type: '',
            weight: '4',
            value: '5',
            dmg1: '1d6',
            dmgType: 'B',
            property: 'V',
            text: 'A simple weapon.',
          ),
          loc,
        );
        expect(legacy.damageType, 'Bludgeoning');
        expect(wikiWeaponTypeCode(legacyItem()), 'M');

        final magicItem = mapWikiWeaponItemToCharacter(
          ItemData(
            name: 'Magic Blade',
            type: 'M',
            weight: '',
            value: '',
            magic: '1',
            text: 'A faintly glowing blade.',
          ),
          loc,
        );
        expect(magicItem.description, contains('Magic item'));

        final missing = mapWikiWeaponItemToCharacter(
          ItemData(
            name: 'Simple Club',
            type: 'M',
            weight: '',
            value: '',
            text: '',
          ),
          loc,
        );
        expect(missing.description, loc.nodescription);
        expect(missing.damage, '');
        expect(missing.damageType, '');
      },
    );

    test('duplicate-aware picker labels distinguish editions', () {
      final loc = lookupAppLocalizations(const Locale('en'));
      final entries = [
        SpellData(
          name: 'Fireball',
          classes: const ['Wizard'],
          level: '3',
          school: 'V',
          ritual: 'NO',
          time: '1 action',
          range: '150 feet',
          components: 'V, S, M',
          duration: 'Instantaneous',
          text: 'old',
          meta: _phb2014,
        ),
        SpellData(
          name: 'Fireball',
          classes: const ['Wizard'],
          level: '3',
          school: 'V',
          ritual: 'NO',
          time: '1 action',
          range: '150 feet',
          components: 'V, S, M',
          duration: 'Instantaneous',
          text: 'new',
          meta: _xphb2024,
        ),
      ];
      final labels = entries
          .map((entry) => wikiPickerLabel(entry, entries, loc))
          .toList();
      expect(labels[0], contains("Player's Handbook (2014)"));
      expect(labels[1], contains("Player's Handbook (2024)"));
    });
  });

  testWidgets(
    'spell picker is multi-select, filterable and maps imported spells',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final parser = _PickerParser();
      final manager = _PickerManager();
      final spells = await parser.spells;
      final fireball2014 = spells[0];
      final fireball2024 = spells[1];
      final burningHands = spells[2];

      await tester.pumpWidget(
        _app(SpellManagementPage(profileManager: manager, wikiParser: parser)),
      );
      await tester.pumpAndSettle();

      // Empty-state action opens the same New Spell / Import menu.
      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      expect(find.text('New Spell'), findsOneWidget);
      expect(find.text('Import Spells from Wiki'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import Spells from Wiki'));
      await tester.pumpAndSettle();

      expect(find.text('Import spells'), findsOneWidget);
      expect(find.text('Compendium'), findsNothing);
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('2 versions'), findsOneWidget);
      final key2014 = _keyFor(fireball2014);
      final key2024 = _keyFor(fireball2024);
      expect(
        find.byKey(const ValueKey('wiki-filter-version-preference')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(ValueKey('wiki-entry-$key2024')),
          matching: find.text("Player's Handbook (2024)"),
        ),
        findsOneWidget,
      );
      expect(find.byKey(ValueKey('wiki-entry-$key2014')), findsNothing);
      expect(find.byTooltip('Add to favorites'), findsNothing);
      expect(find.text('0 selected'), findsOneWidget);
      expect(find.byKey(const ValueKey('wiki-picker-confirm')), findsOneWidget);

      // Open the grouped row and switch to the 2014 edition via source tag.
      await tester.tap(find.byKey(ValueKey('wiki-entry-$key2024')));
      await tester.pumpAndSettle();
      expect(find.text('new fireball text'), findsOneWidget);
      final trigger = find.byKey(const ValueKey('wiki-source-version-trigger'));
      expect(trigger, findsOneWidget);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(find.text('Versions'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('wiki-version-choice-1')));
      await tester.pumpAndSettle();
      expect(find.text('old fireball text'), findsOneWidget);
      final detailAction = find.byKey(
        const ValueKey('wiki-picker-detail-action'),
      );
      expect(
        find.descendant(of: detailAction, matching: find.text('Select')),
        findsOneWidget,
      );
      await tester.tap(detailAction);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ValueKey('wiki-entry-$key2014')),
          matching: find.text("Player's Handbook (2014)"),
        ),
        findsOneWidget,
      );

      // Clear resets the selection and disables confirm.
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('wiki-picker-confirm')),
            )
            .onPressed,
        isNull,
      );

      // Select again, then check detail Selected toggle.
      await tester.tap(_rowCheckbox(key2024));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('wiki-entry-$key2024')));
      await tester.pumpAndSettle();
      expect(find.text('new fireball text'), findsOneWidget);
      final selectedDetailAction = find.byKey(
        const ValueKey('wiki-picker-detail-action'),
      );
      expect(
        find.descendant(
          of: selectedDetailAction,
          matching: find.text('Selected'),
        ),
        findsOneWidget,
      );
      await tester.tap(selectedDetailAction);
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);

      // Select Fireball and Burning Hands, then verify persistence through filters/search.
      await tester.tap(_rowCheckbox(key2024));
      await tester.pumpAndSettle();
      await tester.tap(_rowCheckbox(_keyFor(burningHands)));
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.ensureVisible(find.text('Edition'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edition'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2024').last);
      await tester.pumpAndSettle();
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Burning Hands'), findsOneWidget);
      expect(find.text('2 selected'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Burning');
      await tester.pumpAndSettle();
      expect(find.text('Burning Hands'), findsOneWidget);
      expect(find.text('Fireball'), findsNothing);
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('wiki-picker-confirm')));
      await tester.pumpAndSettle();

      expect(manager.spells, hasLength(2));
      final names = manager.spells.map((s) => s['spellname']).toSet();
      expect(names, {'Fireball', 'Burning Hands'});
      final importedFireball = manager.spells.firstWhere(
        (s) => s['spellname'] == 'Fireball',
      );
      expect(importedFireball['status'], Defines.spellKnown);
      expect(importedFireball['level'], 3);
      expect(importedFireball['reach'], '150 feet');
      expect(importedFireball['duration'], 'Instantaneous');
      expect(importedFireball['description'], 'new fireball text');
      expect(importedFireball['automation'], _fireballAutomation);
      expect(find.text('2 Spells imported'), findsOneWidget);
      expect(find.text('Fireball'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('spell picker filters level, school, class and ritual', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _PickerParser();
    final manager = _PickerManager();
    await tester.pumpWidget(
      _app(SpellManagementPage(profileManager: manager, wikiParser: parser)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Spell'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import Spells from Wiki'));
    await tester.pumpAndSettle();

    // Level filter.
    await tester.tap(find.text('Level'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Level 1').last);
    await tester.pumpAndSettle();
    expect(find.text('Burning Hands'), findsOneWidget);
    expect(find.text('Fireball'), findsNothing);
    expect(find.text('Magic Missile'), findsOneWidget);
    expect(find.text('Detect Magic'), findsOneWidget);

    // School EV excludes the divination ritual inside the level filter.
    await tester.ensureVisible(find.text('School'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Evocation').last);
    await tester.pumpAndSettle();
    expect(find.text('Magic Missile'), findsOneWidget);
    expect(find.text('Detect Magic'), findsNothing);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    // Class filter.
    await tester.ensureVisible(find.text('Classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cleric').last);
    await tester.pumpAndSettle();
    expect(find.text('Cure Wounds'), findsOneWidget);
    expect(find.text('Fireball'), findsNothing);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    // Ritual only.
    await tester.ensureVisible(find.text('Ritual'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ritual'));
    await tester.pumpAndSettle();
    expect(find.text('Detect Magic'), findsOneWidget);
    expect(find.text('Fireball'), findsNothing);
    await tester.tap(find.text('Ritual'));
    await tester.pumpAndSettle();
    // School filter.
    await tester.ensureVisible(find.text('School'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('School'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Divination').last);
    await tester.pumpAndSettle();
    expect(find.text('Detect Magic'), findsOneWidget);
    expect(find.text('Burning Hands'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New Spell menu still opens manual spell dialog', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        SpellManagementPage(
          profileManager: _PickerManager(),
          wikiParser: _PickerParser(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Spell'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Spell'));
    await tester.pumpAndSettle();
    expect(find.text('Add Spell'), findsWidgets);
    expect(find.text('SPELL NAME'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('bag imports items through new picker with existing defaults', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final manager = _PickerManager();
    final parser = _PickerParser();
    final items = await parser.items;
    final potion = items.firstWhere((item) => item.name == 'Potion of Healing');
    final chain = items.firstWhere((item) => item.name == 'Chain Mail');

    await tester.pumpWidget(
      _app(BagPage(profileManager: manager, wikiParser: parser)),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add Item'), findsNothing);
    expect(find.byTooltip('Import from Wiki'), findsNothing);
    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('Manage Item Types'), findsOneWidget);

    // Empty-state action opens the same New Item / Import menu sheet.
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();
    expect(find.text('New Item'), findsOneWidget);
    expect(find.text('Import Items from Wiki'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // The same sheet can open the manual item editor.
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Item'));
    await tester.pumpAndSettle();
    expect(find.text('Add Item'), findsWidgets);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import Items from Wiki'));
    await tester.pumpAndSettle();
    expect(find.text('Import items'), findsOneWidget);
    final searchField = find.byType(TextField).first;
    await tester.enterText(searchField, 'Potion');
    await tester.pumpAndSettle();
    expect(find.text('Potion of Healing'), findsOneWidget);
    expect(find.text('Longsword'), findsNothing);
    await tester.tap(_rowCheckbox(_keyFor(potion)));
    await tester.pumpAndSettle();
    await tester.enterText(searchField, 'Chain');
    await tester.pumpAndSettle();
    expect(find.text('Chain Mail'), findsOneWidget);
    await tester.tap(_rowCheckbox(_keyFor(chain)));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    await tester.enterText(searchField, '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Potion').last);
    await tester.pumpAndSettle();
    expect(find.text('Potion of Healing'), findsOneWidget);
    expect(find.text('Chain Mail'), findsNothing);
    expect(find.text('2 selected'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('wiki-picker-confirm')));
    await tester.pumpAndSettle();

    expect(manager.addedItems, hasLength(2));
    final names = manager.addedItems.map((i) => i['itemname']).toSet();
    expect(names, {'Potion of Healing', 'Chain Mail'});
    final potionRow = manager.addedItems.firstWhere(
      (i) => i['itemname'] == 'Potion of Healing',
    );
    final chainRow = manager.addedItems.firstWhere(
      (i) => i['itemname'] == 'Chain Mail',
    );
    expect(potionRow[Defines.itemWeight], '0.5');
    expect(potionRow[Defines.itemValue], '50');
    expect(chainRow[Defines.itemWeight], '55');
    expect(chainRow[Defines.itemValue], '75');
    for (final item in manager.addedItems) {
      expect(item['type'], 'Sonstige');
      expect(item['amount'], 1);
      expect(item['attunement'], 0);
    }
    expect(find.text('2 Items imported'), findsOneWidget);

    // Manual add remains available from the header add action.
    await tester.tap(find.text('Add Item'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Item'));
    await tester.pumpAndSettle();
    expect(find.text('Add Item'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('weapon picker filters, detail stats and import mapping', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final manager = _PickerManager();
    final parser = _PickerParser();
    final items = await parser.items;
    final battleaxe = items.firstWhere((item) => item.name == 'Battleaxe');
    final flameTongue = items.firstWhere((item) => item.name == 'Flame Tongue');
    final longbow = items.firstWhere((item) => item.name == 'Longbow');
    final simpleClub = items.firstWhere((item) => item.name == 'Simple Club');
    final legacyMace = items.firstWhere((item) => item.name == 'Legacy Mace');

    await tester.pumpWidget(
      _app(WeaponPage(profileManager: manager, wikiParser: parser)),
    );
    await tester.pumpAndSettle();

    // Empty-state action opens the same menu.
    await tester.tap(find.text('Add Weapon'));
    await tester.pumpAndSettle();
    expect(find.text('New Weapon'), findsOneWidget);
    expect(find.text('Import Weapons from Wiki'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Weapon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Weapon'));
    await tester.pumpAndSettle();
    expect(find.text('Add Weapon'), findsWidgets);
    expect(find.text('WEAPON'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Weapon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import Weapons from Wiki'));
    await tester.pumpAndSettle();

    expect(find.text('Import weapons'), findsOneWidget);
    final searchField = find.byType(TextField).first;
    await tester.enterText(searchField, 'Potion');
    await tester.pumpAndSettle();
    expect(find.text('Potion of Healing'), findsNothing);
    await tester.enterText(searchField, 'Chain');
    await tester.pumpAndSettle();
    expect(find.text('Chain Mail'), findsNothing);

    await tester.enterText(searchField, 'Longsword');
    await tester.pumpAndSettle();
    expect(find.text('Longsword'), findsNWidgets(2));
    expect(find.text('2 versions'), findsOneWidget);
    expect(find.text('1d8 · (1d10) · Slashing'), findsOneWidget);
    await tester.enterText(searchField, 'Simple Club');
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('wiki-entry-${_keyFor(simpleClub)}')),
      findsOneWidget,
    );
    await tester.enterText(searchField, 'Legacy Mace');
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('wiki-entry-${_keyFor(legacyMace)}')),
      findsOneWidget,
    );
    await tester.enterText(searchField, 'Longbow');
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('wiki-entry-${_keyFor(longbow)}')),
      findsOneWidget,
    );
    expect(find.text('1d8 · Piercing'), findsOneWidget);
    await tester.enterText(searchField, '');
    await tester.pumpAndSettle();

    // Weapon type filter.
    await tester.tap(find.text('Weapon type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ranged').last);
    await tester.pumpAndSettle();
    expect(find.text('Longbow'), findsOneWidget);
    expect(find.text('Battleaxe'), findsNothing);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    // Damage type filter.
    await tester.tap(find.text('Damage Type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fire').last);
    await tester.pumpAndSettle();
    expect(find.text('Flame Tongue'), findsOneWidget);
    expect(find.text('Longbow'), findsNothing);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    // Open Battleaxe detail: shared stat block with provenance and Select action.
    await tester.enterText(searchField, 'Battleaxe');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('wiki-entry-${_keyFor(battleaxe)}')));
    await tester.pumpAndSettle();
    expect(find.text('DAMAGE'), findsOneWidget);
    expect(find.text('1d8'), findsWidgets);
    expect(find.text('VERSATILE'), findsOneWidget);
    expect(find.text('1d10'), findsWidgets);
    expect(find.text('DAMAGE TYPE'), findsOneWidget);
    expect(find.text('Slashing'), findsOneWidget);
    expect(find.text('PROPERTIES'), findsOneWidget);
    expect(find.text('Versatile'), findsOneWidget);
    expect(find.text("Player's Handbook (2014)"), findsWidgets);
    expect(find.text('A versatile battleaxe.'), findsOneWidget);
    final detailAction = find.byKey(
      const ValueKey('wiki-picker-detail-action'),
    );
    expect(
      find.descendant(of: detailAction, matching: find.text('Select')),
      findsOneWidget,
    );
    await tester.tap(detailAction);
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    // Select Flame Tongue too and import.
    await tester.enterText(searchField, 'Flame Tongue');
    await tester.pumpAndSettle();
    await tester.tap(_rowCheckbox(_keyFor(flameTongue)));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    final confirm = find.byKey(const ValueKey('wiki-picker-confirm'));
    expect(
      find.descendant(of: confirm, matching: find.text('Import 2 Weapons')),
      findsOneWidget,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(manager.addedWeapons, hasLength(2));
    final axe = manager.addedWeapons.firstWhere(
      (w) => w[Defines.weaponName] == 'Battleaxe',
    );
    expect(axe[Defines.weaponDamage], '1d8');
    expect(axe[Defines.weaponDamageType], 'Slashing');
    expect(axe[Defines.weaponReach], '');
    expect(axe[Defines.weaponAttr], '');
    expect(axe[Defines.weaponBonus], '');
    expect(axe[Defines.weaponAttunement], 0);
    expect(axe[Defines.weaponWeight], '4');
    expect(axe[Defines.weaponValue], '10');
    final battleaxeRow = manager.addedWeapons.firstWhere(
      (w) => w[Defines.weaponName] == 'Battleaxe',
    );
    expect(battleaxeRow[Defines.weaponProperties], 'Versatile');
    expect(
      battleaxeRow[Defines.weaponDescription],
      contains('Versatile: 1d10'),
    );
    expect(
      battleaxeRow[Defines.weaponDescription],
      isNot(contains('Properties:')),
    );
    expect(battleaxeRow[Defines.weaponDescription], isNot(contains('Weight:')));
    expect(battleaxeRow['automation'], _battleaxeAutomation);
    final flame = manager.addedWeapons.firstWhere(
      (w) => w[Defines.weaponName] == 'Flame Tongue',
    );
    expect(flame[Defines.weaponDamageType], 'Fire');
    expect(flame[Defines.weaponAttunement], 1);
    expect(flame[Defines.weaponWeight], '3');
    expect(flame[Defines.weaponValue], '5000');
    expect(flame[Defines.weaponProperties], 'Versatile');
    expect(
      flame[Defines.weaponDescription],
      contains('rare (requires attunement)'),
    );
    expect(find.text('2 Weapons imported'), findsOneWidget);
    expect(find.text('Battleaxe'), findsOneWidget);
    expect(find.text('Flame Tongue'), findsOneWidget);

    // Imported weapon details open from the card; editing remains one tap away.
    await tester.tap(find.text('Battleaxe'));
    await tester.pumpAndSettle();
    expect(find.text('DETAILS'), findsOneWidget);
    expect(find.text('Weight: 4 lb'), findsWidgets);
    expect(find.text('Value: 10 gp'), findsWidgets);
    expect(find.text('Versatile'), findsWidgets);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Weapon'), findsOneWidget);
    final textFields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(
      textFields.any((field) => field.controller?.text == 'Battleaxe'),
      isTrue,
    );
    expect(
      textFields.any((field) => field.controller?.text == 'Slashing'),
      isTrue,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Weapon'), findsNothing);

    final mappedBow = mapWikiWeaponItemToCharacter(
      longbow,
      lookupAppLocalizations(const Locale('en')),
    );
    expect(mappedBow.reach, '150/600');
    expect(mappedBow.damageType, 'Piercing');
    expect(mappedBow.properties, contains('Ammunition'));
    expect(mappedBow.weight, '2');
    expect(mappedBow.value, '50');
    expect(mappedBow.description, isNot(contains('Properties:')));
    expect(battleaxe.dmg2, '1d10');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'duplicate picker rows group, follow preference and allow one version',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final parser = _DuplicateItemPickerParser();
      final manager = _PickerManager();
      final items = await parser.items;
      final rifle2014 = items.firstWhere((item) => item.id == 80);
      final rifle2024 = items.firstWhere((item) => item.id == 81);
      final key2014 = _keyFor(rifle2014);
      final key2024 = _keyFor(rifle2024);

      await tester.pumpWidget(
        _app(WeaponPage(profileManager: manager, wikiParser: parser)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Weapon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import Weapons from Wiki'));
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      await tester.enterText(searchField, 'Antimatter');
      await tester.pumpAndSettle();

      expect(find.text('Antimatter Rifle'), findsOneWidget);
      expect(find.text('2 versions'), findsOneWidget);
      expect(find.byKey(ValueKey('wiki-entry-$key2024')), findsOneWidget);
      expect(find.byKey(ValueKey('wiki-entry-$key2014')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ValueKey('wiki-entry-$key2024')),
          matching: find.text("Dungeon Master's Guide (2024)"),
        ),
        findsOneWidget,
      );

      final prefChip = find.byKey(
        const ValueKey('wiki-filter-version-preference'),
      );
      expect(prefChip, findsOneWidget);
      await tester.ensureVisible(prefChip);
      await tester.pumpAndSettle();
      await tester.tap(prefChip);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prefer 2014'));
      await tester.pumpAndSettle();

      expect(find.byKey(ValueKey('wiki-entry-$key2014')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ValueKey('wiki-entry-$key2014')),
          matching: find.text("Dungeon Master's Guide (2014)"),
        ),
        findsOneWidget,
      );

      // Select 2014, then switch to 2024 and select: selection is replaced.
      await tester.tap(_rowCheckbox(key2014));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('wiki-entry-$key2014')));
      await tester.pumpAndSettle();
      expect(
        find.text('Ammunition, reload and two-handed (2014).'),
        findsOneWidget,
      );
      final trigger = find.byKey(const ValueKey('wiki-source-version-trigger'));
      expect(trigger, findsOneWidget);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('wiki-version-choice-81')));
      await tester.pumpAndSettle();
      expect(
        find.text('Ammunition, reload and two-handed (2024).'),
        findsOneWidget,
      );
      final detailAction = find.byKey(
        const ValueKey('wiki-picker-detail-action'),
      );
      expect(
        find.descendant(of: detailAction, matching: find.text('Select')),
        findsOneWidget,
      );
      await tester.tap(detailAction);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      expect(find.byKey(ValueKey('wiki-entry-$key2024')), findsOneWidget);
      expect(tester.widget<Checkbox>(_rowCheckbox(key2024)).value, isTrue);

      await tester.tap(find.byKey(const ValueKey('wiki-picker-confirm')));
      await tester.pumpAndSettle();
      expect(manager.addedWeapons, hasLength(1));
      final imported = manager.addedWeapons.single;
      expect(imported[Defines.weaponName], 'Antimatter Rifle');
      expect(
        imported[Defines.weaponProperties],
        'Ammunition, Reload, Two-Handed',
      );
      expect(find.text('Ammunition'), findsOneWidget);
      expect(find.text('Reload'), findsOneWidget);
      expect(find.text('Two-Handed'), findsOneWidget);
      expect(find.textContaining('XPHB'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('single picker returns the chosen grouped edition', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _DuplicateItemPickerParser();
    final items = await parser.items;
    final rifle2014 = items.firstWhere((item) => item.id == 80);
    final rifle2024 = items.firstWhere((item) => item.id == 81);
    ItemData? selected;

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  selected = await pushWikiSinglePicker<ItemData>(
                    context: context,
                    parser: parser,
                    category: WikiCategory.items,
                    title: 'Choose Item',
                  );
                },
                child: const Text('Open picker'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Item'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Antimatter');
    await tester.pumpAndSettle();
    expect(find.text('Antimatter Rifle'), findsOneWidget);
    expect(find.text('2 versions'), findsOneWidget);
    expect(
      find.byKey(ValueKey('wiki-entry-${_keyFor(rifle2024)}')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(ValueKey('wiki-entry-${_keyFor(rifle2024)}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('wiki-source-version-trigger')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(ValueKey('wiki-version-choice-${rifle2014.id}')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('wiki-picker-detail-action')));
    await tester.pumpAndSettle();
    expect(selected?.id, rifle2014.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary item detail is unaffected by weapon stat block', (
    tester,
  ) async {
    final parser = _PickerParser();
    final potion = (await parser.items).firstWhere(
      (i) => i.name == 'Potion of Healing',
    );
    await tester.pumpWidget(_app(ItemDetailPage(item: potion)));
    await tester.pumpAndSettle();
    expect(find.text('Potion of Healing'), findsWidgets);
    expect(find.text('Restores hit points.'), findsOneWidget);
    expect(find.textContaining('Damage:'), findsNothing);
    expect(find.textContaining('Versatile:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('character companion and session host share creature picker', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _PickerParser();
    final manager = _PickerManager();
    final creatures = await parser.creatures;
    final goblin2024 = creatures[1];
    final dragon = creatures[2];

    await tester.pumpWidget(
      _app(
        Scaffold(
          body: MainStatsPage(profileManager: manager, wikiParser: parser),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Add Companion'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Add Companion'));
    await tester.tap(find.byTooltip('Add Companion'));
    await tester.pumpAndSettle();
    expect(find.text('Import creatures'), findsOneWidget);
    expect(find.text('Goblin'), findsOneWidget);
    expect(find.text('2 versions'), findsOneWidget);
    expect(find.text('Red Dragon'), findsOneWidget);
    await tester.tap(_rowCheckbox(_keyFor(goblin2024)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('wiki-picker-confirm')));
    await tester.pumpAndSettle();
    expect(manager.addedCreatures.map((c) => c.name), ['Goblin']);
    expect(find.text('1 Monster added'), findsOneWidget);

    // Session host picker is independent from character companions.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final server = _RecordingServer();
    await tester.pumpWidget(
      _app(
        HostPage(
          server: server,
          sessionName: 'Test Session',
          wikiParser: parser,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Monster/NPC'));
    await tester.pumpAndSettle();
    expect(find.text('Import creatures'), findsOneWidget);
    expect(find.text('Challenge Rating'), findsOneWidget);
    await tester.tap(find.text('Type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('dragon').last);
    await tester.pumpAndSettle();
    expect(find.text('Red Dragon'), findsOneWidget);
    expect(find.text('Goblin'), findsNothing);
    await tester.tap(_rowCheckbox(_keyFor(dragon)));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('wiki-picker-confirm')));
    await tester.pumpAndSettle();
    expect(server.addedMonsters, hasLength(1));
    expect(server.addedMonsters.single['name'], 'Red Dragon');
    expect(manager.addedCreatures, hasLength(1));
    expect(find.text('1 Monster added'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile feat import flow remains single-select new-wiki flow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final parser = _PickerParser();
    List<dynamic>? importResult;

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  importResult = await Navigator.of(context)
                      .push<List<dynamic>>(
                        MaterialPageRoute(
                          builder: (_) =>
                              WikiPage(wikiParser: parser, importFeat: true),
                        ),
                      );
                },
                child: const Text('Open import'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open import'));
    await tester.pumpAndSettle();
    expect(find.text('Compendium'), findsOneWidget);
    expect(find.text('Spells'), findsNothing);
    expect(find.text('Items'), findsNothing);
    await tester.tap(find.text('Classes'));
    await tester.pumpAndSettle();
    expect(find.text('Wizard'), findsOneWidget);
    expect(find.text('2 versions'), findsOneWidget);
    await tester.tap(find.text("Player's Handbook (2024)").first);
    await tester.pumpAndSettle();
    // importFeat keeps feature checkboxes and Done in app bar.
    await tester.tap(find.text('Level 3'));
    await tester.pumpAndSettle();
    expect(find.byType(Checkbox), findsWidgets);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();
    expect(importResult, isA<List<dynamic>>());
    final result = importResult as List<dynamic>;
    expect(result.single, isA<FeatureData>());
    expect((result.single as FeatureData).name, 'Spellcasting');
    expect(tester.takeException(), isNull);
  });

  test('localized picker strings exist in English and German', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final de = lookupAppLocalizations(const Locale('de'));
    expect(en.wikiNewSpell, 'New Spell');
    expect(de.wikiNewSpell, 'Neuer Zauber');
    expect(en.wikiImportSpellsFromWiki, 'Import Spells from Wiki');
    expect(de.wikiImportSpellsFromWiki, 'Zauber aus Wiki importieren');
    expect(en.wikiImportWeaponsFromWiki, 'Import Weapons from Wiki');
    expect(de.wikiImportWeaponsFromWiki, 'Waffen aus Wiki importieren');
    expect(en.wikiImportItemsFromWiki, 'Import Items from Wiki');
    expect(de.wikiImportItemsFromWiki, 'Gegenstände aus Wiki importieren');
    expect(en.wikiNewItem, 'New Item');
    expect(de.wikiNewItem, 'Neuer Gegenstand');
    expect(en.wikiSelect, 'Select');
    expect(de.wikiSelect, 'Auswählen');
    expect(en.wikiSelected, 'Selected');
    expect(de.wikiSelected, 'Ausgewählt');
    expect(en.wikiOtherVersions, 'Other versions');
    expect(de.wikiOtherVersions, 'Andere Versionen');
    expect(en.wikiImportedCount('2', en.weapons), '2 Weapons imported');
    expect(de.wikiImportedCount('2', de.weapons), '2 Waffen importiert');
    expect(en.wikiCreatorSpellContext('Wizard', '2'), contains('Wizard'));
    expect(de.wikiCreatorSpellContext('Wizard', '2'), contains('Wizard'));
    expect(en.wikiVersatile, 'Versatile');
    expect(de.wikiVersatile, 'Vielseitig');
    expect(en.wikiWeaponType, 'Weapon type');
    expect(de.wikiWeaponType, 'Waffentyp');
  });
}

ItemData legacyItem() =>
    ItemData(name: 'Legacy Mace', type: '', weight: '4', value: '5', text: '');
