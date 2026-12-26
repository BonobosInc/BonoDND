import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_engine.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:flutter/foundation.dart';

const String kBonusDiceLabel = '@bonus';

enum DiceTrayKind { manual, check, weapon, spell }

enum DiceTrayFilter { all, character, session }

enum DiceTrayAction { primary, secondary }

/// Setup persistence failed before dice could be rolled.
class DiceSetupSaveException implements Exception {
  const DiceSetupSaveException();
}

WeaponRollSetup defaultWeaponRollSetup(Map<String, dynamic> weaponRow) {
  final rawAttribute = (weaponRow['attribute'] ?? '').toString().trim();
  final ability = rawAttribute.toUpperCase();
  final validAbility = abilityStatFields.containsKey(ability) ? ability : null;
  final bonus = int.tryParse(
    (weaponRow['bonus'] ?? '').toString().replaceAll('+', '').trim(),
  );
  final damage = parseDiceFormula((weaponRow['damage'] ?? '').toString());
  return WeaponRollSetup(
    attackAbility: validAbility,
    attackBonus: bonus ?? 0,
    damageBonus: damage.modifier,
    damageGroups: damage.groups,
  );
}

class DiceTrayLaunch {
  const DiceTrayLaunch({
    required this.kind,
    required this.storage,
    this.engine,
    this.characterId,
    this.characterName,
    this.session,
    this.contextName = '',
    this.checkContextKind = RollContextKind.abilityCheck,
    this.checkExpression,
    this.weaponSetup,
    this.spellSetup,
    this.automaticWeaponSetup,
    this.automaticSpellSetup,
    this.spellAutomation,
    this.sourceId,
    this.setupSaved = false,
    this.canSaveSetup = true,
    this.snapshot,
    this.initialAction = DiceTrayAction.primary,
  });

  final DiceTrayKind kind;
  final RollStorage storage;
  final DiceRollEngine? engine;
  final int? characterId;
  final String? characterName;
  final DiceSessionContext? session;
  final String contextName;
  final RollContextKind checkContextKind;
  final DiceExpression? checkExpression;
  final WeaponRollSetup? weaponSetup;
  final SpellRollSetup? spellSetup;
  final WeaponRollSetup? automaticWeaponSetup;
  final SpellRollSetup? automaticSpellSetup;
  final SpellRollAutomation? spellAutomation;
  final int? sourceId;
  final bool setupSaved;
  final bool canSaveSetup;
  final CharacterRollSnapshot? snapshot;
  final DiceTrayAction initialAction;
}

class DiceTrayController extends ChangeNotifier {
  DiceTrayController(this.launch)
    : storage = launch.storage,
      canSaveSetup = launch.canSaveSetup,
      _engine = launch.engine ?? DiceRollEngine(),
      _setupSaved = launch.setupSaved,
      _setupDirty =
          !launch.setupSaved &&
          launch.automaticWeaponSetup == null &&
          launch.automaticSpellSetup == null,
      _weaponSetup = launch.weaponSetup ?? const WeaponRollSetup(),
      _spellSetup = launch.spellSetup ?? const SpellRollSetup(),
      _autoWeaponSetup = launch.automaticWeaponSetup,
      _autoSpellSetup =
          launch.automaticSpellSetup ??
          (launch.spellAutomation?.hasUsableSetup == true
              ? launch.spellAutomation!.setupAt(
                  launch.spellAutomation!.baseLevel,
                )
              : null),
      _spellCastLevel = _resolveInitialSpellCastLevel(launch),
      _baseCheckExpression = launch.checkExpression ?? DiceExpression(),
      _action = launch.initialAction {
    _manualExpression = DiceExpression();
    final session = launch.session;
    _filter = session != null
        ? DiceTrayFilter.session
        : launch.characterId != null
        ? DiceTrayFilter.character
        : DiceTrayFilter.all;
  }

