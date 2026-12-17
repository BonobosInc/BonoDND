import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/dice/dice_tray.dart';
import 'package:dnd/views/dice/dice_tray_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CharacterRollSnapshot _snapshot() {
  return CharacterRollSnapshot(
    stats: const {
      Defines.statSTR: 16,
      Defines.statDEX: 14,
      Defines.statLevel: 5,
      Defines.statProficiencyBonus: 2,
      Defines.statInitiative: 2,
      Defines.statInitiativeBonus: 1,
      Defines.statSpellAttackBonus: 6,
      Defines.statSpellSaveDC: 14,
    },
    saves: const {Defines.saveDex: 1},
    skills: const [
      {'skill': Defines.skillStealth, 'proficiency': 1, 'expertise': 0},
    ],
    info: const {Defines.infoSpellcastingAbility: 'Intelligence'},
  );
}

DiceRollResult _result({
  required String id,
  required DateTime at,
  required DiceExpression expression,
  required List<RolledGroup> groups,
  required int total,
  required RollContextKind kind,
  required String contextName,
  RollMode mode = RollMode.normal,
  int? characterId,
  String? characterName,
  String? sessionId,
  String? sessionName,
  RollSetupKind? sourceKind,
  int? sourceId,
  bool isCritical = false,
}) {
  return DiceRollResult(
    id: id,
    createdAt: at,
    expression: expression,
    rolledGroups: groups,
    total: total,
    mode: mode,
    contextKind: kind,
    contextName: contextName,
    characterId: characterId,
    characterName: characterName,
    sessionId: sessionId,
    sessionName: sessionName,
    sourceKind: sourceKind,
    sourceId: sourceId,
    isCritical: isCritical,
  );
}

DiceExpression _expr(
  List<DiceGroup> groups,
  List<RollModifierSource> sources,
) => DiceExpression(groups: groups, modifierSources: sources);

DiceRollResult _manualResult(DateTime at) {
  return _result(
    id: 'manual-1',
    at: at,
    expression: _expr(
      const [
        DiceGroup(type: DiceType.d6, count: 2),
        DiceGroup(type: DiceType.d8, count: 1),
      ],
      const [RollModifierSource(key: 'modifier', value: -1)],
    ),
    groups: const [
      RolledGroup(
        type: DiceType.d6,
        dice: [RolledDie(value: 3), RolledDie(value: 5)],
      ),
      RolledGroup(type: DiceType.d8, dice: [RolledDie(value: 6)]),
    ],
    total: 13,
    kind: RollContextKind.custom,
    contextName: '',
    characterId: 1,
    characterName: 'Aria',
  );
}

DiceRollResult _checkResult(DateTime at, {required bool withAdvantage}) {
  if (withAdvantage) {
    return _result(
      id: 'check-adv',
      at: at,
      expression: _expr(
        const [DiceGroup(type: DiceType.d20, count: 1)],
        const [
          RollModifierSource(key: 'DEX', value: 2),
          RollModifierSource(key: 'proficiency', value: 2),
        ],
      ),
      groups: const [
        RolledGroup(
          type: DiceType.d20,
          dice: [RolledDie(value: 6, kept: false), RolledDie(value: 14)],
        ),
      ],
      total: 18,
      mode: RollMode.advantage,
      kind: RollContextKind.skillCheck,
      contextName: 'Stealth',
      characterId: 1,
      characterName: 'Aria',
    );
  }
  return _result(
    id: 'check-normal',
    at: at,
    expression: _expr(
      const [DiceGroup(type: DiceType.d20, count: 1)],
      const [
        RollModifierSource(key: 'DEX', value: 2),
        RollModifierSource(key: 'proficiency', value: 2),
      ],
    ),
    groups: const [
      RolledGroup(type: DiceType.d20, dice: [RolledDie(value: 11)]),
    ],
    total: 15,
    kind: RollContextKind.skillCheck,
    contextName: 'Stealth',
    characterId: 1,
    characterName: 'Aria',
  );
}

DiceRollResult _weaponAttack(DateTime at, {required bool natural20}) {
  return _result(
    id: natural20 ? 'weapon-attack-crit' : 'weapon-attack',
    at: at,
    expression: _expr(
      const [DiceGroup(type: DiceType.d20, count: 1)],
      const [
        RollModifierSource(key: 'STR', value: 3),
        RollModifierSource(key: 'proficiency', value: 2),
        RollModifierSource(key: 'weaponBonus', value: 1),
      ],
    ),
    groups: [
      RolledGroup(
        type: DiceType.d20,
        dice: [RolledDie(value: natural20 ? 20 : 13)],
      ),
    ],
    total: (natural20 ? 20 : 13) + 6,
    kind: RollContextKind.weaponAttack,
    contextName: 'Longsword +1',
    characterId: 1,
    characterName: 'Aria',
    sourceKind: RollSetupKind.weapon,
    sourceId: 1,
  );
}

