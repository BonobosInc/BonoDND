import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/character_notes_view.dart';
import 'package:dnd/views/character_profile_view.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/views/spell_view.dart';
import 'package:dnd/views/weapon_view.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ShotParser extends WikiParser {
  final List<ItemData> shotItems;

  _ShotParser({this.shotItems = const []});

  @override
  Future<List<ItemData>> get items async => shotItems;
}

class _ShotManager extends ProfileManager {
  final List<Map<String, dynamic>> weapons;
  final List<Map<String, dynamic>> spells;
  final List<Map<String, dynamic>> items;
  final List<CharacterNote> notes;

  _ShotManager({
    this.weapons = const [],
    this.spells = const [],
    this.items = const [],
    this.notes = const [],
  });

  static const List<Map<String, dynamic>> _itemTypes = [
    {'ID': 1, 'type_name': 'Sonstige', 'is_default': 1},
    {'ID': 2, 'type_name': 'Ausrüstung', 'is_default': 1},
    {'ID': 3, 'type_name': 'Gegenstände', 'is_default': 1},
    {'ID': 4, 'type_name': 'Quest Items', 'is_default': 0},
  ];

  @override
  bool get isReadOnly => false;

  @override
  Future<List<Map<String, dynamic>>> getStats() async => [
    {
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statCON: 14,
      Defines.statINT: 18,
      Defines.statWIS: 12,
      Defines.statCHA: 10,
      Defines.statProficiencyBonus: 3,
      Defines.statLevel: 5,
      Defines.statSpellAttackBonus: 7,
      Defines.statSpellSaveDC: 15,
      Defines.statAttunmentCount: 2,
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [
    {
      Defines.infoName: 'Aria',
      Defines.infoSpellcastingClass: 'Wizard',
      Defines.infoSpellcastingAbility: 'INT',
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> getProficiencies() async => [];

  @override
  Future<List<Map<String, dynamic>>> getWeapons() async => List.of(weapons);

  @override
  Future<List<CharacterNote>> getNotes() async => List.of(notes);

  @override
  Future<List<Map<String, dynamic>>> getAllSpells() async => List.of(spells);

  @override
  Future<Map<String, dynamic>> getSpell(dynamic uuid) async {
    final row = spells.firstWhere(
      (spell) => spell['ID'] == uuid,
      orElse: () => const {},
    );
    return row;
  }

  @override
  Future<List<Map<String, dynamic>>> getSpellSlots() async => [
    {'spellslot': Defines.slotOne, 'total': 4, 'spent': 1},
    {'spellslot': Defines.slotTwo, 'total': 3, 'spent': 0},
    {'spellslot': Defines.slotThree, 'total': 2, 'spent': 1},
  ];

  @override
  Future<List<Map<String, dynamic>>> getItems() async => List.of(items);

  @override
  Future<List<Map<String, dynamic>>> getItemTypes() async =>
      List.of(_itemTypes);

  @override
  Future<List<Map<String, dynamic>>> getBagItems() async => [
    {
      Defines.bagPlatin: 2,
      Defines.bagGold: 128,
      Defines.bagElectrum: 0,
      Defines.bagSilver: 20,
      Defines.bagCopper: 15,
    },
  ];

  @override
  Future<void> updateStats({
    required String field,
    required dynamic value,
  }) async {}

  @override
  Future<void> updateProfileInfo({
    required String field,
    required dynamic value,
  }) async {}

  @override
  Future<void> updateBag({
    required String field,
    required dynamic value,
  }) async {}

  @override
  Future<void> updateSpellSlots({
    required String spellslot,
    int? total,
    int? spent,
  }) async {}

  @override
  Future<void> addItemType({required String typeName}) async {}

  @override
  Future<void> removeItemType(dynamic typeId) async {}
}

final _weapons = [
  {
    'ID': 1,
    Defines.weaponName: 'Longsword',
    Defines.weaponDamage: '1d8',
    Defines.weaponDamageType: 'Slashing',
    Defines.weaponBonus: '+5',
    Defines.weaponReach: '5 ft',
    Defines.weaponAttr: 'STR',
    Defines.weaponWeight: '3',
    Defines.weaponValue: '15',
    Defines.weaponProperties: 'Versatile',
    Defines.weaponDescription: 'Versatile: 1d10\n\nA martial melee weapon favored by knights and sellswords alike.',
    Defines.weaponAttunement: 0,
  },
  {
    'ID': 2,
    Defines.weaponName: 'Flame Tongue +1',
    Defines.weaponDamage: '2d6',
    Defines.weaponDamageType: 'Fire',
    Defines.weaponBonus: '+6',
    Defines.weaponReach: '5 ft',
    Defines.weaponAttr: 'STR',
    Defines.weaponWeight: '3',
    Defines.weaponValue: '5000',
    Defines.weaponProperties: 'Versatile, Special',
    Defines.weaponDescription: 'Flames run along this blade. While the sword is ablaze, it deals an extra 2d6 fire damage to any target it hits.',
    Defines.weaponAttunement: 1,
  },
  {
    'ID': 3,
    Defines.weaponName: 'Longbow of the Hunt',
    Defines.weaponDamage: '1d8',
    Defines.weaponDamageType: 'Piercing',
    Defines.weaponBonus: '+7',
    Defines.weaponReach: '150/600 ft',
    Defines.weaponAttr: 'DEX',
    Defines.weaponWeight: '2',
    Defines.weaponValue: '50',
    Defines.weaponProperties: 'Ammunition, Two-Handed',
    Defines.weaponDescription: 'A tall yew bow carved with faint runes that seem to shimmer in moonlight.',
    Defines.weaponAttunement: 0,
  },
  {
    'ID': 4,
    Defines.weaponName: 'Dagger of Venom',
    Defines.weaponDamage: '1d4',
    Defines.weaponDamageType: 'Poison',
    Defines.weaponBonus: '+5',
    Defines.weaponReach: '20/60 ft',
    Defines.weaponAttr: 'DEX',
    Defines.weaponWeight: '1',
    Defines.weaponValue: '500',
    Defines.weaponProperties: 'Finesse, Light, Thrown',
    Defines.weaponDescription:
        'A blackened blade that weeps a single drop of poison when drawn.',
    Defines.weaponAttunement: 1,
  },
  {
    'ID': 5,
    Defines.weaponName: 'Greatsword of the Ancient Dragon Slayer',
    Defines.weaponDamage: '2d6',
    Defines.weaponDamageType: 'Slashing',
    Defines.weaponBonus: '+8',
    Defines.weaponReach: '5 ft',
    Defines.weaponAttr: 'STR',
    Defines.weaponWeight: '6',
    Defines.weaponValue: '1200',
    Defines.weaponProperties: 'Heavy, Two-Handed, Special, Versatile, Reach',
    Defines.weaponDescription: 'Forged from the fang of an elder wyrm, this massive blade hums softly whenever dragons are near.',
    Defines.weaponAttunement: 0,
  },
];

final _spells = [
  {
    'ID': 1,
    'spellname': 'Fireball',
    'status': Defines.spellPrep,
    'level': 3,
    'reach': '150 feet',
    'duration': 'Instantaneous',
    'description': 'A bright streak flashes from your pointing finger to a point you choose within range and then blossoms with a low roar into an explosion of flame.',
  },
  {
    'ID': 2,
    'spellname': 'Magic Missile',
    'status': Defines.spellPrep,
    'level': 1,
    'reach': '120 feet',
    'duration': 'Instantaneous',
    'description': 'You create three glowing darts of magical force. Each dart hits a creature of your choice that you can see within range.',
  },
  {
    'ID': 3,
    'spellname': 'Shield',
    'status': Defines.spellKnown,
    'level': 1,
    'reach': 'Self',
    'duration': '1 round',
    'description':
        'An invisible barrier of magical force appears and protects you.',
  },
  {
    'ID': 4,
    'spellname': 'Detect Magic',
    'status': Defines.spellKnown,
    'level': 1,
    'reach': 'Self',
    'duration': 'Concentration, up to 10 minutes',
    'description': 'For the duration, you sense the presence of magic within 30 feet of you.',
  },
  {
    'ID': 5,
    'spellname': 'Misty Step',
    'status': Defines.spellKnown,
    'level': 2,
    'reach': 'Self',
    'duration': 'Instantaneous',
    'description': 'Briefly surrounded by silvery mist, you teleport up to 30 feet to an unoccupied space you can see.',
  },
  {
    'ID': 6,
    'spellname': 'Counterspell',
    'status': Defines.spellPrep,
    'level': 3,
    'reach': '60 feet',
    'duration': 'Instantaneous',
    'description': 'You attempt to interrupt a creature in the process of casting a spell.',
  },
];

final _items = [
  {
    'ID': 1,
    'itemname': 'Potion of Healing',
    'description': 'A red vial that restores 2d4 + 2 hit points when drunk.',
    'type': 'Sonstige',
    'amount': 3,
    'attunement': 0,
    Defines.itemWeight: '0.5',
    Defines.itemValue: '50',
  },
  {
    'ID': 2,
    'itemname': 'Chain Mail',
    'description': 'Made of interlocking metal rings, this armor is worn under a padded garment.',
    'type': 'Ausrüstung',
    'amount': 1,
    'attunement': 0,
    Defines.itemWeight: '55',
    Defines.itemValue: '75',
  },
  {
    'ID': 3,
    'itemname': 'Cloak of Elvenkind',
    'description': 'While you wear this cloak with its hood up, Wisdom (Perception) checks made to see you have disadvantage.',
    'type': 'Sonstige',
    'amount': 1,
    'attunement': 1,
    Defines.itemWeight: '1',
    Defines.itemValue: '5000',
  },
  {
    'ID': 4,
    'itemname': 'Hemp Rope (50 ft)',
    'description': 'A sturdy coil of braided hemp rope.',
    'type': 'Gegenstände',
    'amount': 1,
    'attunement': 0,
    Defines.itemWeight: '10',
    Defines.itemValue: '1',
  },
  {
    'ID': 5,
    'itemname': "Explorer's Pack",
    'description': 'Includes a backpack, a bedroll, a mess kit, a tinderbox, ten torches, ten days of rations and a waterskin.',
    'type': 'Gegenstände',
    'amount': 1,
    'attunement': 0,
    Defines.itemWeight: '59',
    Defines.itemValue: '10',
  },
  {
    'ID': 6,
    'itemname': 'Quest Journal',
    'description': 'A leather-bound journal filled with notes about the party\'s adventures.',
    'type': 'Quest Items',
    'amount': 1,
    'attunement': 0,
    Defines.itemWeight: '1',
    Defines.itemValue: '5',
  },
];

Widget _shotApp(Widget home, {required bool dark, required Locale locale}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dark ? DndTheme.dark() : DndTheme.light(),
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('de')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child ?? const SizedBox.shrink(),
    ),
    home: home,
  );
}

Future<void> _expandSpellLevels(WidgetTester tester) async {
  for (final level in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) {
    final header = find.byKey(ValueKey('spell-level-header-$level'));
    if (header.evaluate().isEmpty) continue;
    await tester.ensureVisible(header);
    await tester.pumpAndSettle();
    await tester.tap(header);
    await tester.pumpAndSettle();
  }
  final pageScroll = find.byType(SingleChildScrollView);
  if (pageScroll.evaluate().isNotEmpty) {
    await tester.drag(pageScroll.first, const Offset(0, 2000));
    await tester.pumpAndSettle();
  }
}

CharacterRollSnapshot _autoTraySnapshot() {
  return CharacterRollSnapshot(
    stats: const {
      Defines.statLevel: 5,
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statINT: 18,
      Defines.statProficiencyBonus: 3,
      Defines.statSpellSaveDC: 0,
    },
    saves: const {},
    skills: const [],
    info: const {Defines.infoSpellcastingAbility: 'Intelligence'},
    proficiencies: const {},
  );
}

Map<String, dynamic> _autoTrayWeaponRow() {
  return {
    'ID': 501,
    Defines.weaponName: 'Battleaxe +1',
    Defines.weaponAttr: '',
    Defines.weaponReach: '5 ft',
    Defines.weaponBonus: '',
    Defines.weaponDamage: '1d8',
    Defines.weaponDamageType: 'Slashing',
    Defines.weaponDescription: 'A sturdy versatile axe.',
    Defines.weaponAttunement: 0,
    Defines.weaponProperties: 'Versatile',
    'automation': jsonEncode({
      'schema': 1,
      'kind': 'weapon',
      'weaponType': 'M',
      'category': 'martial',
      'dmg1': '1d8',
      'dmg2': '1d10',
      'properties': ['V'],
      'bonusAttack': 1,
      'bonusDamage': 1,
    }),
  };
}

Map<String, dynamic> _autoTraySpellRow() {
  return {
    'ID': 502,
    'spellname': 'Fireball',
    'level': 3,
    'description': 'Each creature must make a Dexterity saving throw. A target takes 8d6 fire damage.',
    'automation': jsonEncode({
      'schema': 1,
      'kind': 'spell',
      'attack': false,
      'saveAbilities': ['dexterity'],
      'primary': {'kind': 'damage', 'formula': '8d6'},
      'upcast': {'increment': '1d6', 'slotStep': 1},
    }),
  };
}

Widget _trayLauncher(Future<void> Function(BuildContext context) open) {
  return Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () => open(context),
          child: const Text('Open tray'),
        ),
      ),
    ),
  );
}