  final DiceTrayLaunch launch;
  final RollStorage storage;
  final bool canSaveSetup;
  final DiceRollEngine _engine;

  DiceExpression _manualExpression = DiceExpression();
  final DiceExpression _baseCheckExpression;
  WeaponRollSetup _weaponSetup;
  SpellRollSetup _spellSetup;
  final WeaponRollSetup? _autoWeaponSetup;
  final SpellRollSetup? _autoSpellSetup;
  int _spellCastLevel;
  DiceTrayAction _action;
  RollMode _mode = RollMode.normal;
  int _situationalModifier = 0;
  final List<DiceGroup> _tempDiceGroups = [];

  static const int historyPageSize = 50;

  bool _isRolling = false;
  bool _historyLoading = false;
  bool _loadingMoreHistory = false;
  bool _setupSaved;
  bool _setupDirty;
  bool _disposed = false;

  DiceTrayFilter _filter = DiceTrayFilter.all;
  List<DiceRollResult> _history = [];
  DiceRollResult? _stageResult;
  DiceRollResult? _unsavedResult;
  String? _expandedHistoryId;
  String? _loadError;
  int _historyNextOffset = 0;
  int _historyTotalCount = 0;
  bool _historyHasMore = false;

  bool get isRolling => _isRolling;
  bool get hasUnsavedResult => _unsavedResult != null;
  bool get historyLoading => _historyLoading;
  bool get loadingMoreHistory => _loadingMoreHistory;
  bool get hasMoreHistory => _historyHasMore;
  bool get setupSaved => _setupSaved;
  bool get setupDirty => _setupDirty;
  bool get hasAutomaticSetup =>
      _autoWeaponSetup != null || _autoSpellSetup != null;
  bool get isAutomaticSetup =>
      hasAutomaticSetup && !_setupSaved && !_setupDirty;
  bool get canResetToAutomatic => _setupSaved && hasAutomaticSetup;
  bool get hasVersatileWeapon =>
      launch.kind == DiceTrayKind.weapon &&
      _weaponSetup.alternateDamageGroups.isNotEmpty;
  bool get weaponTwoHanded => _weaponSetup.twoHanded;
  bool get hasUpcastSelector =>
      launch.kind == DiceTrayKind.spell &&
      (launch.spellAutomation?.hasUpcast ?? false);
  int get spellCastLevel => _spellCastLevel;
  List<int> get spellCastLevels =>
      hasUpcastSelector ? launch.spellAutomation!.castLevels : const [];
  List<String> get spellSaveAbilities => launch.kind == DiceTrayKind.spell
      ? (launch.spellAutomation?.saveAbilities ?? const [])
      : const [];
  int? get spellSaveDc => launch.snapshot?.spellSaveDc;
  DiceTrayAction get action => _action;
  RollMode get mode => _mode;
  int get situationalModifier => _situationalModifier;
  DiceTrayFilter get filter => _filter;
  List<DiceRollResult> get history => List.unmodifiable(_history);
  DiceRollResult? get stageResult => _stageResult;
  String? get expandedHistoryId => _expandedHistoryId;
  String? get loadError => _loadError;
  WeaponRollSetup get weaponSetup => _weaponSetup;
  SpellRollSetup get spellSetup => _spellSetup;

  DiceExpression get manualExpression => _manualExpression;
  List<DiceGroup> get tempDiceGroups => List.unmodifiable(_tempDiceGroups);

  bool get isManual => launch.kind == DiceTrayKind.manual;
  bool get isCheck => launch.kind == DiceTrayKind.check;
  bool get isConfigured => !isManual;

  bool get primaryEnabled {
    switch (launch.kind) {
      case DiceTrayKind.manual:
      case DiceTrayKind.check:
      case DiceTrayKind.weapon:
        return true;
      case DiceTrayKind.spell:
        return _spellSetup.attackEnabled;
    }
  }