DiceRollResult _weaponDamage(DateTime at) {
  return _result(
    id: 'weapon-damage',
    at: at,
    expression: _expr(
      const [DiceGroup(type: DiceType.d8, count: 1)],
      const [
        RollModifierSource(key: 'STR', value: 3),
        RollModifierSource(key: 'damageBonus', value: 2),
      ],
    ),
    groups: const [
      RolledGroup(type: DiceType.d8, dice: [RolledDie(value: 5)]),
    ],
    total: 10,
    kind: RollContextKind.weaponDamage,
    contextName: 'Longsword +1',
    characterId: 1,
    characterName: 'Aria',
    sourceKind: RollSetupKind.weapon,
    sourceId: 1,
  );
}

DiceRollResult _spellDamage(DateTime at) {
  return _result(
    id: 'spell-damage',
    at: at,
    expression: _expr(
      const [DiceGroup(type: DiceType.d10, count: 2)],
      const [RollModifierSource(key: 'damageBonus', value: 2)],
    ),
    groups: const [
      RolledGroup(
        type: DiceType.d10,
        dice: [RolledDie(value: 7), RolledDie(value: 4)],
      ),
    ],
    total: 13,
    kind: RollContextKind.spellDamage,
    contextName: 'Fire Bolt',
    characterId: 1,
    characterName: 'Aria',
    sourceKind: RollSetupKind.spell,
    sourceId: 2,
  );
}

DiceRollResult _hundredDice(DateTime at) {
  final dice = List.generate(100, (i) => RolledDie(value: (i % 6) + 1));
  final total = dice.fold<int>(0, (sum, die) => sum + die.value);
  return _result(
    id: 'hundred-dice',
    at: at,
    expression: _expr(const [
      DiceGroup(type: DiceType.d6, count: 100),
    ], const []),
    groups: [RolledGroup(type: DiceType.d6, dice: dice)],
    total: total,
    kind: RollContextKind.custom,
    contextName: '',
    characterId: 1,
    characterName: 'Aria',
  );
}

Widget _shotApp({
  required Widget home,
  required bool dark,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dark ? DndTheme.dark() : DndTheme.light(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      );
    },
    home: home,
  );
}

