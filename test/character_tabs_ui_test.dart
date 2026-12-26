import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/dice/dice_tray.dart';
import 'package:dnd/views/spell_view.dart';
import 'package:dnd/views/weapon_view.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';
import 'package:dnd/widgets/dnd_components.dart';

class _UiParser extends WikiParser {
  @override
  Future<List<ItemData>> get items async => [];
}

class _UiManager extends ProfileManager {
  _UiManager({this.readOnly = false});

  final bool readOnly;
  final List<Map<String, dynamic>> weaponRows = [];
  final List<Map<String, dynamic>> spellRows = [];
  final List<Map<String, dynamic>> itemRows = [];
  final List<Map<String, dynamic>> itemTypeRows = [
    {'ID': 1, 'type_name': 'Sonstige', 'is_default': 1},
    {'ID': 2, 'type_name': 'Ausrüstung', 'is_default': 1},
    {'ID': 3, 'type_name': 'Gegenstände', 'is_default': 1},
  ];
  final List<Map<String, dynamic>> slotRows = [];
  final Map<String, dynamic> bag = {
    Defines.bagPlatin: 2,
    Defines.bagGold: 128,
    Defines.bagElectrum: 0,
    Defines.bagSilver: 20,
    Defines.bagCopper: 15,
  };
  final Map<String, dynamic> stats = {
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
    Defines.statAttunmentCount: 0,
  };
  final Map<String, dynamic> info = {
    Defines.infoName: 'Aria',
    Defines.infoSpellcastingClass: 'Wizard',
    Defines.infoSpellcastingAbility: 'INT',
  };

  int _nextId = 100;
  final InMemoryRollStorage _rolls = InMemoryRollStorage();

  @override
  Future<void> saveRollResult(DiceRollResult result) =>
      _rolls.saveRollResult(result);

  @override
  Future<List<DiceRollResult>> loadRollResults({
    int? characterId,
    String? sessionId,
    int limit = 200,
    int offset = 0,
  }) => _rolls.loadRollResults(
    characterId: characterId,
    sessionId: sessionId,
    limit: limit,
    offset: offset,
  );

  @override
  Future<int> countRollResults({int? characterId, String? sessionId}) =>
      _rolls.countRollResults(characterId: characterId, sessionId: sessionId);

  @override
  Future<void> clearRollResults({
    int? characterId,
    String? sessionId,
    bool all = false,
  }) => _rolls.clearRollResults(
    characterId: characterId,
    sessionId: sessionId,
    all: all,
  );

  @override
  Future<Map<String, dynamic>?> loadRollSetup(
    RollSetupKind kind,
    int sourceId,
  ) => _rolls.loadRollSetup(kind, sourceId);

  @override
  Future<void> saveRollSetup(
    RollSetupKind kind,
    int sourceId,
    Map<String, dynamic> config,
  ) => _rolls.saveRollSetup(kind, sourceId, config);

  @override
  Future<void> deleteRollSetup(RollSetupKind kind, int sourceId) =>
      _rolls.deleteRollSetup(kind, sourceId);

  int seedWeapon({
    required String name,
    String damage = '1d8',
    String damageType = 'Slashing',
    String bonus = '+5',
    String reach = '5 ft',
    String attribute = 'STR',
    String description = 'A well-balanced weapon.',
    int attunement = 0,
    String weight = '3',
    String value = '15',
    String properties = 'Versatile',
  }) {
    final id = _nextId++;
    weaponRows.add({
      'ID': id,
      Defines.weaponName: name,
      Defines.weaponAttr: attribute,
      Defines.weaponReach: reach,
      Defines.weaponBonus: bonus,
      Defines.weaponDamage: damage,
      Defines.weaponDamageType: damageType,
      Defines.weaponDescription: description,
      Defines.weaponAttunement: attunement,
      Defines.weaponWeight: weight,
      Defines.weaponValue: value,
      Defines.weaponProperties: properties,
    });
    return id;
  }

  int seedSpell({
    required String name,
    String status = Defines.spellPrep,
    int level = 1,
    String description = 'A useful spell.',
    String reach = '60 feet',
    String duration = 'Instantaneous',
  }) {
    final id = _nextId++;
    spellRows.add({
      'ID': id,
      'spellname': name,
      'status': status,
      'level': level,
      'description': description,
      'reach': reach,
      'duration': duration,
    });
    return id;
  }

  int seedItem({
    required String name,
    String description = 'A useful item.',
    String type = 'Sonstige',
    int amount = 1,
    int attunement = 0,
    String weight = '1',
    String value = '5',
  }) {
    final id = _nextId++;
    itemRows.add({
      'ID': id,
      'itemname': name,
      'description': description,
      'type': type,
      'amount': amount,
      'attunement': attunement,
      Defines.itemWeight: weight,
      Defines.itemValue: value,
    });
    return id;
  }

  void seedSlots() {
    slotRows
      ..clear()
      ..addAll([
        {'spellslot': Defines.slotOne, 'total': 4, 'spent': 1},
        {'spellslot': Defines.slotTwo, 'total': 3, 'spent': 0},
      ]);
  }

  @override
  bool get isReadOnly => readOnly;

  @override
  Future<void> closeDB() async {}

  @override
  Future<List<Map<String, dynamic>>> getStats() async => [Map.of(stats)];

  @override
  Future<List<Map<String, dynamic>>> getProfileInfo() async => [Map.of(info)];