  bool get secondaryEnabled {
    switch (launch.kind) {
      case DiceTrayKind.manual:
      case DiceTrayKind.check:
        return false;
      case DiceTrayKind.weapon:
        return _weaponSetup.damageGroups.isNotEmpty;
      case DiceTrayKind.spell:
        return _spellSetup.damageEnabled && _spellSetup.damageGroups.isNotEmpty;
    }
  }

  DiceExpression _rootExpression({
    DiceTrayAction? actionOverride,
    bool ignoreTemporary = false,
    bool critical = false,
  }) {
    final selectedAction = actionOverride ?? _action;
    DiceExpression base;
    switch (launch.kind) {
      case DiceTrayKind.manual:
        base = _manualExpression;
      case DiceTrayKind.check:
        base = _baseCheckExpression;
      case DiceTrayKind.weapon:
        final snapshot = launch.snapshot;
        if (snapshot == null) return DiceExpression();
        base = selectedAction == DiceTrayAction.primary
            ? snapshot.weaponAttack(_weaponSetup)
            : snapshot.weaponDamage(_weaponSetup);
      case DiceTrayKind.spell:
        final snapshot = launch.snapshot;
        if (snapshot == null) return DiceExpression();
        base = selectedAction == DiceTrayAction.primary
            ? snapshot.spellAttack()
            : snapshot.spellDamage(_spellSetup);
    }
    if (critical) base = doubleDiceForCritical(base);
    if (ignoreTemporary) return base;
    final groups = List<DiceGroup>.from(base.groups)..addAll(_tempDiceGroups);
    final sources = List<RollModifierSource>.from(base.modifierSources);
    if (_situationalModifier != 0) {
      sources.add(
        RollModifierSource(key: 'situational', value: _situationalModifier),
      );
    }
    return DiceExpression(groups: groups, modifierSources: sources);
  }

  DiceExpression get currentExpression => _rootExpression();

  bool get canRoll =>
      !_isRolling &&
      !currentExpression.isEmpty &&
      currentExpression.totalDice <= kMaxDicePerRoll &&
      _actionEnabled(_action);

  bool _actionEnabled(DiceTrayAction action) {
    if (action == DiceTrayAction.primary) return primaryEnabled;
    return secondaryEnabled;
  }

  bool get modeAllowed {
    if (!currentExpression.supportsRollMode) return false;
    switch (launch.kind) {
      case DiceTrayKind.manual:
      case DiceTrayKind.check:
        return true;
      case DiceTrayKind.weapon:
      case DiceTrayKind.spell:
        return _action == DiceTrayAction.primary;
    }
  }

  RollMode get effectiveMode => modeAllowed ? _mode : RollMode.normal;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void setManualDie(DiceType type, int count) {
    final next = List<DiceGroup>.from(_manualExpression.groups);
    final index = next.indexWhere((group) => group.type == type);
    final newCount = count.clamp(0, kMaxDicePerRoll);
    if (newCount == 0) {
      if (index >= 0) next.removeAt(index);
    } else if (index >= 0) {
      next[index] = next[index].copyWith(count: newCount);
    } else {
      next.add(DiceGroup(type: type, count: newCount));
    }
    _manualExpression = DiceExpression(
      groups: next,
      modifierSources: _manualExpression.modifierSources,
    );
    if (!currentExpression.supportsRollMode) _mode = RollMode.normal;
    _notify();
  }

  void setManualModifier(int value) {
    _manualExpression = _manualExpression.withModifierKey(
      'modifier',
      value,
      replace: true,
    );
    _notify();
  }

  void resetManual() {
    _manualExpression = DiceExpression();
    _mode = RollMode.normal;
    _notify();
  }

  void setMode(RollMode value) {
    if (value != RollMode.normal && !modeAllowed) return;
    _mode = value;
    _notify();
  }

  void setSituationalModifier(int value) {
    _situationalModifier = value.clamp(-999, 999);
    _notify();
  }

