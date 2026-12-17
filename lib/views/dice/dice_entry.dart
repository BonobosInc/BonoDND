import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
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
  final setup = saved == null
      ? defaultWeaponRollSetup(weaponRow)
      : WeaponRollSetup.fromJson(saved);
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
      sourceId: sourceId,
      setupSaved: saved != null,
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
  final setup = saved == null
      ? const SpellRollSetup()
      : SpellRollSetup.fromJson(saved);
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
      sourceId: sourceId,
      setupSaved: saved != null,
      canSaveSetup: canSaveSetup && sourceId != null,
      snapshot: snapshot,
      initialAction: initialAction,
    ),
  );
}
