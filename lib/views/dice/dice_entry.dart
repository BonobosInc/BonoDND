import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/views/dice/dice_tray.dart';
import 'package:dnd/views/dice/dice_tray_controller.dart';
import 'package:material_ui/material_ui.dart';

DiceSessionContext? _activeSession() => SessionManager().activeDiceSession;

Future<void> openManualDiceTray(
  BuildContext context, {
  required RollStorage storage,
  int? characterId,
  String? characterName,
  DiceRollEngine? engine,
}) {
  return showDiceTray(
    context,
    launch: DiceTrayLaunch(
      kind: DiceTrayKind.manual,
      storage: storage,
      engine: engine,
      characterId: characterId,
      characterName: characterName,
      session: _activeSession(),
    ),
  );
}

Future<void> openCheckDiceTray(
  BuildContext context, {
  required RollStorage storage,
  required CharacterRollSnapshot snapshot,
  required DiceExpression expression,
  required RollContextKind contextKind,
  required String contextName,
  int? characterId,
  String? characterName,
  DiceRollEngine? engine,
}) {
  return showDiceTray(
    context,
    launch: DiceTrayLaunch(
      kind: DiceTrayKind.check,
      storage: storage,
      engine: engine,
      characterId: characterId,
      characterName: characterName,
      session: _activeSession(),
      contextName: contextName,
      checkContextKind: contextKind,
      checkExpression: expression,
      snapshot: snapshot,
    ),
  );
}

Future<void> openWeaponDiceTray(
  BuildContext context, {
  required RollStorage storage,
  required CharacterRollSnapshot snapshot,
  required Map<String, dynamic> weaponRow,
  required String weaponName,
  int? characterId,
  String? characterName,
  bool canSaveSetup = true,
  DiceRollEngine? engine,
}) async {
  final sourceId = (weaponRow['ID'] as num?)?.toInt();
  Map<String, dynamic>? saved;
  if (sourceId != null) {
    saved = await storage.loadRollSetup(RollSetupKind.weapon, sourceId);
  }
  final automatic = buildAutomaticWeaponRollSetup(weaponRow, snapshot);
  final savedSetup = saved == null ? null : WeaponRollSetup.fromJson(saved);
  final savedUsable = savedSetup != null && isWeaponRollSetupUsable(savedSetup);
  final setup = savedUsable
      ? savedSetup
      : (automatic ?? defaultWeaponRollSetup(weaponRow));
  if (!context.mounted) return;
  await showDiceTray(
    context,
    launch: DiceTrayLaunch(
      kind: DiceTrayKind.weapon,
      storage: storage,
      engine: engine,
      characterId: characterId,
      characterName: characterName,
      session: _activeSession(),
      contextName: weaponName,
      weaponSetup: setup,
      automaticWeaponSetup: automatic,
      sourceId: sourceId,
      setupSaved: savedUsable,
      canSaveSetup: canSaveSetup && sourceId != null,
      snapshot: snapshot,
    ),
  );
}

Future<void> openSpellDiceTray(
  BuildContext context, {
  required RollStorage storage,
  required CharacterRollSnapshot snapshot,
  required Map<String, dynamic> spellRow,
  required String spellName,
  int? characterId,
  String? characterName,
  bool canSaveSetup = true,
  DiceRollEngine? engine,
}) async {
  final sourceId = (spellRow['ID'] as num?)?.toInt();
  Map<String, dynamic>? saved;
  if (sourceId != null) {
    saved = await storage.loadRollSetup(RollSetupKind.spell, sourceId);
  }
  final automation = buildSpellRollAutomation(spellRow, snapshot);
  final automaticSetup = automation?.setupAt(automation.baseLevel);
  final automaticAvailable =
      automaticSetup != null && isSpellRollSetupUsable(automaticSetup);
  final savedSetup = saved == null ? null : SpellRollSetup.fromJson(saved);
  final savedUsable = savedSetup != null && isSpellRollSetupUsable(savedSetup);
  final setup = savedUsable
      ? savedSetup
      : (automaticAvailable ? automaticSetup : const SpellRollSetup());
  final initialAction = !setup.attackEnabled && setup.damageEnabled
      ? DiceTrayAction.secondary
      : DiceTrayAction.primary;
  if (!context.mounted) return;
  await showDiceTray(
    context,
    launch: DiceTrayLaunch(
      kind: DiceTrayKind.spell,
      storage: storage,
      engine: engine,
      characterId: characterId,
      characterName: characterName,
      session: _activeSession(),
      contextName: spellName,
      spellSetup: setup,
      automaticSpellSetup: automaticAvailable ? automaticSetup : null,
      spellAutomation: automation,
      sourceId: sourceId,
      setupSaved: savedUsable,
      canSaveSetup: canSaveSetup && sourceId != null,
      snapshot: snapshot,
      initialAction: initialAction,
    ),
  );
}