  void addTempDie(DiceType type) {
    final index = _tempDiceGroups.indexWhere((group) => group.type == type);
    if (index >= 0) {
      if (currentExpression.totalDice >= kMaxDicePerRoll) return;
      _tempDiceGroups[index] = _tempDiceGroups[index].copyWith(
        count: _tempDiceGroups[index].count + 1,
      );
    } else {
      if (currentExpression.totalDice >= kMaxDicePerRoll) return;
      _tempDiceGroups.add(
        DiceGroup(type: type, count: 1, label: kBonusDiceLabel),
      );
    }
    if (!currentExpression.supportsRollMode) _mode = RollMode.normal;
    _notify();
  }

  void removeTempDie(DiceType type) {
    final index = _tempDiceGroups.indexWhere((group) => group.type == type);
    if (index < 0) return;
    final count = _tempDiceGroups[index].count - 1;
    if (count <= 0) {
      _tempDiceGroups.removeAt(index);
    } else {
      _tempDiceGroups[index] = _tempDiceGroups[index].copyWith(count: count);
    }
    _notify();
  }

  void clearTemporaryAdjustments() {
    _tempDiceGroups.clear();
    _situationalModifier = 0;
    _notify();
  }

  void setAction(DiceTrayAction value) {
    if (value == DiceTrayAction.secondary && !secondaryEnabled) return;
    if (value == DiceTrayAction.primary && !primaryEnabled) return;
    _action = value;
    _mode = RollMode.normal;
    _notify();
  }

  void _markSetupChanged() {
    _setupDirty = true;
    _notify();
  }

  void updateWeaponSetup(WeaponRollSetup setup) {
    _weaponSetup = setup;
    _markSetupChanged();
  }

  void setWeaponTwoHanded(bool twoHanded) {
    if (launch.kind != DiceTrayKind.weapon) return;
    final setup = _weaponSetup;
    if (setup.alternateDamageGroups.isEmpty) return;
    if (setup.twoHanded == twoHanded) return;
    _weaponSetup = setup.copyWith(
      damageGroups: setup.alternateDamageGroups,
      alternateDamageGroups: setup.damageGroups,
      damageBonus: setup.alternateDamageBonus,
      alternateDamageBonus: setup.damageBonus,
      twoHanded: twoHanded,
    );
    if (_setupSaved) _setupDirty = true;
    _notify();
  }

  void setSpellCastLevel(int level) {
    if (launch.kind != DiceTrayKind.spell) return;
    final automation = launch.spellAutomation;
    if (automation == null || !automation.hasUpcast) return;
    if (level < automation.baseLevel || level > 9) return;
    if (level == _spellCastLevel) return;
    final oldAuto = automation.setupAt(_spellCastLevel);
    final newAuto = automation.setupAt(level);
    if (isAutomaticSetup) {
      _spellSetup = newAuto.copyWith(castLevel: level);
    } else {
      final current = _spellSetup;
      final groups = _applySetupDiceDelta(
        current.damageGroups,
        oldAuto.damageGroups,
        newAuto.damageGroups,
      );
      _spellSetup = current.copyWith(
        damageGroups: groups,
        damageBonus:
            current.damageBonus + newAuto.damageBonus - oldAuto.damageBonus,
        damageEnabled: current.damageEnabled && groups.isNotEmpty,
        castLevel: level,
      );
      _setupDirty = true;
    }
    _spellCastLevel = level;
    _notify();
  }

  static List<DiceGroup> _applySetupDiceDelta(
    List<DiceGroup> current,
    List<DiceGroup> oldAuto,
    List<DiceGroup> newAuto,
  ) {
    int countFor(List<DiceGroup> groups, DiceType type) => groups
        .where((group) => group.type == type)
        .fold(0, (sum, group) => sum + group.count);
    final result = <DiceGroup>[];
    for (final type in DiceType.values) {
      final count =
          countFor(current, type) -
          countFor(oldAuto, type) +
          countFor(newAuto, type);
      if (count > 0) result.add(DiceGroup(type: type, count: count));
    }
    return result;
  }