  @override
  Future<List<Map<String, dynamic>>> getSavingThrows() async => [];
  @override
  Future<List<Map<String, dynamic>>> getSkills() async => [];
  @override
  Future<List<Map<String, dynamic>>> getProficiencies() async => [];
  @override
  Future<List<Map<String, dynamic>>> getTracker() async => [];
  @override
  Future<List<Map<String, dynamic>>> getConditions() async => [];
  @override
  Future<List<Creature>> getCreatures() async => [];

  @override
  Future<List<Map<String, dynamic>>> getWeapons() async =>
      weaponRows.map((row) => Map<String, dynamic>.of(row)).toList();

  @override
  Future<List<Map<String, dynamic>>> getAllSpells() async =>
      spellRows.map((row) => Map<String, dynamic>.of(row)).toList();

  @override
  Future<Map<String, dynamic>> getSpell(dynamic uuid) async {
    final row = spellRows.firstWhere(
      (row) => row['ID'] == uuid,
      orElse: () => const <String, dynamic>{},
    );
    return Map<String, dynamic>.of(row);
  }

  @override
  Future<List<Map<String, dynamic>>> getSpellSlots() async =>
      slotRows.map((row) => Map<String, dynamic>.of(row)).toList();

  @override
  Future<List<Map<String, dynamic>>> getItems() async =>
      itemRows.map((row) => Map<String, dynamic>.of(row)).toList();

  @override
  Future<List<Map<String, dynamic>>> getItemTypes() async =>
      itemTypeRows.map((row) => Map<String, dynamic>.of(row)).toList();

  @override
  Future<List<Map<String, dynamic>>> getBagItems() async => [Map.of(bag)];

  @override
  Future<void> updateStats({
    required String field,
    required dynamic value,
  }) async {
    stats[field] = value;
  }

  @override
  Future<void> updateProfileInfo({
    required String field,
    required dynamic value,
  }) async {
    info[field] = value;
  }

  @override
  Future<void> updateBag({
    required String field,
    required dynamic value,
  }) async {
    bag[field] = value;
  }

