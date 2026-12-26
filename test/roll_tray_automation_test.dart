import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/views/wiki/wiki_editor/item_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/spell_editor_view.dart';
import 'package:dnd/widgets/dnd_dropdown.dart';

class _SequenceRandom implements math.Random {
  _SequenceRandom(this.values);

  final List<int> values;
  int _index = 0;

  @override
  int nextInt(int max) => values[_index++ % values.length] % max;

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => nextInt(1000) / 1000;
}

CharacterRollSnapshot _snapshot({int spellSaveDc = 0}) {
  return CharacterRollSnapshot(
    stats: {
      Defines.statLevel: 5,
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statINT: 18,
      Defines.statProficiencyBonus: 3,
      Defines.statSpellSaveDC: spellSaveDc,
    },
    saves: const {},
    skills: const [],
    info: const {Defines.infoSpellcastingAbility: 'Intelligence'},
    proficiencies: const {},
  );
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    theme: DndTheme.dark(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: home,
  );
}

Widget _launcher(Future<void> Function(BuildContext context) onOpen) {
  return Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(
          onPressed: () => onOpen(context),
          child: const Text('Open tray'),
        ),
      ),
    ),
  );
}

Map<String, dynamic> _versatileWeaponRow() {
  return {
    'ID': 11,
    Defines.weaponName: 'Battleaxe +1',
    Defines.weaponAttr: '',
    Defines.weaponReach: '5 ft',
    Defines.weaponBonus: '',
    Defines.weaponDamage: '1d8',
    Defines.weaponDamageType: 'Slashing',
    Defines.weaponDescription: 'A sturdy axe.',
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

Map<String, dynamic> _fireballRow() {
  return {
    'ID': 22,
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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'automatic weapon tray shows status, versatile toggle, save and reset',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final storage = InMemoryRollStorage();
      final row = _versatileWeaponRow();

      await tester.pumpWidget(
        _app(
          _launcher(
            (context) => openWeaponDiceTray(
              context,
              storage: storage,
              snapshot: _snapshot(),
              weaponRow: row,
              weaponName: row[Defines.weaponName] as String,
              characterId: 1,
              characterName: 'Aria',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open tray'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'after open');
      expect(find.text('Automatic from entry data'), findsOneWidget);
      expect(find.text('Roll setup'), findsOneWidget);
      expect(find.text('Attack ability'), findsNothing);
      expect(
        find.byKey(const ValueKey('roll-versatile-toggle')),
        findsOneWidget,
      );
      expect(find.text('One-handed'), findsOneWidget);
      expect(find.text('Two-handed'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
        findsNothing,
      );

      await tester.tap(find.text('Two-handed'));
      await tester.pumpAndSettle();
      final toggle = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(toggle.selected, {true});
      expect(tester.takeException(), isNull, reason: 'after toggle');

      await _tapVisible(tester, find.text('Roll setup'));
      expect(tester.takeException(), isNull, reason: 'after expand');
      expect(find.text('Attack ability'), findsOneWidget);
      expect(find.byKey(const ValueKey('rollSetupSave')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
        findsNothing,
      );

      await _tapVisible(tester, find.text('Add proficiency bonus'));
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Add proficiency bonus'),
            )
            .value,
        isFalse,
      );

      await _tapVisible(tester, find.byKey(const ValueKey('rollSetupSave')));
      expect(await storage.loadRollSetup(RollSetupKind.weapon, 11), isNotNull);
      final saved = WeaponRollSetup.fromJson(
        (await storage.loadRollSetup(RollSetupKind.weapon, 11))!,
      );
      expect(saved.twoHanded, isTrue);
      expect(saved.attackProficient, isFalse);
      expect(saved.damageGroups.single.type, DiceType.d10);
      expect(tester.takeException(), isNull, reason: 'after save');
      expect(find.text('Saved for this entry'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
        findsOneWidget,
      );

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
      );
      expect(await storage.loadRollSetup(RollSetupKind.weapon, 11), isNull);
      expect(find.text('Automatic from entry data'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
        findsNothing,
      );
      expect(
        tester
            .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
            .selected,
        {false},
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Add proficiency bonus'),
            )
            .value,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'automatic spell tray shows save hint and upcast selector without slot spend',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final storage = InMemoryRollStorage();
      final row = _fireballRow();
      final engine = DiceRollEngine(
        random: _SequenceRandom(List.filled(20, 1)),
      );

      await tester.pumpWidget(
        _app(
          _launcher(
            (context) => openSpellDiceTray(
              context,
              storage: storage,
              snapshot: _snapshot(),
              spellRow: row,
              spellName: 'Fireball',
              characterId: 1,
              characterName: 'Aria',
              engine: engine,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open tray'));
      await tester.pumpAndSettle();

      expect(find.text('Automatic from entry data'), findsOneWidget);
      expect(find.text('This spell has an attack roll'), findsNothing);
      final attackChip = tester.widget<ChoiceChip>(
        find.ancestor(
          of: find.text('Spell attack'),
          matching: find.byType(ChoiceChip),
        ),
      );
      expect(attackChip.onSelected, isNull);
      expect(find.text('Damage / healing'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('roll-spell-cast-level')),
        findsOneWidget,
      );
      expect(find.text('Cast level'), findsOneWidget);
      expect(find.text('Level 3'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('roll-spell-save-hint')),
        findsOneWidget,
      );
      expect(find.text('Dexterity save · DC 15'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('roll-spell-cast-level')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Level 4').last);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DndDropdownButton<int>>(
              find.byKey(const ValueKey('roll-spell-cast-level')),
            )
            .value,
        4,
      );

      await _tapVisible(tester, find.byKey(const ValueKey('diceRollButton')));
      final results = await storage.loadRollResults(characterId: 1);
      expect(results, hasLength(1));
      expect(results.single.expression.groups.single.count, 9);
      expect(results.single.expression.groups.single.type, DiceType.d6);
      expect(results.single.contextKind, RollContextKind.spellDamage);
      expect(await storage.loadRollSetup(RollSetupKind.spell, 22), isNull);

      await _tapVisible(tester, find.text('Roll setup'));
      expect(find.text('This spell has an attack roll'), findsOneWidget);
      expect(
        find.text('This spell has a damage or healing roll'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const ValueKey('rollSetupSave')));
      await tester.tap(find.byKey(const ValueKey('rollSetupSave')));
      await tester.pumpAndSettle();
      expect(await storage.loadRollSetup(RollSetupKind.spell, 22), isNotNull);
      expect(find.text('Saved for this entry'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
        findsOneWidget,
      );

      await _tapVisible(
        tester,
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
      );
      expect(await storage.loadRollSetup(RollSetupKind.spell, 22), isNull);
      expect(find.text('Automatic from entry data'), findsOneWidget);
      expect(find.text('Level 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'saved upcast spell setup reopens at saved level and scales once',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final storage = InMemoryRollStorage();
      await storage.saveRollSetup(
        RollSetupKind.spell,
        22,
        const SpellRollSetup(
          attackEnabled: false,
          damageEnabled: true,
          damageGroups: [DiceGroup(type: DiceType.d6, count: 10)],
          castLevel: 5,
        ).toJson(),
      );
      await tester.pumpWidget(
        _app(
          _launcher(
            (context) => openSpellDiceTray(
              context,
              storage: storage,
              snapshot: _snapshot(),
              spellRow: _fireballRow(),
              spellName: 'Fireball',
              characterId: 1,
              characterName: 'Aria',
              engine: DiceRollEngine(
                random: _SequenceRandom(List.filled(20, 1)),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open tray'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<DndDropdownButton<int>>(
              find.byKey(const ValueKey('roll-spell-cast-level')),
            )
            .value,
        5,
      );
      await tester.tap(find.byKey(const ValueKey('roll-spell-cast-level')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Level 6').last);
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.byKey(const ValueKey('diceRollButton')));

      final results = await storage.loadRollResults(characterId: 1);
      expect(results, hasLength(1));
      expect(results.single.expression.groups.single.count, 11);
      expect(results.single.expression.groups.single.type, DiceType.d6);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty saved setups do not suppress automatic defaults', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = InMemoryRollStorage();
    await storage.saveRollSetup(
      RollSetupKind.weapon,
      11,
      const WeaponRollSetup().toJson(),
    );
    final row = _versatileWeaponRow();

    await tester.pumpWidget(
      _app(
        _launcher(
          (context) => openWeaponDiceTray(
            context,
            storage: storage,
            snapshot: _snapshot(),
            weaponRow: row,
            weaponName: row[Defines.weaponName] as String,
            characterId: 1,
            characterName: 'Aria',
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open tray'));
    await tester.pumpAndSettle();
    expect(find.text('Automatic from entry data'), findsOneWidget);
    expect(find.text('Saved for this entry'), findsNothing);
    expect(find.byKey(const ValueKey('rollSetupResetAutomatic')), findsNothing);
    expect(find.byKey(const ValueKey('roll-versatile-toggle')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved manual setups win and reset restores automatic behavior', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = InMemoryRollStorage();
    const saved = WeaponRollSetup(
      attackAbility: 'STR',
      attackProficient: false,
      attackBonus: 9,
      damageAbility: 'STR',
      damageBonus: 2,
      damageGroups: [DiceGroup(type: DiceType.d4, count: 1)],
    );
    await storage.saveRollSetup(RollSetupKind.weapon, 11, saved.toJson());
    final row = _versatileWeaponRow();

    await tester.pumpWidget(
      _app(
        _launcher(
          (context) => openWeaponDiceTray(
            context,
            storage: storage,
            snapshot: _snapshot(),
            weaponRow: row,
            weaponName: row[Defines.weaponName] as String,
            characterId: 1,
            characterName: 'Aria',
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open tray'));
    await tester.pumpAndSettle();
    expect(find.text('Saved for this entry'), findsOneWidget);
    expect(find.text('Automatic from entry data'), findsNothing);
    expect(find.text('Attack ability'), findsNothing);

    await _tapVisible(tester, find.text('Roll setup'));
    expect(
      find.byKey(const ValueKey('rollSetupResetAutomatic')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('rollSetupSave')), findsOneWidget);
    await _tapVisible(
      tester,
      find.byKey(const ValueKey('rollSetupResetAutomatic')),
    );
    expect(await storage.loadRollSetup(RollSetupKind.weapon, 11), isNull);
    expect(find.text('Automatic from entry data'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('German automatic tray strings are localized', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = InMemoryRollStorage();
    final row = _fireballRow();

    await tester.pumpWidget(
      _app(
        _launcher(
          (context) => openSpellDiceTray(
            context,
            storage: storage,
            snapshot: _snapshot(),
            spellRow: row,
            spellName: 'Fireball',
            characterId: 1,
            characterName: 'Aria',
          ),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.tap(find.text('Open tray'));
    await tester.pumpAndSettle();
    expect(find.text('Automatisch aus Eintragsdaten'), findsOneWidget);
    expect(find.text('Zaubergrad'), findsOneWidget);
    expect(find.text('Rettungswurf Geschicklichkeit · SG 15'), findsOneWidget);

    await _tapVisible(tester, find.text('Wurfeinstellungen'));
    await tester.ensureVisible(find.byKey(const ValueKey('rollSetupSave')));
    await tester.tap(find.byKey(const ValueKey('rollSetupSave')));
    await tester.pumpAndSettle();
    expect(find.text('Für diesen Eintrag gespeichert'), findsOneWidget);
    expect(find.text('Auf Automatik zurücksetzen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'incomplete saved spell setup is ignored and utility spells show no auto status',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final storage = InMemoryRollStorage();
      await storage.saveRollSetup(
        RollSetupKind.spell,
        22,
        const SpellRollSetup(damageEnabled: true).toJson(),
      );
      final row = _fireballRow();

      await tester.pumpWidget(
        _app(
          _launcher(
            (context) => openSpellDiceTray(
              context,
              storage: storage,
              snapshot: _snapshot(),
              spellRow: row,
              spellName: 'Fireball',
              characterId: 1,
              characterName: 'Aria',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open tray'));
      await tester.pumpAndSettle();
      expect(find.text('Automatic from entry data'), findsOneWidget);
      expect(find.text('Saved for this entry'), findsNothing);
      expect(
        find.byKey(const ValueKey('rollSetupResetAutomatic')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('roll-spell-cast-level')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('diceRollButton')));
      await tester.pumpAndSettle();
      expect(await storage.loadRollResults(characterId: 1), hasLength(1));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _app(
          _launcher(
            (context) => openSpellDiceTray(
              context,
              storage: storage,
              snapshot: _snapshot(),
              spellRow: {
                'ID': 23,
                'spellname': 'Light',
                'level': 0,
                'description':
                    'The object sheds bright light in a 20-foot radius.',
              },
              spellName: 'Light',
              characterId: 1,
              characterName: 'Aria',
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open tray'));
      await tester.pumpAndSettle();
      expect(find.text('Automatic from entry data'), findsNothing);
      expect(find.text('Not saved yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wiki editors preserve roll automation metadata', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SpellData? savedSpell;
    final spell = SpellData(
      name: 'Guiding Bolt',
      classes: const ['Cleric'],
      level: '1',
      school: 'EV',
      ritual: 'NO',
      time: '1 action',
      range: '120 feet',
      components: 'V, S',
      duration: '1 round',
      text: 'Attack.',
      automation: '{"schema":1,"kind":"spell","attack":true}',
    );
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddSpellPage(
                    existingSpell: spell,
                    onSave: (value) async => savedSpell = value,
                  ),
                ),
              ),
              child: const Text('Edit spell'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit spell'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();
    expect(savedSpell?.automation, spell.automation);

    ItemData? savedItem;
    final item = ItemData(
      name: 'Battleaxe',
      type: 'M',
      weight: '4',
      value: '10',
      text: 'Versatile weapon.',
      dmg1: '1d8',
      dmg2: '1d10',
      dmgType: 'S',
      property: 'M,V',
      automation: '{"schema":1,"kind":"weapon","dmg1":"1d8","dmg2":"1d10"}',
    );
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AddItemPage(
                    existingItem: item,
                    onSave: (value) async => savedItem = value,
                  ),
                ),
              ),
              child: const Text('Edit item'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit item'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.save));
    await tester.pumpAndSettle();
    expect(savedItem?.automation, item.automation);
    expect(savedItem?.dmg1, '1d8');
    expect(savedItem?.dmg2, '1d10');
    expect(savedItem?.property, 'M,V');
  });

  testWidgets('automatic trays stay overflow-free at narrow compact width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = InMemoryRollStorage();
    await tester.pumpWidget(
      _app(
        _launcher(
          (context) => openSpellDiceTray(
            context,
            storage: storage,
            snapshot: _snapshot(),
            spellRow: _fireballRow(),
            spellName: 'Fireball',
          ),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.tap(find.text('Open tray'));
    await tester.pumpAndSettle();
    expect(find.text('Automatisch aus Eintragsdaten'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _tapVisible(tester, find.text('Wurfeinstellungen'));
    await tester.ensureVisible(find.byKey(const ValueKey('rollSetupSave')));
    await tester.tap(find.byKey(const ValueKey('rollSetupSave')));
    await tester.pumpAndSettle();
    expect(find.text('Auf Automatik zurücksetzen'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      _app(
        _launcher(
          (context) => openWeaponDiceTray(
            context,
            storage: InMemoryRollStorage(),
            snapshot: _snapshot(),
            weaponRow: _versatileWeaponRow(),
            weaponName: 'Battleaxe +1',
          ),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.tap(find.text('Open tray'));
    await tester.pumpAndSettle();
    expect(find.text('Einhändig'), findsOneWidget);
    expect(find.text('Zweihändig'), findsOneWidget);
    await _tapVisible(tester, find.text('Wurfeinstellungen'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('German versatile toggle and reset strings are localized', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final storage = InMemoryRollStorage();
    final row = _versatileWeaponRow();
    await storage.saveRollSetup(
      RollSetupKind.weapon,
      11,
      const WeaponRollSetup(
        attackAbility: 'STR',
        attackProficient: true,
        attackBonus: 1,
        damageAbility: 'STR',
        damageBonus: 1,
        damageGroups: [DiceGroup(type: DiceType.d8, count: 1)],
        alternateDamageGroups: [DiceGroup(type: DiceType.d10, count: 1)],
        alternateDamageBonus: 1,
      ).toJson(),
    );

    await tester.pumpWidget(
      _app(
        _launcher(
          (context) => openWeaponDiceTray(
            context,
            storage: storage,
            snapshot: _snapshot(),
            weaponRow: row,
            weaponName: row[Defines.weaponName] as String,
            characterId: 1,
            characterName: 'Aria',
          ),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.tap(find.text('Open tray'));
    await tester.pumpAndSettle();
    expect(find.text('Einhändig'), findsOneWidget);
    expect(find.text('Zweihändig'), findsOneWidget);
    expect(find.text('Für diesen Eintrag gespeichert'), findsOneWidget);
    await _tapVisible(tester, find.text('Wurfeinstellungen'));
    expect(find.text('Auf Automatik zurücksetzen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