  void _normalizeAction() {
    if (!primaryEnabled && secondaryEnabled) {
      _action = DiceTrayAction.secondary;
    } else if (!secondaryEnabled && primaryEnabled) {
      _action = DiceTrayAction.primary;
    }
  }

  void updateSpellSetup(SpellRollSetup setup) {
    _spellSetup = setup;
    _normalizeAction();
    _markSetupChanged();
  }

  void addSetupDamageDie(DiceType type) {
    if (launch.kind == DiceTrayKind.weapon) {
      final groups = List<DiceGroup>.from(_weaponSetup.damageGroups);
      final index = groups.indexWhere((group) => group.type == type);
      if (index >= 0) {
        groups[index] = groups[index].copyWith(count: groups[index].count + 1);
      } else {
        groups.add(DiceGroup(type: type, count: 1));
      }
      _weaponSetup = _weaponSetup.copyWith(damageGroups: groups);
    } else if (launch.kind == DiceTrayKind.spell) {
      final groups = List<DiceGroup>.from(_spellSetup.damageGroups);
      final index = groups.indexWhere((group) => group.type == type);
      if (index >= 0) {
        groups[index] = groups[index].copyWith(count: groups[index].count + 1);
      } else {
        groups.add(DiceGroup(type: type, count: 1));
      }
      _spellSetup = _spellSetup.copyWith(damageGroups: groups);
    }
    _normalizeAction();
    _markSetupChanged();
  }

  void removeSetupDamageDie(DiceType type) {
    if (launch.kind == DiceTrayKind.weapon) {
      final groups = List<DiceGroup>.from(_weaponSetup.damageGroups);
      final index = groups.indexWhere((group) => group.type == type);
      if (index < 0) return;
      final count = groups[index].count - 1;
      if (count <= 0) {
        groups.removeAt(index);
      } else {
        groups[index] = groups[index].copyWith(count: count);
      }
      _weaponSetup = _weaponSetup.copyWith(damageGroups: groups);
    } else if (launch.kind == DiceTrayKind.spell) {
      final groups = List<DiceGroup>.from(_spellSetup.damageGroups);
      final index = groups.indexWhere((group) => group.type == type);
      if (index < 0) return;
      final count = groups[index].count - 1;
      if (count <= 0) {
        groups.removeAt(index);
      } else {
        groups[index] = groups[index].copyWith(count: count);
      }
      _spellSetup = _spellSetup.copyWith(damageGroups: groups);
    }
    _normalizeAction();
    _markSetupChanged();
  }

  Future<void> saveSetupIfNeeded({bool includeAutomatic = false}) async {
    if ((!_setupDirty && !(includeAutomatic && isAutomaticSetup)) ||
        !canSaveSetup ||
        launch.sourceId == null) {
      return;
    }
    final kind = launch.kind == DiceTrayKind.weapon
        ? RollSetupKind.weapon
        : RollSetupKind.spell;
    final config = launch.kind == DiceTrayKind.weapon
        ? _weaponSetup.toJson()
        : _spellSetup.copyWith(castLevel: _spellCastLevel).toJson();
    await storage.saveRollSetup(kind, launch.sourceId!, config);
    if (launch.kind == DiceTrayKind.spell) {
      _spellSetup = _spellSetup.copyWith(castLevel: _spellCastLevel);
    }
    _setupSaved = true;
    _setupDirty = false;
    _notify();
  }