Future<void> _openWeaponTray(WidgetTester tester, InMemoryRollStorage storage) {
  return openWeaponDiceTray(
    tester.element(find.text('Open tray')),
    storage: storage,
    snapshot: _autoTraySnapshot(),
    weaponRow: _autoTrayWeaponRow(),
    weaponName: 'Battleaxe +1',
    characterId: 1,
    characterName: 'Aria',
  );
}

Future<void> _openSpellTray(WidgetTester tester, InMemoryRollStorage storage) {
  return openSpellDiceTray(
    tester.element(find.text('Open tray')),
    storage: storage,
    snapshot: _autoTraySnapshot(),
    spellRow: _autoTraySpellRow(),
    spellName: 'Fireball',
    characterId: 1,
    characterName: 'Aria',
  );
}

Future<void> _tapTray(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollTrayToTop(WidgetTester tester) async {
  final scrollables = find.byType(SingleChildScrollView);
  if (scrollables.evaluate().isEmpty) return;
  await tester.drag(scrollables.last, const Offset(0, 3000));
  await tester.pumpAndSettle();
}

Future<void> _capture(
  WidgetTester tester, {
  required String filename,
  required Size size,
  required Widget page,
  required bool dark,
  Locale locale = const Locale('en'),
  Future<void> Function(WidgetTester tester)? beforeCapture,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  await tester.binding.setSurfaceSize(size);
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: SizedBox.fromSize(
        size: size,
        child: _shotApp(page, dark: dark, locale: locale),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (beforeCapture != null) {
    await beforeCapture(tester);
    await tester.pumpAndSettle();
  }
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('temp/character_tabs_redesign_audit/screenshots');
    await dir.create(recursive: true);
    await File('${dir.path}/$filename').writeAsBytes(
      data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    image.dispose();
  });
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await tester.binding.setSurfaceSize(null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> loadFamily(String family, List<String> assets) async {
      final loader = FontLoader(family);
      for (final asset in assets) {
        loader.addFont(rootBundle.load(asset));
      }
      await loader.load();
    }

    await loadFamily('Cinzel', [
      'assets/fonts/Cinzel-Regular.ttf',
      'assets/fonts/Cinzel-SemiBold.ttf',
      'assets/fonts/Cinzel-Bold.ttf',
    ]);
    await loadFamily('Inter', [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
    ]);
    try {
      await loadFamily('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
    } catch (_) {}
  });

  testWidgets('weapons screenshots', (tester) async {
    final manager = _ShotManager(weapons: _weapons);
    final parser = _ShotParser();
    final page = WeaponPage(profileManager: manager, wikiParser: parser);

    await _capture(
      tester,
      filename: '01_weapons_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
    );
    await _capture(
      tester,
      filename: '02_weapons_wide_dark.png',
      size: const Size(1280, 860),
      page: page,
      dark: true,
    );
    await _capture(
      tester,
      filename: '03_weapons_compact_light_de.png',
      size: const Size(432, 960),
      page: page,
      dark: false,
      locale: const Locale('de'),
    );
    await _capture(
      tester,
      filename: '04_weapon_details_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await tester.tap(find.text('Flame Tongue +1'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '05_weapon_editor_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await tester.tap(find.text('Add Weapon'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('New Weapon'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '06_weapons_empty_compact_dark.png',
      size: const Size(432, 900),
      page: WeaponPage(profileManager: _ShotManager(), wikiParser: parser),
      dark: true,
    );
  });

  testWidgets('spells screenshots', (tester) async {
    final manager = _ShotManager(spells: _spells);
    final parser = _ShotParser();
    final page = SpellManagementPage(
      profileManager: manager,
      wikiParser: parser,
    );

    await _capture(
      tester,
      filename: '07a_spells_collapsed_compact_dark.png',
      size: const Size(432, 900),
      page: page,
      dark: true,
    );
    await _capture(
      tester,
      filename: '07_spells_compact_dark.png',
      size: const Size(432, 1100),
      page: page,
      dark: true,
      beforeCapture: _expandSpellLevels,
    );
    await _capture(
      tester,
      filename: '08_spells_wide_dark.png',
      size: const Size(1280, 900),
      page: page,
      dark: true,
      beforeCapture: _expandSpellLevels,
    );
    await _capture(
      tester,
      filename: '09_spells_compact_light_de.png',
      size: const Size(432, 1100),
      page: page,
      dark: false,
      locale: const Locale('de'),
      beforeCapture: _expandSpellLevels,
    );
    await _capture(
      tester,
      filename: '10_spell_details_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await _expandSpellLevels(tester);
        await tester.ensureVisible(find.text('Fireball'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fireball'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '11_spell_editor_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await tester.ensureVisible(find.text('Add Spell'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add Spell'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('New Spell'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '12_spells_empty_compact_dark.png',
      size: const Size(432, 900),
      page: SpellManagementPage(
        profileManager: _ShotManager(),
        wikiParser: parser,
      ),
      dark: true,
    );
  });

  testWidgets('equipment screenshots', (tester) async {
    final manager = _ShotManager(items: _items);
    final parser = _ShotParser();
    final page = BagPage(profileManager: manager, wikiParser: parser);

    await _capture(
      tester,
      filename: '13_equipment_compact_dark.png',
      size: const Size(432, 1200),
      page: page,
      dark: true,
    );
    await _capture(
      tester,
      filename: '14_equipment_wide_dark.png',
      size: const Size(1280, 900),
      page: page,
      dark: true,
    );
    await _capture(
      tester,
      filename: '15_equipment_compact_light_de.png',
      size: const Size(432, 1200),
      page: page,
      dark: false,
      locale: const Locale('de'),
    );
    await _capture(
      tester,
      filename: '16_item_details_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await tester.ensureVisible(find.text('Cloak of Elvenkind'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cloak of Elvenkind'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '17_item_editor_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await tester.ensureVisible(find.text('Add Item'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add Item'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('New Item'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '18_item_types_compact_dark.png',
      size: const Size(432, 960),
      page: page,
      dark: true,
      beforeCapture: (tester) async {
        await tester.tap(find.byTooltip('Manage Item Types'));
        await tester.pumpAndSettle();
      },
    );
    await _capture(
      tester,
      filename: '19_equipment_empty_compact_dark.png',
      size: const Size(432, 900),
      page: BagPage(profileManager: _ShotManager(), wikiParser: parser),
      dark: true,
    );
  });

  testWidgets('notes, profile and grouped picker screenshots', (tester) async {
    final notes = [
      CharacterNote(
        id: 1,
        charId: 1,
        title: 'Session 12 — The Sunken Vault',
        content: 'Met the ferryman at dusk. He asked for a silver coin and a secret.',
        category: NoteCategories.session,
        pinned: true,
        createdAt: DateTime.utc(2026, 2, 1),
        updatedAt: DateTime.utc(2026, 2, 2),
      ),
      CharacterNote(
        id: 2,
        charId: 1,
        title: 'Quest: Find the Missing Cartographer',
        content: 'Last seen near the old watchtower east of the river.',
        category: NoteCategories.quest,
        createdAt: DateTime.utc(2026, 1, 20),
        updatedAt: DateTime.utc(2026, 1, 28),
      ),
      CharacterNote(
        id: 3,
        charId: 1,
        title: 'Innkeeper Marta',
        content: 'Knows something about the smugglers under the docks.',
        category: NoteCategories.npc,
        createdAt: DateTime.utc(2026, 1, 15),
        updatedAt: DateTime.utc(2026, 1, 15),
      ),
    ];
    final manager = _ShotManager(notes: notes);
    final parser = _ShotParser();
    await _capture(
      tester,
      filename: '20_notes_compact_dark.png',
      size: const Size(432, 900),
      page: CharacterNotesPage(profileManager: manager),
      dark: true,
    );
    await _capture(
      tester,
      filename: '21_notes_wide_dark.png',
      size: const Size(1280, 850),
      page: CharacterNotesPage(profileManager: manager),
      dark: true,
    );
    await _capture(
      tester,
      filename: '22_profile_compact_light_de.png',
      size: const Size(432, 900),
      page: CharacterProfilePage(profileManager: manager, wikiParser: parser),
      dark: false,
      locale: const Locale('de'),
    );

    const dmg2014 = WikiEntryMeta(
      source: 'DMG',
      sourceName: "Dungeon Master's Guide (2014)",
      edition: '2014',
      page: '268',
      origin: 'imported',
    );
    const xdmg2024 = WikiEntryMeta(
      source: 'XDMG',
      sourceName: "Dungeon Master's Guide (2024)",
      edition: '2024',
      page: '73',
      origin: 'imported',
    );
    final pickerParser = _ShotParser(
      shotItems: [
        ItemData(
          name: 'Antimatter Rifle',
          type: 'R',
          weight: '10',
          value: '',
          dmg1: '6d8',
          dmgType: 'N',
          property: 'R,AF|DMG,RLD,2H',
          text: 'Ammunition, reload and two-handed.',
          id: 80,
          meta: dmg2014,
        ),
        ItemData(
          name: 'Antimatter Rifle',
          type: 'R',
          weight: '10',
          value: '',
          dmg1: '6d8',
          dmgType: 'N',
          property: 'R,AF|XDMG,RLD|XDMG,2H|XPHB',
          text: 'Ammunition, reload and two-handed.',
          id: 81,
          meta: xdmg2024,
        ),
        ItemData(
          name: 'Dagger',
          type: 'M',
          weight: '1',
          value: '2',
          dmg1: '1d4',
          dmgType: 'P',
          property: 'M,F|XPHB,L|XPHB,T|XPHB',
          text: 'A light thrown weapon.',
          id: 82,
          meta: xdmg2024,
        ),
      ],
    );
    await _capture(
      tester,
      filename: '23_weapon_picker_grouped_compact.png',
      size: const Size(432, 900),
      page: WeaponPage(
        profileManager: _ShotManager(),
        wikiParser: pickerParser,
      ),
      dark: true,
      beforeCapture: (tester) async {
        await tester.tap(find.text('Add Weapon'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Import Weapons from Wiki'));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('automatic weapon and spell tray screenshots', (tester) async {
    final weaponStorage = InMemoryRollStorage();
    await _capture(
      tester,
      filename: '24_weapon_auto_compact_dark.png',
      size: const Size(432, 950),
      page: _trayLauncher((context) => _openWeaponTray(tester, weaponStorage)),
      dark: true,
      beforeCapture: (tester) => _tapTray(tester, find.text('Open tray')),
    );
    await _capture(
      tester,
      filename: '25_weapon_auto_expanded_dark.png',
      size: const Size(432, 1100),
      page: _trayLauncher(
        (context) => _openWeaponTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      beforeCapture: (tester) async {
        await _tapTray(tester, find.text('Open tray'));
        await _tapTray(tester, find.text('Roll setup'));
      },
    );
    await _capture(
      tester,
      filename: '26_weapon_saved_override_dark.png',
      size: const Size(432, 1150),
      page: _trayLauncher(
        (context) => _openWeaponTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      beforeCapture: (tester) async {
        await _tapTray(tester, find.text('Open tray'));
        await _tapTray(tester, find.text('Roll setup'));
        await _tapTray(tester, find.byKey(const ValueKey('rollSetupSave')));
        await _scrollTrayToTop(tester);
      },
    );
    await _capture(
      tester,
      filename: '27_weapon_reset_auto_dark.png',
      size: const Size(432, 1100),
      page: _trayLauncher(
        (context) => _openWeaponTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      beforeCapture: (tester) async {
        await _tapTray(tester, find.text('Open tray'));
        await _tapTray(tester, find.text('Roll setup'));
        await _tapTray(tester, find.byKey(const ValueKey('rollSetupSave')));
        await _tapTray(
          tester,
          find.byKey(const ValueKey('rollSetupResetAutomatic')),
        );
        await _scrollTrayToTop(tester);
      },
    );
    await _capture(
      tester,
      filename: '28_spell_auto_compact_dark.png',
      size: const Size(432, 1000),
      page: _trayLauncher(
        (context) => _openSpellTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      beforeCapture: (tester) => _tapTray(tester, find.text('Open tray')),
    );
    await _capture(
      tester,
      filename: '29_spell_upcast_expanded_dark.png',
      size: const Size(432, 1200),
      page: _trayLauncher(
        (context) => _openSpellTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      beforeCapture: (tester) async {
        await _tapTray(tester, find.text('Open tray'));
        await tester.tap(find.byKey(const ValueKey('roll-spell-cast-level')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Level 5').last);
        await tester.pumpAndSettle();
        await _tapTray(tester, find.text('Roll setup'));
      },
    );
    await _capture(
      tester,
      filename: '30_spell_saved_override_dark.png',
      size: const Size(432, 1150),
      page: _trayLauncher(
        (context) => _openSpellTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      beforeCapture: (tester) async {
        await _tapTray(tester, find.text('Open tray'));
        await _tapTray(tester, find.text('Roll setup'));
        await _tapTray(tester, find.byKey(const ValueKey('rollSetupSave')));
        await _scrollTrayToTop(tester);
      },
    );
    await _capture(
      tester,
      filename: '31_weapon_auto_compact_light_de.png',
      size: const Size(432, 950),
      page: _trayLauncher(
        (context) => _openWeaponTray(tester, InMemoryRollStorage()),
      ),
      dark: false,
      locale: const Locale('de'),
      beforeCapture: (tester) => _tapTray(tester, find.text('Open tray')),
    );
    await _capture(
      tester,
      filename: '32_spell_auto_compact_dark_de.png',
      size: const Size(432, 1000),
      page: _trayLauncher(
        (context) => _openSpellTray(tester, InMemoryRollStorage()),
      ),
      dark: true,
      locale: const Locale('de'),
      beforeCapture: (tester) => _tapTray(tester, find.text('Open tray')),
    );
  });
}