Future<void> _capture(
  WidgetTester tester, {
  required String filename,
  required Size size,
  required Widget panel,
  required bool dark,
  Locale locale = const Locale('en'),
  Future<void> Function(WidgetTester tester)? beforeCapture,
}) async {
  await tester.binding.setSurfaceSize(size);
  final key = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: SizedBox.fromSize(
        size: size,
        child: _shotApp(
          dark: dark,
          locale: locale,
          home: Scaffold(body: panel),
        ),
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
    final dir = Directory('temp/dice_roller_audit/screenshots');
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
    } catch (_) {
      // Some Flutter test environments do not expose the material font asset.
    }
  });

  testWidgets('capture compact manual pool in dark theme', (tester) async {
    final storage = InMemoryRollStorage();
    await storage.saveRollResult(
      _manualResult(DateTime.utc(2026, 2, 1, 10, 30)),
    );
    final panel = DiceTrayPanel(
      launch: DiceTrayLaunch(
        kind: DiceTrayKind.manual,
        storage: storage,
        characterId: 1,
        characterName: 'Aria',
      ),
    );
    await _capture(
      tester,
      filename: '01_compact_manual_dark.png',
      size: const Size(430, 1150),
      panel: panel,
      dark: true,
      beforeCapture: (tester) async {
        await tester.tap(find.byKey(const ValueKey('diceTile-d6')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('diceTile-d6')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('diceTile-d8')));
        await tester.pump();
        final modifierField = find.descendant(
          of: find.byKey(const ValueKey('manualModifier')),
          matching: find.byType(TextField),
        );
        await tester.enterText(modifierField, '-1');
      },
    );
  });

  testWidgets('capture compact advantage check in light theme', (tester) async {
    final storage = InMemoryRollStorage();
    await storage.saveRollResult(
      _checkResult(DateTime.utc(2026, 2, 1, 10, 20), withAdvantage: false),
    );
    final snapshot = CharacterRollSnapshot(
      stats: {Defines.statDEX: 14, Defines.statProficiencyBonus: 2},
      saves: {},
      skills: [],
      info: {},
    );
    final panel = DiceTrayPanel(
      launch: DiceTrayLaunch(
        kind: DiceTrayKind.check,
        storage: storage,
        engine: DiceRollEngine(random: Random(12)),
        snapshot: snapshot,
        checkExpression: snapshot.skillCheck(Defines.skillStealth, 'DEX'),
        checkContextKind: RollContextKind.skillCheck,
        contextName: 'Stealth',
        characterId: 1,
        characterName: 'Aria',
      ),
    );
    await _capture(
      tester,
      filename: '02_compact_advantage_light.png',
      size: const Size(430, 1200),
      panel: panel,
      dark: false,
      beforeCapture: (tester) async {
        await tester.tap(find.text('Advantage'));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('diceRollButton')));
      },
    );
  });

  testWidgets('capture wide weapon tray in dark theme', (tester) async {
    final storage = InMemoryRollStorage();
    await storage.saveRollResult(
      _weaponDamage(DateTime.utc(2026, 2, 1, 10, 10)),
    );
    await storage.saveRollResult(
      _weaponAttack(DateTime.utc(2026, 2, 1, 10, 11), natural20: false),
    );
    await storage.saveRollResult(
      _weaponAttack(DateTime.utc(2026, 2, 1, 10, 12), natural20: true),
    );
    final panel = DiceTrayPanel(
      isWide: true,
      launch: DiceTrayLaunch(
        kind: DiceTrayKind.weapon,
        storage: storage,
        snapshot: _snapshot(),
        weaponSetup: const WeaponRollSetup(
          attackAbility: 'STR',
          attackProficient: true,
          attackBonus: 1,
          damageAbility: 'STR',
          damageBonus: 2,
          damageGroups: [DiceGroup(type: DiceType.d8, count: 1)],
        ),
        sourceId: 1,
        setupSaved: true,
        contextName: 'Longsword +1',
        characterId: 1,
        characterName: 'Aria',
      ),
    );
    await _capture(
      tester,
      filename: '03_wide_weapon_dark.png',
      size: const Size(1400, 900),
      panel: panel,
      dark: true,
    );
  });

  testWidgets('capture wide spell setup in light theme', (tester) async {
    final storage = InMemoryRollStorage();
    await storage.saveRollResult(
      _spellDamage(DateTime.utc(2026, 2, 1, 10, 15)),
    );
    final panel = DiceTrayPanel(
      isWide: true,
      launch: DiceTrayLaunch(
        kind: DiceTrayKind.spell,
        storage: storage,
        snapshot: _snapshot(),
        spellSetup: const SpellRollSetup(),
        sourceId: 2,
        setupSaved: false,
        contextName: 'Fire Bolt',
        characterId: 1,
        characterName: 'Aria',
      ),
    );
    await _capture(
      tester,
      filename: '04_wide_spell_setup_light.png',
      size: const Size(1400, 1000),
      panel: panel,
      dark: false,
    );
  });

  testWidgets('capture compact 100 dice result in dark theme', (tester) async {
    final storage = InMemoryRollStorage();
    await storage.saveRollResult(
      _hundredDice(DateTime.utc(2026, 2, 1, 10, 25)),
    );
    final panel = DiceTrayPanel(
      launch: DiceTrayLaunch(
        kind: DiceTrayKind.manual,
        storage: storage,
        characterId: 1,
        characterName: 'Aria',
      ),
    );
    await _capture(
      tester,
      filename: '05_compact_100_dice_dark.png',
      size: const Size(430, 1500),
      panel: panel,
      dark: true,
    );
  });

  testWidgets('capture German session history in dark theme', (tester) async {
    final storage = InMemoryRollStorage();
    await storage.saveRollResult(
      _manualResult(DateTime.utc(2026, 2, 1, 10, 5)),
    );
    final sessionRoll = _result(
      id: 'session-roll',
      at: DateTime.utc(2026, 2, 1, 10, 40),
      expression: _expr(
        const [DiceGroup(type: DiceType.d20, count: 1)],
        const [
          RollModifierSource(key: 'WIS', value: 1),
          RollModifierSource(key: 'proficiency', value: 2),
        ],
      ),
      groups: const [
        RolledGroup(type: DiceType.d20, dice: [RolledDie(value: 16)]),
      ],
      total: 19,
      kind: RollContextKind.savingThrow,
      contextName: 'Weisheit',
      characterId: 1,
      characterName: 'Aria',
      sessionId: 'session-1',
      sessionName: 'Freitagabend',
    );
    await storage.saveRollResult(sessionRoll);
    final panel = DiceTrayPanel(
      launch: DiceTrayLaunch(
        kind: DiceTrayKind.manual,
        storage: storage,
        characterId: 1,
        characterName: 'Aria',
        session: const DiceSessionContext(
          id: 'session-1',
          name: 'Freitagabend',
        ),
      ),
    );
    await _capture(
      tester,
      filename: '06_compact_session_de.png',
      size: const Size(430, 1120),
      panel: panel,
      dark: true,
      locale: const Locale('de'),
    );
  });
}