  Future<void> resetSetupToAutomatic() async {
    if (_isRolling || !canResetToAutomatic) return;
    final sourceId = launch.sourceId;
    final kind = launch.kind == DiceTrayKind.weapon
        ? RollSetupKind.weapon
        : RollSetupKind.spell;
    if (sourceId != null) {
      await storage.deleteRollSetup(kind, sourceId);
    }
    if (launch.kind == DiceTrayKind.weapon && _autoWeaponSetup != null) {
      _weaponSetup = _autoWeaponSetup;
    } else if (launch.kind == DiceTrayKind.spell && _autoSpellSetup != null) {
      _spellSetup = _autoSpellSetup;
      _spellCastLevel = launch.spellAutomation?.baseLevel ?? 0;
    }
    _setupSaved = false;
    _setupDirty = false;
    _normalizeAction();
    _notify();
  }

  int? get _scopeCharacterId => _filter == DiceTrayFilter.character
      ? launch.characterId
      : null;
  String? get _scopeSessionId =>
      _filter == DiceTrayFilter.session ? launch.session?.id : null;

  bool _matchesActiveFilter(DiceRollResult result) {
    switch (_filter) {
      case DiceTrayFilter.all:
        return true;
      case DiceTrayFilter.character:
        return result.characterId == launch.characterId;
      case DiceTrayFilter.session:
        return result.sessionId == launch.session?.id;
    }
  }

  Future<void> loadHistory({DiceTrayFilter? filter}) async {
    if (filter != null) _filter = filter;
    _historyLoading = true;
    _loadError = null;
    _notify();
    try {
      final characterId = _scopeCharacterId;
      final sessionId = _scopeSessionId;
      final rows = await storage.loadRollResults(
        characterId: characterId,
        sessionId: sessionId,
        limit: historyPageSize,
        offset: 0,
      );
      final total = await storage.countRollResults(
        characterId: characterId,
        sessionId: sessionId,
      );
      _history = rows;
      _stageResult = rows.isEmpty ? null : rows.first;
      _expandedHistoryId = null;
      _historyNextOffset = rows.length;
      _historyTotalCount = total;
      _historyHasMore = rows.isNotEmpty && _historyNextOffset < total;
    } catch (_) {
      _loadError = 'load';
      _history = [];
      _stageResult = null;
      _historyNextOffset = 0;
      _historyTotalCount = 0;
      _historyHasMore = false;
    } finally {
      _historyLoading = false;
      _notify();
    }
  }

  Future<void> loadMoreHistory() async {
    if (_historyLoading || _loadingMoreHistory || !_historyHasMore) return;
    _loadingMoreHistory = true;
    _loadError = null;
    _notify();
    try {
      final characterId = _scopeCharacterId;
      final sessionId = _scopeSessionId;
      final rows = await storage.loadRollResults(
        characterId: characterId,
        sessionId: sessionId,
        limit: historyPageSize,
        offset: _historyNextOffset,
      );
      final existingIds = _history.map((row) => row.id).toSet();
      final fresh = rows
          .where((row) => !existingIds.contains(row.id))
          .toList(growable: false);
      if (fresh.isNotEmpty) {
        _history = [..._history, ...fresh];
      }
      _historyNextOffset += rows.length;
      final total = await storage.countRollResults(
        characterId: characterId,
        sessionId: sessionId,
      );
      _historyTotalCount = total;
      _historyHasMore = rows.isNotEmpty && _historyNextOffset < total;
    } catch (_) {
      _loadError = 'load';
    } finally {
      _loadingMoreHistory = false;
      _notify();
    }
  }

  Future<void> selectFilter(DiceTrayFilter value) async {
    if (value == _filter) return;
    await loadHistory(filter: value);
  }

  bool get canFilterCharacter => launch.characterId != null;
  bool get canFilterSession => launch.session != null;

  List<DiceRollResult> get earlierHistory => _history
      .where((row) => row.id != _stageResult?.id)
      .toList(growable: false);

  void toggleHistory(String id) {
    _expandedHistoryId = _expandedHistoryId == id ? null : id;
    _notify();
  }