  @override
  Future<void> updateSpellSlots({
    required String spellslot,
    int? total,
    int? spent,
  }) async {
    final index = slotRows.indexWhere((row) => row['spellslot'] == spellslot);
    if (index < 0) {
      slotRows.add({
        'spellslot': spellslot,
        'total': total ?? 0,
        'spent': spent ?? 0,
      });
      return;
    }
    slotRows[index] = {
      ...slotRows[index],
      'total': total ?? slotRows[index]['total'],
      'spent': spent ?? slotRows[index]['spent'],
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
    weaponRows.add({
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
    final index = weaponRows.indexWhere((row) => row['ID'] == uuid);
    if (index < 0) return;
    weaponRows[index] = {
      ...weaponRows[index],
      Defines.weaponName: weapon ?? weaponRows[index][Defines.weaponName],
      Defines.weaponAttr: attribute ?? weaponRows[index][Defines.weaponAttr],
      Defines.weaponReach: reach ?? weaponRows[index][Defines.weaponReach],
      Defines.weaponBonus: bonus ?? weaponRows[index][Defines.weaponBonus],
      Defines.weaponDamage: damage ?? weaponRows[index][Defines.weaponDamage],
      Defines.weaponDamageType:
          damagetype ?? weaponRows[index][Defines.weaponDamageType],
      Defines.weaponDescription:
          description ?? weaponRows[index][Defines.weaponDescription],
      Defines.weaponAttunement:
          attunement ?? weaponRows[index][Defines.weaponAttunement],
      Defines.weaponWeight: weight ?? weaponRows[index][Defines.weaponWeight],
      Defines.weaponValue: value ?? weaponRows[index][Defines.weaponValue],
      Defines.weaponProperties:
          properties ?? weaponRows[index][Defines.weaponProperties],
    };
  }

  @override
  Future<void> removeweapon(dynamic uuid) async {
    weaponRows.removeWhere((row) => row['ID'] == uuid);
  }

  @override
  Future<void> addSpell({
    required String spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  }) async {
    spellRows.add({
      'ID': _nextId++,
      'spellname': spellName,
      'status': status ?? Defines.spellKnown,
      'level': level ?? 0,
      'description': description ?? '',
      'reach': reach ?? '',
      'duration': duration ?? '',
    });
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
    final index = spellRows.indexWhere((row) => row['ID'] == uuid);
    if (index < 0) return;
    spellRows[index] = {
      ...spellRows[index],
      'spellname': spellName ?? spellRows[index]['spellname'],
      'status': status ?? spellRows[index]['status'],
      'level': level ?? spellRows[index]['level'],
      'description': description ?? spellRows[index]['description'],
      'reach': reach ?? spellRows[index]['reach'],
      'duration': duration ?? spellRows[index]['duration'],
    };
  }

  @override
  Future<void> removeSpell(dynamic uuid) async {
    spellRows.removeWhere((row) => row['ID'] == uuid);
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
    itemRows.add({
      'ID': _nextId++,
      'itemname': itemname,
      'description': description ?? '',
      'type': type ?? 'Sonstige',
      'amount': amount ?? 1,
      'attunement': attunement ?? 0,
      Defines.itemWeight: weight ?? '',
      Defines.itemValue: value ?? '',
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
    final index = itemRows.indexWhere((row) => row['ID'] == uuid);
    if (index < 0) return;
    itemRows[index] = {
      ...itemRows[index],
      'itemname': itemname ?? itemRows[index]['itemname'],
      'description': description ?? itemRows[index]['description'],
      'type': type ?? itemRows[index]['type'],
      'amount': amount ?? itemRows[index]['amount'],
      'attunement': attunement ?? itemRows[index]['attunement'],
      Defines.itemWeight: weight ?? itemRows[index][Defines.itemWeight],
      Defines.itemValue: value ?? itemRows[index][Defines.itemValue],
    };
  }

  @override
  Future<void> removeItem(dynamic uuid) async {
    itemRows.removeWhere((row) => row['ID'] == uuid);
  }

  @override
  Future<void> addItemType({required String typeName}) async {
    itemTypeRows.add({'ID': _nextId++, 'type_name': typeName, 'is_default': 0});
  }

  @override
  Future<void> removeItemType(dynamic typeId) async {
    itemTypeRows.removeWhere((row) => row['ID'] == typeId);
  }
}

Widget _testApp(
  Widget home, {
  Locale locale = const Locale('en'),
  bool dark = true,
}) {
  return MaterialApp(
    locale: locale,
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

Finder _fieldIn(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

Finder _cardMenu(String title) => find.descendant(
  of: find.ancestor(
    of: find.text(title),
    matching: find.byType(DndCollectionCard),
  ),
  matching: find.byTooltip('More actions'),
);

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

Future<void> _enter(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

Future<void> _dismissSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appUnits.value = UnitSystem.imperial;
  });
  tearDown(() {
    appUnits.value = UnitSystem.imperial;
  });

  group('Weapons page redesign', () {
    testWidgets('adds, edits and deletes a weapon with new detail fields', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      final parser = _UiParser();
      await tester.pumpWidget(
        _testApp(WeaponPage(profileManager: manager, wikiParser: parser)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('No weapons yet. Add a weapon to your arsenal.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Add Weapon'));
      await tester.pumpAndSettle();
      expect(find.text('New Weapon'), findsOneWidget);
      expect(find.text('Import Weapons from Wiki'), findsOneWidget);
      await tester.tap(find.text('New Weapon'));
      await tester.pumpAndSettle();
      expect(find.text('Add Weapon'), findsWidgets);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a weapon name'), findsOneWidget);
      expect(manager.weaponRows, isEmpty);

      await _enter(tester, _fieldIn('weapon-name-field'), 'Rapier');
      await _enter(tester, _fieldIn('weapon-damage-field'), '1d8');
      await _enter(tester, _fieldIn('weapon-damage-type-field'), 'Piercing');
      await _enter(tester, _fieldIn('weapon-attack-bonus-field'), '+5');
      await _enter(tester, _fieldIn('weapon-reach-field'), '5 ft');
      await _enter(tester, _fieldIn('weapon-attribute-field'), 'DEX');
      await _enter(tester, _fieldIn('weapon-weight-field'), '2');
      await _enter(tester, _fieldIn('weapon-value-field'), '25');
      await _enter(
        tester,
        _fieldIn('weapon-description-field'),
        'A slender blade.',
      );

      final finesse = find.descendant(
        of: find.byKey(const ValueKey('weapon-properties-editor')),
        matching: find.text('Finesse'),
      );
      await tester.ensureVisible(finesse);
      await tester.pumpAndSettle();
      await tester.tap(finesse);
      await tester.pumpAndSettle();

      final propertyInput = find.descendant(
        of: find.byKey(const ValueKey('weapon-properties-editor')),
        matching: find.byType(TextField),
      );
      await _enter(tester, propertyInput, 'Custom Edge');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Custom Edge'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
      expect(manager.weaponRows, hasLength(1));
      final added = manager.weaponRows.single;
      expect(added[Defines.weaponName], 'Rapier');
      expect(added[Defines.weaponWeight], '2');
      expect(added[Defines.weaponValue], '25');
      expect(added[Defines.weaponProperties], 'Finesse, Custom Edge');
      expect(find.text('Rapier'), findsOneWidget);
      expect(find.text('1d8'), findsOneWidget);
      expect(find.text('Attack Bonus +5'), findsOneWidget);
      expect(find.text('Weight: 2 lb'), findsOneWidget);
      expect(find.text('Value: 25 gp'), findsOneWidget);
      expect(find.text('Custom Edge'), findsOneWidget);
      expect(find.text('A slender blade.'), findsNothing);
      await _dismissSnackBars(tester);

      // Card tap opens details; edit opens the shared editor prefilled.
      await tester.tap(find.text('Rapier'));
      await tester.pumpAndSettle();
      expect(find.text('DETAILS'), findsOneWidget);
      expect(find.text('A slender blade.'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Roll'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Weapon'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(_fieldIn('weapon-name-field'))
            .controller
            ?.text,
        'Rapier',
      );
      await _enter(tester, _fieldIn('weapon-weight-field'), '3');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.weaponRows.single[Defines.weaponWeight], '3');
      expect(find.text('Weight: 3 lb'), findsOneWidget);
      await _dismissSnackBars(tester);

      // Overflow delete can be cancelled, then confirmed.
      await tester.tap(_cardMenu('Rapier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Deletion'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(manager.weaponRows, hasLength(1));

      await tester.tap(_cardMenu('Rapier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(manager.weaponRows, isEmpty);
      expect(
        find.text('No weapons yet. Add a weapon to your arsenal.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('searches, adapts to wide layout and handles long content', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedWeapon(name: 'Alpha Sword');
      manager.seedWeapon(name: 'Beta Bow');
      manager.seedWeapon(name: 'Gamma Axe');
      manager.seedWeapon(name: 'Delta Dagger');
      manager.seedWeapon(
        name: 'Greatsword of the Ancient Dragon Slayer',
        properties: 'Heavy, Two-Handed, Special, Versatile, Reach',
        description: 'Forged from the fang of an elder wyrm, this massive blade hums softly whenever dragons are near.',
      );
      await tester.pumpWidget(
        _testApp(WeaponPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 Weapons · 0 attuned'), findsOneWidget);
      final alphaTop = tester.getTopLeft(find.text('Alpha Sword'));
      final betaTop = tester.getTopLeft(find.text('Beta Bow'));
      expect(betaTop.dx, greaterThan(alphaTop.dx));
      expect(betaTop.dy, equals(alphaTop.dy));

      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search weapons...',
      );
      expect(search, findsOneWidget);
      await tester.enterText(search, 'dragon');
      await tester.pump();
      expect(
        find.text('Greatsword of the Ancient Dragon Slayer'),
        findsOneWidget,
      );
      expect(find.text('Alpha Sword'), findsNothing);

      await tester.enterText(search, 'zzz');
      await tester.pump();
      expect(find.text('No results found'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Alpha Sword'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Compact width with many properties does not overflow.
      tester.view.physicalSize = const Size(360, 740);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Alpha Sword'), findsOneWidget);
    });

    testWidgets(
      'normalizes qualified wiki property codes on existing weapons',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final manager = _UiManager();
        manager.seedWeapon(
          name: 'Dagger',
          properties: 'F|XPHB, L|XPHB, T|XPHB',
          description: 'A light blade.',
        );
        await tester.pumpWidget(
          _testApp(
            WeaponPage(profileManager: manager, wikiParser: _UiParser()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Finesse'), findsOneWidget);
        expect(find.text('Light'), findsOneWidget);
        expect(find.text('Thrown'), findsOneWidget);
        expect(find.textContaining('XPHB'), findsNothing);
        await tester.tap(find.text('Dagger'));
        await tester.pumpAndSettle();
        expect(find.text('Finesse'), findsWidgets);
        expect(find.textContaining('XPHB'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('quick roll opens the weapon dice tray', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedWeapon(name: 'Rapier');
      await tester.pumpWidget(
        _testApp(WeaponPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Roll Rapier'));
      await tester.pumpAndSettle();
      expect(find.byType(DiceTrayPanel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('read-only weapons show details without edit or delete', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager(readOnly: true);
      manager.seedWeapon(name: 'Locked Blade', attunement: 1);
      await tester.pumpWidget(
        _testApp(WeaponPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Weapon'), findsNothing);
      expect(find.byTooltip('More actions'), findsNothing);
      await tester.tap(find.text('Locked Blade'));
      await tester.pumpAndSettle();
      expect(find.text('DETAILS'), findsOneWidget);
      expect(find.text('Roll'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      expect(find.text('Close'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Spells page redesign', () {
    testWidgets('lists all spells, filters, searches and toggles status', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedSlots();
      manager.seedSpell(name: 'Fireball', status: Defines.spellPrep, level: 3);
      manager.seedSpell(
        name: 'Magic Missile',
        status: Defines.spellPrep,
        level: 1,
      );
      manager.seedSpell(name: 'Shield', status: Defines.spellKnown, level: 1);
      manager.seedSpell(
        name: 'Detect Magic',
        status: Defines.spellKnown,
        level: 1,
      );
      manager.seedSpell(
        name: 'Misty Step',
        status: Defines.spellKnown,
        level: 2,
      );

      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(profileManager: manager, wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();
      await _expandSpellLevels(tester);

      expect(find.text('5 Spells · 2 prepared'), findsOneWidget);
      expect(find.byTooltip('Edit Spells'), findsNothing);
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Shield'), findsOneWidget);
      expect(find.text('A useful spell.'), findsNothing);
      expect(find.text('Used 1/4'), findsOneWidget);

      final filterChips = find.byWidgetPredicate(
        (widget) => widget is DndFilterChips,
      );
      await tester.ensureVisible(filterChips);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: filterChips, matching: find.text('Prepared')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Magic Missile'), findsOneWidget);
      expect(find.text('Shield'), findsNothing);

      await tester.tap(
        find.descendant(of: filterChips, matching: find.text('Known')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shield'), findsOneWidget);
      expect(find.text('Fireball'), findsNothing);

      await tester.tap(
        find.descendant(of: filterChips, matching: find.text('All')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Shield'), findsOneWidget);

      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search spells...',
      );
      expect(search, findsOneWidget);
      await tester.enterText(search, 'fire');
      await tester.pump();
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Shield'), findsNothing);
      await tester.enterText(search, 'zzz');
      await tester.pump();
      expect(find.text('No results found'), findsOneWidget);
      await tester.ensureVisible(find.text('Clear filters'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('Shield'), findsOneWidget);

      // Toggle a known spell to prepared from the card overflow menu.
      await tester.ensureVisible(_cardMenu('Shield'));
      await tester.pumpAndSettle();
      await tester.tap(_cardMenu('Shield'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as Prepared'));
      await tester.pumpAndSettle();
      expect(
        manager.spellRows.firstWhere(
          (row) => row['spellname'] == 'Shield',
        )['status'],
        Defines.spellPrep,
      );
      expect(find.text('5 Spells · 3 prepared'), findsOneWidget);
      await _dismissSnackBars(tester);

      // Details sheet toggles status and deletes.
      await tester.ensureVisible(find.text('Magic Missile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Magic Missile'));
      await tester.pumpAndSettle();
      expect(find.text('DETAILS'), findsWidgets);
      expect(find.text('A useful spell.'), findsOneWidget);
      expect(find.text('Roll'), findsOneWidget);
      expect(find.text('Mark as Known'), findsOneWidget);
      await tester.tap(find.text('Mark as Known'));
      await tester.pumpAndSettle();
      expect(
        manager.spellRows.firstWhere(
          (row) => row['spellname'] == 'Magic Missile',
        )['status'],
        Defines.spellKnown,
      );
      await _dismissSnackBars(tester);

      await tester.ensureVisible(find.text('Magic Missile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Magic Missile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(
        manager.spellRows.any((row) => row['spellname'] == 'Magic Missile'),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('adds a spell and edits spell slots', (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedSlots();
      manager.seedSpell(name: 'Fireball', status: Defines.spellPrep, level: 3);
      manager.seedSpell(name: 'Shield', status: Defines.spellKnown, level: 1);
      manager.seedSpell(name: 'Alarm', status: Defines.spellKnown, level: 1);
      manager.seedSpell(
        name: 'Misty Step',
        status: Defines.spellKnown,
        level: 2,
      );
      manager.seedSpell(
        name: 'Counterspell',
        status: Defines.spellPrep,
        level: 3,
      );

      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(profileManager: manager, wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mark slot as used').first);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Used 2/4'), findsOneWidget);
      expect(
        manager.slotRows.firstWhere(
          (row) => row['spellslot'] == Defines.slotOne,
        )['spent'],
        2,
      );
      await tester.tap(find.byTooltip('Restore slot').first);
      await tester.pumpAndSettle();
      expect(find.text('Used 1/4'), findsOneWidget);

      await tester.tap(find.text('Manage slots'));
      await tester.pumpAndSettle();
      expect(find.text('Close'), findsOneWidget);
      expect(find.text('Level 9'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a spell name'), findsOneWidget);
      expect(manager.spellRows.length, 5);

      await _enter(tester, _fieldIn('spell-name-field'), 'Light');
      await _enter(tester, _fieldIn('spell-reach-field'), 'Touch');
      await _enter(tester, _fieldIn('spell-duration-field'), '1 hour');
      await _enter(
        tester,
        _fieldIn('spell-description-field'),
        'The object sheds bright light.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.spellRows, hasLength(6));
      final added = manager.spellRows.last;
      expect(added['spellname'], 'Light');
      expect(added['status'], Defines.spellKnown);
      expect(added['level'], 0);
      expect(added['reach'], 'Touch');
      expect(added['duration'], '1 hour');
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('6 Spells · 2 prepared'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('spell levels start collapsed and toggle independently', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedSlots();
      manager.seedSpell(name: 'Fireball', status: Defines.spellPrep, level: 3);
      manager.seedSpell(name: 'Shield', status: Defines.spellKnown, level: 1);

      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(profileManager: manager, wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();

      final level1 = find.byKey(const ValueKey('spell-level-header-1'));
      final level3 = find.byKey(const ValueKey('spell-level-header-3'));
      expect(level1, findsOneWidget);
      expect(level3, findsOneWidget);
      expect(find.text('Shield'), findsNothing);
      expect(find.text('Fireball'), findsNothing);
      expect(
        find.descendant(
          of: level1,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: level3,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(level1);
      await tester.pumpAndSettle();
      expect(find.text('Shield'), findsOneWidget);
      expect(find.text('Fireball'), findsNothing);

      await tester.tap(level1);
      await tester.pumpAndSettle();
      expect(find.text('Shield'), findsNothing);

      await tester.tap(level3);
      await tester.pumpAndSettle();
      expect(find.text('Fireball'), findsOneWidget);
      expect(find.text('Shield'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'active search and filters reveal matches in collapsed levels',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final manager = _UiManager();
        manager.seedSlots();
        manager.seedSpell(
          name: 'Fireball',
          status: Defines.spellPrep,
          level: 3,
        );
        manager.seedSpell(
          name: 'Magic Missile',
          status: Defines.spellPrep,
          level: 1,
        );
        manager.seedSpell(name: 'Shield', status: Defines.spellKnown, level: 1);
        manager.seedSpell(
          name: 'Detect Magic',
          status: Defines.spellKnown,
          level: 1,
        );
        manager.seedSpell(
          name: 'Misty Step',
          status: Defines.spellKnown,
          level: 2,
        );

        await tester.pumpWidget(
          _testApp(
            SpellManagementPage(
              profileManager: manager,
              wikiParser: _UiParser(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fireball'), findsNothing);
        expect(find.text('Magic Missile'), findsNothing);

        final search = find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == 'Search spells...',
        );
        await tester.ensureVisible(search);
        await tester.pumpAndSettle();
        await tester.enterText(search, 'fire');
        await tester.pumpAndSettle();
        expect(find.text('Fireball'), findsOneWidget);
        expect(find.text('Shield'), findsNothing);

        await tester.enterText(search, '');
        await tester.pumpAndSettle();
        expect(find.text('Fireball'), findsNothing);

        final filterChips = find.byWidgetPredicate(
          (widget) => widget is DndFilterChips,
        );
        await tester.ensureVisible(filterChips);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: filterChips, matching: find.text('Prepared')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Fireball'), findsOneWidget);
        expect(find.text('Magic Missile'), findsOneWidget);
        expect(find.text('Shield'), findsNothing);
        expect(find.text('Misty Step'), findsNothing);

        await tester.tap(
          find.descendant(of: filterChips, matching: find.text('All')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Fireball'), findsNothing);
        expect(find.text('Magic Missile'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('empty spells tab keeps spellcasting stats and German layout', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(profileManager: manager, wikiParser: _UiParser()),
          locale: const Locale('de'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zauberbuch'), findsOneWidget);
      expect(find.text('Zauberwirken'), findsOneWidget);
      expect(find.text('ZAUBER-SG'), findsOneWidget);
      expect(find.text('ZAUBERKLASSE'), findsOneWidget);
      expect(find.text('ZAUBERATTRIBUT'), findsOneWidget);
      expect(
        find.text(
          'Noch keine Zauber. Füge deinem Zauberbuch einen Zauber hinzu.',
        ),
        findsOneWidget,
      );
      expect(find.text('Zauber hinzufügen'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('aligns compact German spellcasting grid fields', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      for (final size in const [Size(430, 900), Size(360, 740)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          _testApp(
            SpellManagementPage(
              profileManager: _UiManager(),
              wikiParser: _UiParser(),
            ),
            locale: const Locale('de'),
          ),
        );
        await tester.pumpAndSettle();
        final fields = find.byType(TextField);
        expect(fields, findsNWidgets(4));
        final topLeft = tester.getTopLeft(fields.at(0));
        final topRight = tester.getTopLeft(fields.at(1));
        final bottomLeft = tester.getTopLeft(fields.at(2));
        final bottomRight = tester.getTopLeft(fields.at(3));
        expect(topRight.dy, equals(topLeft.dy));
        expect(bottomRight.dy, equals(bottomLeft.dy));
        expect(bottomLeft.dy, greaterThan(topLeft.dy));
        expect(find.text('ZAUBER-SG'), findsOneWidget);
        expect(find.text('ZAUBERKLASSE'), findsOneWidget);
        expect(find.textContaining('ZAUBERRETTUNGSWURF'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    });
  });

  group('Equipment page redesign', () {
    testWidgets('shows compact single-row currency fields with autosave', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(5));
      final tops = [
        for (var i = 0; i < 5; i++) tester.getTopLeft(fields.at(i)).dy,
      ];
      expect(tops.toSet().length, 1);
      final currencyCard = find.ancestor(
        of: fields.first,
        matching: find.byType(DndCard),
      );
      expect(currencyCard, findsOneWidget);
      expect(tester.getSize(currencyCard).height, lessThan(95));

      final goldField = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '128',
      );
      await tester.enterText(goldField, '150');
      await tester.pump(const Duration(milliseconds: 600));
      expect(manager.bag[Defines.bagGold], 150);
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(360, 740);
      await tester.pumpWidget(
        _testApp(
          BagPage(profileManager: _UiManager(), wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();
      final compactFields = find.byType(TextField);
      expect(compactFields, findsNWidgets(5));
      final compactTops = [
        for (var i = 0; i < 5; i++) tester.getTopLeft(compactFields.at(i)).dy,
      ];
      expect(compactTops.toSet().length, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filters, adds, edits and deletes items with weight/value', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedItem(
        name: 'Chain Mail',
        type: 'Ausrüstung',
        weight: '55',
        value: '75',
      );
      manager.seedItem(
        name: 'Potion of Healing',
        type: 'Sonstige',
        amount: 3,
        weight: '0.5',
        value: '50',
      );
      manager.seedItem(
        name: 'Rope',
        type: 'Gegenstände',
        weight: '10',
        value: '1',
      );
      manager.seedItem(
        name: 'Cloak of Elvenkind',
        type: 'Sonstige',
        attunement: 1,
        weight: '1',
        value: '5000',
      );
      manager.seedItem(
        name: 'Torch',
        type: 'Gegenstände',
        weight: '1',
        value: '1',
      );

      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 Items · 1 attuned'), findsOneWidget);
      expect(find.text('Chain Mail'), findsOneWidget);
      expect(find.text('x3'), findsOneWidget);
      expect(find.text('Weight: 55 lb'), findsOneWidget);
      expect(find.text('Value: 75 gp'), findsOneWidget);

      final filterChips = find.byWidgetPredicate(
        (widget) => widget is DndFilterChips,
      );
      await tester.tap(
        find.descendant(of: filterChips, matching: find.text('Equipment')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chain Mail'), findsOneWidget);
      expect(find.text('Potion of Healing'), findsNothing);

      await tester.tap(
        find.descendant(of: filterChips, matching: find.text('All Items')),
      );
      await tester.pumpAndSettle();
      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.hintText == 'Search items...',
      );
      await tester.enterText(search, 'rope');
      await tester.pump();
      expect(find.text('Rope'), findsOneWidget);
      expect(find.text('Chain Mail'), findsNothing);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Chain Mail'), findsOneWidget);

      // Currency autosave persists integer changes.
      final goldField = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '128',
      );
      await tester.enterText(goldField, '200');
      await tester.pump(const Duration(milliseconds: 600));
      expect(manager.bag[Defines.bagGold], 200);

      // Add a new item with amount, weight, value and attunement.
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Item'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter an item name'), findsOneWidget);
      expect(manager.itemRows, hasLength(5));

      await _enter(tester, _fieldIn('item-name-field'), 'Silk Rope');
      await _enter(tester, _fieldIn('item-weight-field'), '5');
      await _enter(tester, _fieldIn('item-value-field'), '10');
      await _enter(
        tester,
        _fieldIn('item-description-field'),
        'A fine coil of silk rope.',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('item-amount-increment')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('item-amount-increment')));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('item-attunement-field')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('item-attunement-field')));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.text('Saved'), findsWidgets);
      expect(manager.itemRows, hasLength(6));
      final added = manager.itemRows.last;
      expect(added['itemname'], 'Silk Rope');
      expect(added['amount'], 2);
      expect(added['attunement'], 1);
      expect(added[Defines.itemWeight], '5');
      expect(added[Defines.itemValue], '10');
      expect(manager.stats[Defines.statAttunmentCount], 1);
      expect(find.text('Silk Rope'), findsOneWidget);
      expect(find.text('Weight: 5 lb'), findsOneWidget);
      expect(find.text('Value: 10 gp'), findsOneWidget);
      await _dismissSnackBars(tester);

      // Edit through the overflow menu.
      await tester.ensureVisible(find.text('Silk Rope'));
      await tester.pumpAndSettle();
      await tester.tap(_cardMenu('Silk Rope'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Item'), findsOneWidget);
      await _enter(tester, _fieldIn('item-weight-field'), '6');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        manager.itemRows.firstWhere(
          (row) => row['itemname'] == 'Silk Rope',
        )[Defines.itemWeight],
        '6',
      );
      await _dismissSnackBars(tester);

      // Delete with confirmation via details sheet.
      await tester.ensureVisible(find.text('Silk Rope'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Silk Rope'));
      await tester.pumpAndSettle();
      expect(find.text('DETAILS'), findsOneWidget);
      expect(find.text('Amount: 2'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(
        manager.itemRows.any((row) => row['itemname'] == 'Silk Rope'),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('manages custom item types and empty equipment state', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final emptyManager = _UiManager();
      await tester.pumpWidget(
        _testApp(
          BagPage(profileManager: emptyManager, wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Currency'), findsOneWidget);
      expect(
        find.text('Your pack is empty. Add an item to get started.'),
        findsOneWidget,
      );
      expect(find.text('Add Item'), findsOneWidget);
      expect(find.text('Manage Item Types'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      final manager = _UiManager();
      manager.seedItem(name: 'Potion of Healing', type: 'Sonstige');
      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage Item Types'));
      await tester.pumpAndSettle();
      expect(find.text('Manage Item Types'), findsWidgets);

      await _enter(tester, _fieldIn('new-type-name-field'), 'Relics');
      await tester.tap(find.widgetWithText(FilledButton, 'Add Type'));
      await tester.pumpAndSettle();
      expect(
        manager.itemTypeRows.any((row) => row['type_name'] == 'Relics'),
        isTrue,
      );
      expect(find.text('Relics'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete Type'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(
        manager.itemTypeRows.any((row) => row['type_name'] == 'Relics'),
        isFalse,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('adapts to wide layout and localized compact content', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedItem(name: 'Alpha Item');
      manager.seedItem(name: 'Beta Item');
      manager.seedItem(name: 'Gamma Item');
      manager.seedItem(name: 'Delta Item');
      manager.seedItem(
        name: 'Very Long Equipment Name That Should Wrap Gracefully',
        description: 'A long description that previews neatly without stretching the grid or overflowing its card boundaries.',
        weight: '12.5',
        value: '999',
      );

      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();
      final alpha = tester.getTopLeft(find.text('Alpha Item'));
      final beta = tester.getTopLeft(find.text('Beta Item'));
      expect(beta.dx, greaterThan(alpha.dx));
      expect(beta.dy, equals(alpha.dy));
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(360, 740);
      await tester.pumpWidget(
        _testApp(
          BagPage(profileManager: manager, wikiParser: _UiParser()),
          locale: const Locale('de'),
          dark: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gegenstände/Ausrüstung'), findsOneWidget);
      expect(find.text('Gegenstand hinzufügen'), findsOneWidget);
      expect(find.text('Alle Gegenstände'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'attunement stays draft until save and dirty editor asks before closing',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final manager = _UiManager();
        manager.seedItem(name: 'Ring of Protection', attunement: 0);
        await tester.pumpWidget(
          _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
        );
        await tester.pumpAndSettle();

        // Open details, then the editor, toggle attunement and cancel.
        await tester.tap(find.text('Ring of Protection'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Edit'));
        await tester.pumpAndSettle();
        final checkbox = find.byKey(const ValueKey('item-attunement-field'));
        await tester.ensureVisible(checkbox);
        await tester.pumpAndSettle();
        await tester.tap(checkbox);
        await tester.pump();
        expect(manager.stats[Defines.statAttunmentCount], 0);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(manager.stats[Defines.statAttunmentCount], 0);
        expect(
          manager.itemRows.firstWhere(
            (row) => row['itemname'] == 'Ring of Protection',
          )['attunement'],
          0,
        );

        // A clean editor closes without a confirmation prompt.
        await tester.tap(find.text('Ring of Protection'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Edit'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsNothing);
        expect(find.text('Edit Item'), findsNothing);
      },
    );
  });

  group('Wave 2 sheet and inventory polish', () {
    testWidgets('clearing currency saves zero instead of being dropped', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(5));
      final goldField = find.byWidgetPredicate(
        (widget) => widget is TextField && widget.controller?.text == '128',
      );
      await tester.enterText(goldField, '');
      await tester.pump(const Duration(milliseconds: 600));
      expect(manager.bag[Defines.bagGold], 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('metric items display and accept kilograms, store pounds', (
      tester,
    ) async {
      appUnits.value = UnitSystem.metric;
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedItem(
        name: 'Chain Mail',
        type: 'Ausr\u00c2\u00b0stung',
        weight: '55',
        value: '75',
      );
      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Weight: 24.9 kg'), findsOneWidget);
      await tester.tap(_cardMenu('Chain Mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('WEIGHT (KG)'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(_fieldIn('item-weight-field'))
            .controller
            ?.text,
        '24.9',
      );
      await _enter(tester, _fieldIn('item-weight-field'), '10');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.itemRows.single[Defines.itemWeight], '22.05');
      expect(find.text('Weight: 10 kg'), findsOneWidget);
      await _dismissSnackBars(tester);
    });

    testWidgets('metric weapons convert reach and weight both ways', (
      tester,
    ) async {
      appUnits.value = UnitSystem.metric;
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedWeapon(
        name: 'Rapier',
        reach: '5 ft',
        weight: '2',
        value: '25',
      );
      await tester.pumpWidget(
        _testApp(WeaponPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Weight: 0.9 kg'), findsOneWidget);
      expect(find.text('1.5 m'), findsOneWidget);
      await tester.tap(find.text('Rapier'));
      await tester.pumpAndSettle();
      expect(find.text('Reach: 1.5 m'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Edit'));
      await tester.pumpAndSettle();
      expect(find.text('WEIGHT (KG)'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(_fieldIn('weapon-weight-field'))
            .controller
            ?.text,
        '0.9',
      );
      expect(
        tester
            .widget<TextField>(_fieldIn('weapon-reach-field'))
            .controller
            ?.text,
        '1.5 m',
      );
      await _enter(tester, _fieldIn('weapon-weight-field'), '1');
      await _enter(tester, _fieldIn('weapon-reach-field'), '3 m');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.weaponRows.single[Defines.weaponWeight], '2.2');
      expect(manager.weaponRows.single[Defines.weaponReach], '9.8 ft');
      expect(find.text('Weight: 1 kg'), findsOneWidget);
      expect(find.text('3 m'), findsOneWidget);
      await _dismissSnackBars(tester);
    });

    testWidgets('metric spells display and accept metres, store feet', (
      tester,
    ) async {
      appUnits.value = UnitSystem.metric;
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      manager.seedSpell(
        name: 'Fireball',
        status: Defines.spellPrep,
        level: 3,
        reach: '150 feet',
      );
      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(profileManager: manager, wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();
      await _expandSpellLevels(tester);

      await tester.tap(find.text('Fireball'));
      await tester.pumpAndSettle();
      expect(find.text('Reach: 45.7 m'), findsWidgets);
      await tester.tap(find.widgetWithText(TextButton, 'Edit'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(_fieldIn('spell-reach-field'))
            .controller
            ?.text,
        '45.7 m',
      );
      await _enter(tester, _fieldIn('spell-reach-field'), '18 m');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.spellRows.single['reach'], '59.1 ft');
    });

    testWidgets('item and spell editors validate weight and reach input', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      await tester.pumpWidget(
        _testApp(BagPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Item'));
      await tester.pumpAndSettle();
      await _enter(tester, _fieldIn('item-name-field'), 'Rope');
      await _enter(tester, _fieldIn('item-weight-field'), 'heavy');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid weight.'), findsOneWidget);
      expect(manager.itemRows, isEmpty);
      await _enter(tester, _fieldIn('item-weight-field'), '5');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.itemRows, hasLength(1));
      await _dismissSnackBars(tester);

      await tester.pumpWidget(
        _testApp(
          SpellManagementPage(profileManager: manager, wikiParser: _UiParser()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Spell'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Spell'));
      await tester.pumpAndSettle();
      await _enter(tester, _fieldIn('spell-name-field'), 'Light');
      await _enter(tester, _fieldIn('spell-reach-field'), 'abc123');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a range such as 60 ft, Self or Touch.'),
        findsOneWidget,
      );
      expect(manager.spellRows, isEmpty);
    });

    testWidgets('weapon and spell editors validate dice and numeric fields', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final manager = _UiManager();
      await tester.pumpWidget(
        _testApp(WeaponPage(profileManager: manager, wikiParser: _UiParser())),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Weapon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Weapon'));
      await tester.pumpAndSettle();

      await _enter(tester, _fieldIn('weapon-name-field'), 'Bad Blade');
      await _enter(tester, _fieldIn('weapon-damage-field'), 'banana');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Use a dice formula such as 1d8 or 1d8 + 2.'),
        findsOneWidget,
      );
      expect(manager.weaponRows, isEmpty);

      await _enter(tester, _fieldIn('weapon-damage-field'), '1d8');
      await _enter(tester, _fieldIn('weapon-attack-bonus-field'), 'abc');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a numeric attack bonus such as +5.'),
        findsOneWidget,
      );
      expect(manager.weaponRows, isEmpty);

      await _enter(tester, _fieldIn('weapon-attack-bonus-field'), '+4');
      await _enter(tester, _fieldIn('weapon-weight-field'), 'heavy');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid weight.'), findsOneWidget);
      expect(manager.weaponRows, isEmpty);

      await _enter(tester, _fieldIn('weapon-weight-field'), '2');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(manager.weaponRows, hasLength(1));
      expect(manager.weaponRows.single[Defines.weaponWeight], '2');
      await _dismissSnackBars(tester);
    });
  });
}