  void _recordPersistedResult(DiceRollResult result) {
    if (!_matchesActiveFilter(result)) return;
    _historyNextOffset++;
    _historyTotalCount++;
    _historyHasMore = _historyNextOffset < _historyTotalCount;
  }

  Future<void> _publishResult(DiceRollResult result) async {
    _stageResult = result;
    _expandedHistoryId = null;
    if (!_history.any((row) => row.id == result.id)) {
      _history = [result, ..._history];
    }
    // Show the result immediately; history persistence happens afterwards.
    _isRolling = false;
    _notify();
    try {
      await storage.saveRollResult(result);
      _recordPersistedResult(result);
      if (_unsavedResult?.id == result.id) _unsavedResult = null;
    } catch (_) {
      _unsavedResult = result;
    }
    _notify();
  }

  Future<bool> retrySaveUnsavedResult() async {
    final result = _unsavedResult;
    if (result == null) return true;
    try {
      await storage.saveRollResult(result);
      _recordPersistedResult(result);
      _unsavedResult = null;
      _notify();
      return true;
    } catch (_) {
      _notify();
      return false;
    }
  }

  Future<DiceRollResult> rollCurrent() async {
    if (_isRolling) return _stageResult!;
    _isRolling = true;
    _notify();
    try {
      try {
        await saveSetupIfNeeded();
      } catch (_) {
        throw const DiceSetupSaveException();
      }
      final expression = currentExpression;
      final mode = effectiveMode;
      final meta = _metaForCurrentAction();
      final result = _engine.roll(
        expression: expression,
        contextKind: meta.contextKind,
        contextName: meta.contextName,
        mode: mode,
        characterId: launch.characterId,
        characterName: launch.characterName,
        sessionId: launch.session?.id,
        sessionName: launch.session?.name,
        sourceKind: meta.sourceKind,
        sourceId: meta.sourceId,
      );
      await _publishResult(result);
      return result;
    } finally {
      _isRolling = false;
      _notify();
    }
  }

  _RollMeta _metaForCurrentAction() {
    switch (launch.kind) {
      case DiceTrayKind.manual:
        return const _RollMeta(RollContextKind.custom, '');
      case DiceTrayKind.check:
        return _RollMeta(launch.checkContextKind, launch.contextName);
      case DiceTrayKind.weapon:
        return _RollMeta(
          _action == DiceTrayAction.primary
              ? RollContextKind.weaponAttack
              : RollContextKind.weaponDamage,
          launch.contextName,
          sourceKind: RollSetupKind.weapon,
          sourceId: launch.sourceId,
        );
      case DiceTrayKind.spell:
        return _RollMeta(
          _action == DiceTrayAction.primary
              ? RollContextKind.spellAttack
              : RollContextKind.spellDamage,
          launch.contextName,
          sourceKind: RollSetupKind.spell,
          sourceId: launch.sourceId,
        );
    }
  }

  bool get canRollCriticalDamage {
    final result = _stageResult;
    if (result == null || result.attackOutcome != RollAttackOutcome.natural20) {
      return false;
    }
    if (result.sourceKind != RollSetupKind.weapon &&
        result.sourceKind != RollSetupKind.spell) {
      return false;
    }
    final damage = _rootExpression(
      actionOverride: DiceTrayAction.secondary,
      ignoreTemporary: true,
      critical: true,
    );
    return !damage.isEmpty && damage.totalDice <= kMaxDicePerRoll;
  }

  Future<DiceRollResult?> rollCriticalDamage() async {
    if (_isRolling || !canRollCriticalDamage) return null;
    _isRolling = true;
    _notify();
    try {
      final expression = _rootExpression(
        actionOverride: DiceTrayAction.secondary,
        ignoreTemporary: true,
        critical: true,
      );
      final kind = launch.kind == DiceTrayKind.weapon
          ? RollContextKind.weaponDamage
          : RollContextKind.spellDamage;
      final sourceKind = launch.kind == DiceTrayKind.weapon
          ? RollSetupKind.weapon
          : RollSetupKind.spell;
      final result = _engine.roll(
        expression: expression,
        contextKind: kind,
        contextName: launch.contextName,
        mode: RollMode.normal,
        characterId: launch.characterId,
        characterName: launch.characterName,
        sessionId: launch.session?.id,
        sessionName: launch.session?.name,
        sourceKind: sourceKind,
        sourceId: launch.sourceId,
        isCritical: true,
      );
      await _publishResult(result);
      return result;
    } finally {
      _isRolling = false;
      _notify();
    }
  }

  Future<DiceRollResult?> repeatRoll(DiceRollResult previous) async {
    if (_isRolling) return null;
    _isRolling = true;
    _notify();
    try {
      final currentSession = launch.session;
      final result = _engine.roll(
        expression: previous.expression,
        contextKind: previous.contextKind,
        contextName: previous.contextName,
        mode: previous.mode,
        characterId: previous.characterId,
        characterName: previous.characterName,
        sessionId: currentSession?.id,
        sessionName: currentSession?.name,
        sourceKind: previous.sourceKind,
        sourceId: previous.sourceId,
        isCritical: previous.isCritical,
      );
      await _publishResult(result);
      return result;
    } finally {
      _isRolling = false;
      _notify();
    }
  }

  Future<void> clearActiveHistory() async {
    final scope = _filter;
    await storage.clearRollResults(
      all: scope == DiceTrayFilter.all,
      characterId: scope == DiceTrayFilter.character
          ? launch.characterId
          : null,
      sessionId: scope == DiceTrayFilter.session ? launch.session?.id : null,
    );
    _history = [];
    _stageResult = null;
    _unsavedResult = null;
    _expandedHistoryId = null;
    _historyNextOffset = 0;
    _historyTotalCount = 0;
    _historyHasMore = false;
    await loadHistory(filter: scope);
  }

  int get activeHistoryCount {
    final unsaved = _unsavedResult;
    return _historyTotalCount +
        (unsaved != null && _matchesActiveFilter(unsaved) ? 1 : 0);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

int _resolveInitialSpellCastLevel(DiceTrayLaunch launch) {
  final automation = launch.spellAutomation;
  final base = automation?.baseLevel ?? 0;
  if (automation == null || !automation.hasUpcast) return base;
  final savedLevel = launch.spellSetup?.castLevel;
  if (savedLevel != null && savedLevel >= base && savedLevel <= 9) {
    return savedLevel;
  }
  final setup = launch.spellSetup;
  if (launch.setupSaved && setup != null) {
    for (final level in automation.castLevels.reversed) {
      if (_spellSetupsMatch(setup, automation.setupAt(level))) return level;
    }
  }
  return base;
}

bool _spellSetupsMatch(SpellRollSetup a, SpellRollSetup b) {
  if (a.attackEnabled != b.attackEnabled ||
      a.damageEnabled != b.damageEnabled ||
      a.damageBonus != b.damageBonus ||
      a.addSpellcastingModifier != b.addSpellcastingModifier ||
      a.damageGroups.length != b.damageGroups.length) {
    return false;
  }
  final counts = <String, int>{};
  for (final group in a.damageGroups) {
    final key = '${group.type.id}:${group.label ?? ''}';
    counts[key] = (counts[key] ?? 0) + group.count;
  }
  for (final group in b.damageGroups) {
    final key = '${group.type.id}:${group.label ?? ''}';
    final remaining = (counts[key] ?? 0) - group.count;
    if (remaining < 0) return false;
    counts[key] = remaining;
  }
  return counts.values.every((count) => count == 0);
}

class _RollMeta {
  const _RollMeta(
    this.contextKind,
    this.contextName, {
    this.sourceKind,
    this.sourceId,
  });

  final RollContextKind contextKind;
  final String contextName;
  final RollSetupKind? sourceKind;
  final int? sourceId;
}
