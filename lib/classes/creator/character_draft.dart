import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_weapon.dart';

enum CreatorStepId {
  identity,
  origin,
  feat,
  abilities,
  skills,
  spells,
  equipment,
  hitPoints,
  review,
}

class CharacterCreationRequest {
  final String name;
  final int level;
  final RaceData race;
  final ClassData classData;
  final BackgroundData background;
  final FeatData? feat;
  final List<FeatData> grantedFeats;
  final Map<String, int> abilityScores;
  final int hp;
  final Map<String, bool> skillProficiencies;
  final Map<String, bool> skillExpertise;
  final Map<String, bool> savingThrows;
  final List<SpellData> spells;
  final List<EquipmentLine> equipment;
  final EquipmentCurrency currency;
  final Set<String> toolProficiencies;
  final Set<String> languageProficiencies;
  final Set<String> armorProficiencies;
  final Set<String> weaponProficiencies;
  final List<String> manualNotes;

  const CharacterCreationRequest({
    required this.name,
    required this.level,
    required this.race,
    required this.classData,
    required this.background,
    required this.feat,
    required this.grantedFeats,
    required this.abilityScores,
    required this.hp,
    required this.skillProficiencies,
    required this.skillExpertise,
    required this.savingThrows,
    required this.spells,
    required this.equipment,
    required this.currency,
    required this.toolProficiencies,
    required this.languageProficiencies,
    required this.armorProficiencies,
    required this.weaponProficiencies,
    required this.manualNotes,
  });
}

class EquipmentLine {
  final ItemData item;
  final int quantity;
  final bool custom;
  final bool manual;

  const EquipmentLine({
    required this.item,
    this.quantity = 1,
    this.custom = false,
    this.manual = false,
  });
}

class ResolvedFeat {
  final String key;
  final FeatData data;
  final String displayName;
  final String? preset;
  final bool grantedByBackground;

  const ResolvedFeat({
    required this.key,
    required this.data,
    required this.displayName,
    this.preset,
    this.grantedByBackground = false,
  });
}

class ManualCheckItem {
  final String id;
  final String title;
  final String description;

  const ManualCheckItem({
    required this.id,
    required this.title,
    required this.description,
  });
}

class ProficiencyDecision {
  final String id;
  final String sourceTitle;
  final String kind;
  final int count;
  final List<String> options;

  const ProficiencyDecision({
    required this.id,
    required this.sourceTitle,
    required this.kind,
    required this.count,
    required this.options,
  });
}

class SpellQuotaView {
  final String id;
  final String sourceId;
  final String sourceTitle;
  final String title;
  final int min;
  final int? max;
  final bool exact;
  final bool isCantrip;
  final List<SpellData> eligible;
  final List<SpellData> selected;
  final String? note;

  const SpellQuotaView({
    required this.id,
    required this.sourceId,
    required this.sourceTitle,
    required this.title,
    required this.min,
    required this.max,
    required this.exact,
    required this.isCantrip,
    required this.eligible,
    required this.selected,
    this.note,
  });

  bool get hasDuplicateNames {
    final names = selected.map((s) => s.name.trim().toLowerCase()).toList();
    return names.toSet().length != names.length;
  }

  /// True when the compendium simply has nothing to choose for a required
  /// quota. The wizard treats this as a data problem, not a user error.
  bool get hasNoEligibleData => eligible.isEmpty && min > 0;

  bool get satisfied {
    if (hasNoEligibleData) return true;
    if (selected.length < min) return false;
    if (max != null && selected.length > max!) return false;
    if (hasDuplicateNames) return false;
    final ids = eligible.map((s) => s.id).toSet();
    return selected.every((s) => ids.contains(s.id));
  }
}

class SpellGrantGroupView {
  final String id;
  final String title;
  final List<CreatorSpellGrant> grants;
  final bool locked;
  final int? selectedIndex;

  const SpellGrantGroupView({
    required this.id,
    required this.title,
    required this.grants,
    required this.locked,
    required this.selectedIndex,
  });
}

class FlexiblePromptView {
  final String key;
  final String sourceTitle;
  final FlexibleEquipment flexible;
  final List<ItemData> selected;

  const FlexiblePromptView({
    required this.key,
    required this.sourceTitle,
    required this.flexible,
    required this.selected,
  });
}

class EquipmentGroupView {
  final String groupKey;
  final String sourceTitle;
  final EquipmentGroup group;

  const EquipmentGroupView({
    required this.groupKey,
    required this.sourceTitle,
    required this.group,
  });
}

class FeatAbilityBonusView {
  final String key;
  final String title;
  final List<AbilityChoice> patterns;
  final int selectedPatternIndex;
  final Map<int, String?> assignments;

  const FeatAbilityBonusView({
    required this.key,
    required this.title,
    required this.patterns,
    required this.selectedPatternIndex,
    required this.assignments,
  });

  AbilityChoice get pattern =>
      patterns[selectedPatternIndex.clamp(0, patterns.length - 1)];
}

class StandardSwapNotice {
  final String ability;
  final int value;
  final String otherAbility;
  final int otherValue;

  const StandardSwapNotice({
    required this.ability,
    required this.value,
    required this.otherAbility,
    required this.otherValue,
  });
}

class _FeatEffects {
  final CreatorMechanics mechanics;
  final String key;
  final String displayName;
  final String? preset;
  final FeatData data;
  final bool isOrigin;

  const _FeatEffects({
    required this.mechanics,
    required this.key,
    required this.displayName,
    required this.preset,
    required this.data,
    required this.isOrigin,
  });
}

/// Complete in-memory state and rules for the guided Character Creator.
class CharacterDraft extends ChangeNotifier {
  CharacterDraft({
    required this.allFeats,
    required this.allSpells,
    required this.allItems,
    required Iterable<String> existingProfileNames,
    Random? random,
  }) : _existingNames = existingProfileNames
           .map((e) => e.trim().toLowerCase())
           .toSet(),
       _random = random ?? Random() {
    _resetAbilityBase('standard');
  }

  final List<FeatData> allFeats;
  final List<SpellData> allSpells;
  final List<ItemData> allItems;
  final Set<String> _existingNames;
  final Random _random;

  // Identity
  String name = '';
  int level = 1;

  // Origin / feat
  RaceData? race;
  ClassData? classData;
  BackgroundData? background;
  FeatData? feat;

  // Navigation
  CreatorStepId currentStep = CreatorStepId.identity;
  final Set<CreatorStepId> completedSteps = {};
  final Set<CreatorStepId> skippedOptional = {};

  // Ability scores
  String abilityMethod = 'standard';
  final Map<String, int?> baseScores = {};
  List<int> rolledValues = [];
  final Map<String, int?> rolledAssignments = {};
  bool customizeBonuses = false;
  StandardSwapNotice? standardSwapNotice;
  bool _standardArrayCustomized = false;
  int primaryPatternIndex = 0;
  final Map<int, String?> primaryAssignments = {};
  final Map<String, int> featPatternIndexes = {};
  final Map<String, Map<int, String?>> featAssignments = {};
  Map<String, int>? _completedAbilityScores;

  // Skills / proficiencies
  final Set<String> classSkillSelections = {};
  final Map<String, List<String>> decisionSelections = {};
  final Set<String> selectedLanguages = {};
  final Set<String> selectedTools = {};
  final Set<String> selectedArmor = {};
  final Set<String> selectedWeapons = {};

  // Spells
  final Map<String, List<SpellData>> spellSelections = {};
  final Map<String, int?> spellVariantSelections = {};
  final Map<String, String?> spellAbilitySelections = {};

  // Equipment
  final List<ItemData> manualItems = [];
  final Map<String, String> loadoutSelections = {};
  final Map<String, List<ItemData>> flexibleSelections = {};

  // Hit points
  String hpMethod = 'median';
  List<int> rolledHpParts = [];
  int? hpCustomValue;

  // Manual checklist / invalidation
  final Map<String, bool> manualChecks = {};
  List<CreatorStepId> _pendingAffected = const [];
  VoidCallback? _pendingChange;

  // -------------------------------------------------------------------------
  // Navigation
  // -------------------------------------------------------------------------

  int get maxLevel => _maxLevelForClass(classData);

  int _maxLevelForClass(ClassData? cls) {
    if (cls == null || cls.autolevels.isEmpty) return 20;
    var maxValue = 1;
    for (final al in cls.autolevels) {
      final parsed = int.tryParse(al.level.trim());
      if (parsed != null && parsed > maxValue) maxValue = parsed;
    }
    return maxValue.clamp(1, 20);
  }

  bool wouldClampLevelForClass(ClassData newClass) =>
      level > _maxLevelForClass(newClass);

  int maxLevelForClass(ClassData cls) => _maxLevelForClass(cls);

  List<CreatorStepId> get visibleSteps {
    return [
      CreatorStepId.identity,
      CreatorStepId.origin,
      CreatorStepId.feat,
      CreatorStepId.abilities,
      CreatorStepId.skills,
      if (_spellStepApplies) CreatorStepId.spells,
      CreatorStepId.equipment,
      CreatorStepId.hitPoints,
      CreatorStepId.review,
    ];
  }

  int get currentStepIndex {
    final steps = visibleSteps;
    final idx = steps.indexOf(currentStep);
    return idx < 0 ? 0 : idx;
  }

  int get stepNumber => currentStepIndex + 1;
  int get stepCount => visibleSteps.length;

  bool get isFirstStep => currentStepIndex == 0;

  CreatorStepId? get nextStep {
    final steps = visibleSteps;
    final idx = steps.indexOf(currentStep);
    if (idx < 0 || idx >= steps.length - 1) return null;
    return steps[idx + 1];
  }

  CreatorStepId? get previousStep {
    final steps = visibleSteps;
    final idx = steps.indexOf(currentStep);
    if (idx <= 0) return null;
    return steps[idx - 1];
  }

  bool isStepReachable(CreatorStepId step) {
    if (step == CreatorStepId.review) return allStepsComplete;
    final steps = visibleSteps;
    var firstIncompleteSeen = false;
    for (final s in steps) {
      if (s == CreatorStepId.review) continue;
      if (!completedSteps.contains(s)) {
        firstIncompleteSeen = true;
        if (s == step) return true;
      } else if (s == step) {
        return true;
      }
      if (firstIncompleteSeen && s != step) {
        // The first incomplete step is reachable; steps after it are not.
        if (steps.indexOf(step) > steps.indexOf(s)) return false;
      }
    }
    return false;
  }

  bool get isDirty {
    return name.trim().isNotEmpty ||
        race != null ||
        classData != null ||
        background != null ||
        feat != null ||
        completedSteps.isNotEmpty ||
        manualItems.isNotEmpty ||
        loadoutSelections.isNotEmpty;
  }

  // -------------------------------------------------------------------------
  // Safe accessors for pickers
  // -------------------------------------------------------------------------

  CreatorMechanics get raceMechanics =>
      race == null ? const CreatorMechanics() : CreatorMechanics.forRace(race!);
  CreatorMechanics get backgroundMechanics => background == null
      ? const CreatorMechanics()
      : CreatorMechanics.forBackground(background!);
  CreatorMechanics get classMechanics => classData == null
      ? const CreatorMechanics()
      : CreatorMechanics.forClass(classData!);

  List<ResolvedFeat> get originFeatSources {
    final bg = background;
    if (bg == null) return const [];
    final result = <ResolvedFeat>[];
    for (var i = 0; i < backgroundMechanics.originFeats.length; i++) {
      final ref = backgroundMechanics.originFeats[i];
      FeatData? match;
      for (final candidate in allFeats) {
        if (candidate.name.toLowerCase() != ref.name.toLowerCase()) continue;
        final src = candidate.meta?.source ?? '';
        if (ref.source.isEmpty || src.equalsIgnoreCase(ref.source)) {
          match = candidate;
          break;
        }
        match ??= candidate;
      }
      if (match != null) {
        result.add(
          ResolvedFeat(
            key: 'origin$i',
            data: match,
            displayName: ref.displayName,
            preset: ref.preset,
            grantedByBackground: true,
          ),
        );
      }
    }
    return result;
  }

  ResolvedFeat? get chosenFeatSource {
    final f = feat;
    if (f == null) return null;
    return ResolvedFeat(key: 'feat', data: f, displayName: f.name);
  }

  List<_FeatEffects> get _featEffects {
    final result = <_FeatEffects>[];
    for (final resolved in originFeatSources) {
      result.add(
        _FeatEffects(
          mechanics: CreatorMechanics.forFeat(resolved.data),
          key: resolved.key,
          displayName: resolved.displayName,
          preset: resolved.preset,
          data: resolved.data,
          isOrigin: true,
        ),
      );
    }
    final chosen = chosenFeatSource;
    if (chosen != null) {
      result.add(
        _FeatEffects(
          mechanics: CreatorMechanics.forFeat(chosen.data),
          key: chosen.key,
          displayName: chosen.displayName,
          preset: null,
          data: chosen.data,
          isOrigin: false,
        ),
      );
    }
    return result;
  }

  // -------------------------------------------------------------------------
  // Identity
  // -------------------------------------------------------------------------

  String? get nameError {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'nameRequired';
    if (trimmed.length > 80) return 'nameTooLong';
    if (_existingNames.contains(trimmed.toLowerCase())) return 'nameExists';
    return null;
  }

  bool get identityValid =>
      nameError == null && level >= 1 && level <= maxLevel;

  void setName(String value) {
    if (name == value) return;
    name = value;
    notifyListeners();
  }

  List<CreatorStepId> requestLevelChange(int value) {
    if (value == level || value < 1 || value > maxLevel) return const [];
    final affected = <CreatorStepId>[];
    if (completedSteps.contains(CreatorStepId.hitPoints)) {
      affected.add(CreatorStepId.hitPoints);
    }
    if (completedSteps.contains(CreatorStepId.spells) &&
        (_classSpellSourceSummary()?.levelDepends ?? false)) {
      affected.add(CreatorStepId.spells);
    }
    if (affected.isEmpty) {
      _applyLevel(value);
      return const [];
    }
    _stageChange(affected, () => _applyLevel(value));
    return List.unmodifiable(affected);
  }

  void _applyLevel(int value) {
    level = value;
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Pending invalidation
  // -------------------------------------------------------------------------

  List<CreatorStepId> get pendingAffectedSteps => _pendingAffected;
  bool get hasPendingChange => _pendingChange != null;

  void _stageChange(List<CreatorStepId> affected, VoidCallback apply) {
    _pendingAffected = affected.toSet().toList();
    _pendingChange = apply;
  }

  void cancelPendingChange() {
    _pendingChange = null;
    _pendingAffected = const [];
    // Rebuild controls that optimistically displayed the pending value (for
    // example the level dropdown) so they show the reverted state again.
    notifyListeners();
  }

  void confirmPendingChange() {
    final change = _pendingChange;
    final affected = List<CreatorStepId>.from(_pendingAffected);
    _pendingChange = null;
    _pendingAffected = const [];
    if (change == null) return;
    change();
    for (final step in affected) {
      _clearStepState(step);
      completedSteps.remove(step);
      skippedOptional.remove(step);
    }
    _pruneSkillSelections();
    notifyListeners();
  }

  void _clearStepState(CreatorStepId step) {
    switch (step) {
      case CreatorStepId.identity:
        break;
      case CreatorStepId.origin:
        break;
      case CreatorStepId.feat:
        break;
      case CreatorStepId.abilities:
        _resetAbilityStepState();
        break;
      case CreatorStepId.skills:
        classSkillSelections.clear();
        decisionSelections.clear();
        selectedLanguages.clear();
        selectedTools.clear();
        selectedArmor.clear();
        selectedWeapons.clear();
        break;
      case CreatorStepId.spells:
        spellSelections.clear();
        spellVariantSelections.clear();
        spellAbilitySelections.clear();
        break;
      case CreatorStepId.equipment:
        // Manual items intentionally survive origin changes.
        loadoutSelections.clear();
        flexibleSelections.clear();
        break;
      case CreatorStepId.hitPoints:
        hpMethod = 'median';
        rolledHpParts = [];
        hpCustomValue = null;
        break;
      case CreatorStepId.review:
        break;
    }
  }

  void _resetAbilityStepState() {
    _completedAbilityScores = null;
    abilityMethod = 'standard';
    _standardArrayCustomized = false;
    standardSwapNotice = null;
    _resetAbilityBase('standard');
    customizeBonuses = false;
    primaryPatternIndex = 0;
    primaryAssignments.clear();
    featPatternIndexes.clear();
    featAssignments.clear();
  }

  // -------------------------------------------------------------------------
  // Origin and feat changes
  // -------------------------------------------------------------------------

  List<CreatorStepId> requestRaceChange(RaceData newRace) {
    if (race?.id == newRace.id &&
        race?.name == newRace.name &&
        (race?.meta?.source ?? '') == (newRace.meta?.source ?? '')) {
      return const [];
    }
    final oldRace = race;
    final affected = _affectedForOriginChange(
      oldRace: oldRace,
      newRace: newRace,
      oldBackground: background,
      newBackground: background,
    );
    if (affected.isEmpty) {
      race = newRace;
      notifyListeners();
      return const [];
    }
    _stageChange(affected, () {
      race = newRace;
    });
    return List.unmodifiable(affected);
  }

  List<CreatorStepId> requestBackgroundChange(BackgroundData newBackground) {
    final old = background;
    if (old?.id == newBackground.id &&
        old?.name == newBackground.name &&
        (old?.meta?.source ?? '') == (newBackground.meta?.source ?? '')) {
      return const [];
    }
    final affected = _affectedForOriginChange(
      oldRace: race,
      newRace: race,
      oldBackground: old,
      newBackground: newBackground,
    );
    if (affected.isEmpty) {
      background = newBackground;
      notifyListeners();
      return const [];
    }
    _stageChange(affected, () {
      background = newBackground;
    });
    return List.unmodifiable(affected);
  }

  List<CreatorStepId> requestClassChange(ClassData newClass) {
    final old = classData;
    if (old?.id == newClass.id &&
        old?.name == newClass.name &&
        (old?.meta?.source ?? '') == (newClass.meta?.source ?? '')) {
      return const [];
    }
    final affected = <CreatorStepId>[];
    if (completedSteps.contains(CreatorStepId.skills)) {
      affected.add(CreatorStepId.skills);
    }
    if (completedSteps.contains(CreatorStepId.spells)) {
      affected.add(CreatorStepId.spells);
    }
    if (completedSteps.contains(CreatorStepId.equipment) &&
        _hasLoadoutSelections()) {
      affected.add(CreatorStepId.equipment);
    }
    if (completedSteps.contains(CreatorStepId.hitPoints)) {
      affected.add(CreatorStepId.hitPoints);
    }
    if (affected.isEmpty) {
      _applyClassChange(newClass);
      notifyListeners();
      return const [];
    }
    _stageChange(affected, () => _applyClassChange(newClass));
    return List.unmodifiable(affected);
  }

  void _applyClassChange(ClassData newClass) {
    classData = newClass;
    if (level > maxLevel) level = maxLevel;
    if (abilityMethod == 'standard' &&
        !_standardArrayCustomized &&
        !completedSteps.contains(CreatorStepId.abilities)) {
      _applyStandardDefaultsForClass();
    }
  }

  List<CreatorStepId> requestFeatChange(FeatData? newFeat) {
    final old = feat;
    if (old?.id == newFeat?.id &&
        old?.name == newFeat?.name &&
        (old?.meta?.source ?? '') == (newFeat?.meta?.source ?? '')) {
      return const [];
    }
    final oldAbility = old == null
        ? null
        : CreatorMechanics.forFeat(old).ability;
    final newAbility = newFeat == null
        ? null
        : CreatorMechanics.forFeat(newFeat).ability;
    final oldMech = old == null
        ? const CreatorMechanics()
        : CreatorMechanics.forFeat(old);
    final newMech = newFeat == null
        ? const CreatorMechanics()
        : CreatorMechanics.forFeat(newFeat);

    bool abilityChanges =
        _abilityRulesFingerprint(oldAbility) !=
        _abilityRulesFingerprint(newAbility);
    bool skillChanges =
        _mechanicsProficiencyFingerprint(oldMech) !=
        _mechanicsProficiencyFingerprint(newMech);
    bool spellChanges =
        _mechanicsSpellFingerprint(oldMech) !=
        _mechanicsSpellFingerprint(newMech);

    final affected = <CreatorStepId>[];
    if (abilityChanges && completedSteps.contains(CreatorStepId.abilities)) {
      affected.add(CreatorStepId.abilities);
    }
    if (skillChanges && completedSteps.contains(CreatorStepId.skills)) {
      affected.add(CreatorStepId.skills);
    }
    final cascadesAbility =
        abilityChanges && affected.contains(CreatorStepId.abilities);
    if (completedSteps.contains(CreatorStepId.spells) &&
        (spellChanges ||
            (cascadesAbility && _classSpellCountDependsOnAbility()))) {
      affected.add(CreatorStepId.spells);
    }
    if (cascadesAbility && completedSteps.contains(CreatorStepId.hitPoints)) {
      affected.add(CreatorStepId.hitPoints);
    }
    if (affected.isEmpty) {
      feat = newFeat;
      notifyListeners();
      return const [];
    }
    _stageChange(affected, () {
      feat = newFeat;
    });
    return List.unmodifiable(affected);
  }

  List<CreatorStepId> _affectedForOriginChange({
    required RaceData? oldRace,
    required RaceData? newRace,
    required BackgroundData? oldBackground,
    required BackgroundData? newBackground,
  }) {
    final oldRaceMech = oldRace == null
        ? const CreatorMechanics()
        : CreatorMechanics.forRace(oldRace);
    final newRaceMech = newRace == null
        ? const CreatorMechanics()
        : CreatorMechanics.forRace(newRace);
    final oldBgMech = oldBackground == null
        ? const CreatorMechanics()
        : CreatorMechanics.forBackground(oldBackground);
    final newBgMech = newBackground == null
        ? const CreatorMechanics()
        : CreatorMechanics.forBackground(newBackground);

    final oldOrigin = _originAbilityRules(oldRaceMech, oldBgMech);
    final newOrigin = _originAbilityRules(newRaceMech, newBgMech);
    final abilityChanges = oldOrigin != newOrigin;
    final oldSkillFp = _originProficiencyFingerprint(
      oldRaceMech,
      oldBgMech,
      oldRace,
      oldBackground,
    );
    final newSkillFp = _originProficiencyFingerprint(
      newRaceMech,
      newBgMech,
      newRace,
      newBackground,
    );
    final skillChanges = oldSkillFp != newSkillFp;
    final oldSpellFp = _originSpellFingerprint(
      oldRaceMech,
      oldBgMech,
      oldBackground,
    );
    final newSpellFp = _originSpellFingerprint(
      newRaceMech,
      newBgMech,
      newBackground,
    );
    final spellChanges = oldSpellFp != newSpellFp;

    final affected = <CreatorStepId>[];
    if (abilityChanges && completedSteps.contains(CreatorStepId.abilities)) {
      affected.add(CreatorStepId.abilities);
    }
    if (skillChanges && completedSteps.contains(CreatorStepId.skills)) {
      affected.add(CreatorStepId.skills);
    }
    final cascadesAbility =
        abilityChanges && affected.contains(CreatorStepId.abilities);
    if (completedSteps.contains(CreatorStepId.spells) &&
        (spellChanges ||
            (cascadesAbility && _classSpellCountDependsOnAbility()))) {
      affected.add(CreatorStepId.spells);
    }
    if (completedSteps.contains(CreatorStepId.equipment) &&
        _hasLoadoutSelections()) {
      affected.add(CreatorStepId.equipment);
    }
    if (cascadesAbility && completedSteps.contains(CreatorStepId.hitPoints)) {
      affected.add(CreatorStepId.hitPoints);
    }
    return affected;
  }

  bool _hasLoadoutSelections() =>
      loadoutSelections.values.any((v) => v.isNotEmpty) ||
      flexibleSelections.values.any((v) => v.isNotEmpty);

  String _originAbilityRules(
    CreatorMechanics raceMech,
    CreatorMechanics bgMech,
  ) {
    if (bgMech.ability?.isNotEmpty == true) {
      return '${_abilityRulesFingerprint(bgMech.ability)}|'
          '${bgMech.ability!.choices.isEmpty ? _abilityRulesFingerprint(raceMech.ability) : "suppress"}';
    }
    return _abilityRulesFingerprint(raceMech.ability);
  }

  String _originProficiencyFingerprint(
    CreatorMechanics raceMech,
    CreatorMechanics bgMech,
    RaceData? r,
    BackgroundData? b,
  ) {
    final raceFallback = r == null ? '' : r.proficiency;
    final bgFallback = b == null ? '' : b.proficiency;
    return '${_mechanicsProficiencyFingerprint(raceMech)}|'
        '${_mechanicsProficiencyFingerprint(bgMech)}|'
        '$raceFallback|$bgFallback';
  }

  String _originSpellFingerprint(
    CreatorMechanics raceMech,
    CreatorMechanics bgMech,
    BackgroundData? bg,
  ) {
    final originFeatNames = bgMech.originFeats
        .map((f) => '${f.name}|${f.preset}|${f.source}')
        .join(',');
    return '${_mechanicsSpellFingerprint(raceMech)}|'
        '${_mechanicsSpellFingerprint(bgMech)}|$originFeatNames';
  }

  // -------------------------------------------------------------------------
  // Ability rules / scores
  // -------------------------------------------------------------------------

  _OriginAbilitySource? get _originAbilitySource {
    final bgRules = backgroundMechanics.ability;
    final raceRules =
        raceMechanics.ability ??
        (race == null ? null : legacyAbilityRulesFromText(race!.ability));
    if (bgRules != null && bgRules.isNotEmpty) {
      final suppressRace = bgRules.choices.isNotEmpty;
      return _OriginAbilitySource(
        title: suppressRace ? 'Background' : 'Origin',
        rules: bgRules,
        extraFixed: suppressRace ? const {} : (raceRules?.fixed ?? const {}),
        customPattern: bgRules.choices.isEmpty && !suppressRace
            ? _fixedPattern(bgRules.fixed)
            : null,
      );
    }
    if (raceRules != null && raceRules.isNotEmpty) {
      return _OriginAbilitySource(
        title: 'Race',
        rules: raceRules,
        extraFixed: const {},
        customPattern: raceRules.choices.isEmpty
            ? _fixedPattern(raceRules.fixed)
            : null,
      );
    }
    return null;
  }

  AbilityChoice? _fixedPattern(Map<String, int> fixed) {
    if (fixed.isEmpty) return null;
    final entries = fixed.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return AbilityChoice(
      from: entries.map((e) => e.key).toList(),
      amounts: entries.map((e) => e.value).toList(),
    );
  }

  List<AbilityChoice> get primaryChoicePatterns {
    final source = _originAbilitySource;
    if (source == null) return const [];
    if (source.rules.choices.isNotEmpty) return source.rules.choices;
    if (customizeBonuses && source.customPattern != null) {
      return [source.customPattern!];
    }
    return const [];
  }

  AbilityChoice? get primaryActivePattern {
    final patterns = primaryChoicePatterns;
    if (patterns.isEmpty) return null;
    final idx = primaryPatternIndex.clamp(0, patterns.length - 1);
    return patterns[idx];
  }

  bool get primaryNeedsAssignments {
    final source = _originAbilitySource;
    if (source == null) return false;
    if (source.rules.choices.isNotEmpty) return primaryActivePattern != null;
    return customizeBonuses && source.rules.fixed.isNotEmpty;
  }

  bool get canCustomizePrimaryBonuses {
    final source = _originAbilitySource;
    if (source == null) return false;
    return source.rules.choices.isNotEmpty ||
        (source.rules.fixed.isNotEmpty && source.extraFixed.isEmpty);
  }

  List<String> _primaryPool() {
    final source = _originAbilitySource;
    final pattern = primaryActivePattern;
    if (source == null || pattern == null) return const [];
    if (customizeBonuses) return abilityKeys;
    if (source.rules.choices.isNotEmpty) return pattern.from;
    return const [];
  }

  List<String> primaryAllowedAbilities(int slot) => _primaryPool();

  Map<int, String?> _preserveCompatibleAssignments(
    Map<int, String?> old,
    AbilityChoice? pattern,
    List<String> pool,
  ) {
    final kept = <int, String?>{};
    if (pattern == null) return kept;
    final used = <String>{};
    for (var i = 0; i < pattern.amounts.length; i++) {
      final candidate = old[i];
      if (candidate != null &&
          pool.contains(candidate) &&
          used.add(candidate)) {
        kept[i] = candidate;
      }
    }
    return kept;
  }

  void setCustomizeBonuses(bool value) {
    if (customizeBonuses == value) return;
    final old = Map<int, String?>.from(primaryAssignments);
    customizeBonuses = value;
    primaryPatternIndex = 0;
    final pattern = primaryActivePattern;
    final pool = value ? abilityKeys : (pattern?.from ?? const <String>[]);
    primaryAssignments
      ..clear()
      ..addAll(_preserveCompatibleAssignments(old, pattern, pool));
    notifyListeners();
  }

  void setPrimaryPattern(int index) {
    if (primaryPatternIndex == index) return;
    final old = Map<int, String?>.from(primaryAssignments);
    primaryPatternIndex = index;
    final pattern = primaryActivePattern;
    final pool = customizeBonuses
        ? abilityKeys
        : (pattern?.from ?? const <String>[]);
    primaryAssignments
      ..clear()
      ..addAll(_preserveCompatibleAssignments(old, pattern, pool));
    notifyListeners();
  }

  void setPrimaryAssignment(int slot, String? ability) {
    primaryAssignments[slot] = ability;
    notifyListeners();
  }

  void _applyOriginBaseBonuses(Map<String, int> out) {
    final source = _originAbilitySource;
    if (source == null) return;
    source.extraFixed.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    final rules = source.rules;
    if (rules.choices.isNotEmpty) {
      rules.fixed.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
      final pattern = primaryActivePattern;
      if (pattern != null) {
        for (var i = 0; i < pattern.amounts.length; i++) {
          final ability = primaryAssignments[i];
          if (ability != null) {
            out[ability] = (out[ability] ?? 0) + pattern.amounts[i];
          }
        }
      }
    } else if (customizeBonuses && rules.fixed.isNotEmpty) {
      final pattern = primaryActivePattern;
      if (pattern != null) {
        for (var i = 0; i < pattern.amounts.length; i++) {
          final ability = primaryAssignments[i];
          if (ability != null) {
            out[ability] = (out[ability] ?? 0) + pattern.amounts[i];
          }
        }
      }
    } else {
      rules.fixed.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    }
  }

  void _applyFeatBaseBonuses(Map<String, int> out) {
    for (final fe in _featEffects) {
      final rules = fe.mechanics.ability;
      if (rules == null || rules.isEmpty) continue;
      rules.fixed.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
      if (rules.choices.isNotEmpty) {
        final patternIdx = (featPatternIndexes[fe.key] ?? 0).clamp(
          0,
          rules.choices.length - 1,
        );
        final pattern = rules.choices[patternIdx];
        final assignments = featAssignments[fe.key] ?? const {};
        for (var i = 0; i < pattern.amounts.length; i++) {
          final ability = assignments[i];
          if (ability != null) {
            out[ability] = (out[ability] ?? 0) + pattern.amounts[i];
          }
        }
      }
    }
  }

  Map<String, int> originBonuses() {
    final out = <String, int>{};
    _applyOriginBaseBonuses(out);
    return out;
  }

  Map<String, int> featBonuses() {
    final out = <String, int>{};
    _applyFeatBaseBonuses(out);
    return out;
  }

  int bonusFor(String ability) =>
      (originBonuses()[ability] ?? 0) + (featBonuses()[ability] ?? 0);

  void _resetAbilityBase(String method) {
    abilityMethod = method;
    baseScores.clear();
    rolledValues = [];
    rolledAssignments.clear();
    switch (method) {
      case 'standard':
        _applyStandardDefaultsForClass();
        break;
      case 'pointBuy':
        for (final key in abilityKeys) {
          baseScores[key] = 8;
        }
        break;
      case 'rolled':
        for (final key in abilityKeys) {
          baseScores[key] = null;
          rolledAssignments[key] = null;
        }
        break;
      case 'custom':
        for (final key in abilityKeys) {
          baseScores[key] = null;
        }
        break;
    }
  }

  List<String> _standardOrderForClass() {
    final order = <String>[];
    void add(String? key) {
      if (key != null && abilityKeys.contains(key) && !order.contains(key)) {
        order.add(key);
      }
    }

    final cls = classData;
    if (cls != null) {
      add(_spellcastingAbilityKey(cls));
      for (final save in classSavingThrows) {
        add(save);
      }
    }
    for (final key in abilityKeys) {
      add(key);
    }
    return order;
  }

  void _applyStandardDefaultsForClass() {
    const values = [15, 14, 13, 12, 10, 8];
    final order = _standardOrderForClass();
    for (var i = 0; i < order.length; i++) {
      baseScores[order[i]] = values[i];
    }
    standardSwapNotice = null;
  }

  void setAbilityMethod(String method) {
    if (abilityMethod == method) return;
    _standardArrayCustomized = false;
    standardSwapNotice = null;
    _resetAbilityBase(method);
    // Hit Points are validated through previewAbilityInvalidation when CON
    // changes; switching methods must not silently overwrite a chosen HP
    // method or rolled HP.
    notifyListeners();
  }

  int pointBuyCost(int score) {
    if (score < 8 || score > 15) return -1;
    return const [0, 1, 2, 3, 4, 5, 7, 9][score - 8];
  }

  int get pointBuyUsed {
    var total = 0;
    for (final key in abilityKeys) {
      final score = baseScores[key] ?? 8;
      total += pointBuyCost(score);
    }
    return total;
  }

  void setStandardScore(String ability, int? value) {
    if (value == null) return;
    final old = baseScores[ability];
    if (old == value) return;
    // Swap with any ability that currently has this value so the array stays
    // a bijection of the six standard values.
    String? conflict;
    baseScores.forEach((key, current) {
      if (key != ability && current == value) conflict = key;
    });
    if (conflict != null) {
      baseScores[conflict!] = old;
      standardSwapNotice = StandardSwapNotice(
        ability: ability,
        value: value,
        otherAbility: conflict!,
        otherValue: old ?? value,
      );
    } else {
      standardSwapNotice = null;
    }
    baseScores[ability] = value;
    _standardArrayCustomized = true;
    notifyListeners();
  }

  bool canChangePointBuy(String ability, int delta) {
    if (delta == 0) return false;
    final current = baseScores[ability] ?? 8;
    final next = current + delta;
    if (next < 8 || next > 15) return false;
    final newUsed = pointBuyUsed - pointBuyCost(current) + pointBuyCost(next);
    return newUsed <= 27;
  }

  void changePointBuy(String ability, int delta) {
    if (!canChangePointBuy(ability, delta)) return;
    final current = baseScores[ability] ?? 8;
    baseScores[ability] = current + delta;
    notifyListeners();
  }

  void rollAbilityScores() {
    rolledValues = List<int>.generate(6, (_) => _roll4d6DropLowest());
    for (final key in abilityKeys) {
      rolledAssignments[key] = null;
      baseScores[key] = null;
    }
    notifyListeners();
  }

  int _roll4d6DropLowest() {
    final rolls = List<int>.generate(4, (_) => _random.nextInt(6) + 1)..sort();
    return rolls[1] + rolls[2] + rolls[3];
  }

  void assignRolledScore(String ability, int? rollIndex) {
    if (rollIndex != null) {
      for (final other in abilityKeys) {
        if (other != ability && rolledAssignments[other] == rollIndex) {
          rolledAssignments[other] = null;
          baseScores[other] = null;
        }
      }
    }
    rolledAssignments[ability] = rollIndex;
    baseScores[ability] = rollIndex == null ? null : rolledValues[rollIndex];
    notifyListeners();
  }

  void setCustomScore(String ability, String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      baseScores[ability] = null;
    } else {
      baseScores[ability] = int.tryParse(trimmed);
    }
    notifyListeners();
  }

  bool _isBaseScoreAllocated(String ability) {
    if (abilityMethod == 'rolled') {
      return rolledAssignments[ability] != null && baseScores[ability] != null;
    }
    return baseScores[ability] != null;
  }

  bool get baseScoresValid {
    switch (abilityMethod) {
      case 'standard':
        final values = abilityKeys.map((k) => baseScores[k]).toList();
        if (values.any((v) => v == null)) return false;
        final sorted = values.cast<int>().toList()..sort();
        return listEquals(sorted, const [8, 10, 12, 13, 14, 15]);
      case 'pointBuy':
        if (abilityKeys.any((k) => (baseScores[k] ?? 0) < 8)) return false;
        if (abilityKeys.any((k) => (baseScores[k] ?? 0) > 15)) return false;
        return pointBuyUsed <= 27;
      case 'rolled':
        if (rolledValues.length != 6) return false;
        final assigned = rolledAssignments.values.whereType<int>().toList();
        if (assigned.length != 6 || assigned.toSet().length != 6) return false;
        return abilityKeys.every((k) => _isBaseScoreAllocated(k));
      case 'custom':
        return abilityKeys.every((k) {
          final value = baseScores[k];
          return value != null && value >= 3 && value <= 18;
        });
      default:
        return false;
    }
  }

  bool get originBonusValid {
    final source = _originAbilitySource;
    if (source == null) return true;
    if (source.rules.choices.isEmpty) {
      if (customizeBonuses && source.rules.fixed.isNotEmpty) {
        return _assignmentsValid(
          primaryActivePattern,
          primaryAssignments,
          pool: abilityKeys,
        );
      }
      return true;
    }
    final pattern = primaryActivePattern;
    if (pattern == null) return false;
    return _assignmentsValid(
      pattern,
      primaryAssignments,
      pool: customizeBonuses ? abilityKeys : pattern.from,
    );
  }

  bool _assignmentsValid(
    AbilityChoice? pattern,
    Map<int, String?> assignments, {
    required List<String> pool,
  }) {
    if (pattern == null) return true;
    final used = <String>{};
    for (var i = 0; i < pattern.amounts.length; i++) {
      final chosen = assignments[i];
      if (chosen == null) return false;
      if (!pool.contains(chosen)) return false;
      if (!used.add(chosen)) return false;
    }
    return true;
  }

  bool _featBonusValid(_FeatEffects fe) {
    final rules = fe.mechanics.ability;
    if (rules == null || rules.choices.isEmpty) return true;
    final patternIdx = (featPatternIndexes[fe.key] ?? 0).clamp(
      0,
      rules.choices.length - 1,
    );
    final pattern = rules.choices[patternIdx];
    final assignments = featAssignments[fe.key] ?? const {};
    return _assignmentsValid(pattern, assignments, pool: pattern.from);
  }

  bool get featBonusesValid => _featEffects.every(_featBonusValid);

  bool get abilitiesValid =>
      baseScoresValid && originBonusValid && featBonusesValid;

  String? get abilityError {
    if (!baseScoresValid) {
      switch (abilityMethod) {
        case 'standard':
          return 'abilityStandardInvalid';
        case 'pointBuy':
          return 'abilityPointBuyInvalid';
        case 'rolled':
          return 'abilityRolledInvalid';
        case 'custom':
          return 'abilityCustomInvalid';
      }
    }
    if (!originBonusValid) return 'abilityBonusAssignmentsRequired';
    if (!featBonusesValid) return 'abilityFeatBonusesRequired';
    return null;
  }

  Map<String, int>? get finalScores {
    if (!abilitiesValid) return null;
    final origin = originBonuses();
    final feat = featBonuses();
    final result = <String, int>{};
    for (final key in abilityKeys) {
      final base = baseScores[key]!;
      final total = base + (origin[key] ?? 0) + (feat[key] ?? 0);
      result[key] = total > 20 ? 20 : total;
    }
    return result;
  }

  int get constitutionModifier {
    final score = finalScores?['CON'];
    return score == null ? 0 : abilityModifier(score);
  }

  List<FeatAbilityBonusView> get featBonusViews {
    final result = <FeatAbilityBonusView>[];
    for (final fe in _featEffects) {
      final rules = fe.mechanics.ability;
      if (rules == null || rules.choices.isEmpty) continue;
      final idx = (featPatternIndexes[fe.key] ?? 0).clamp(
        0,
        rules.choices.length - 1,
      );
      result.add(
        FeatAbilityBonusView(
          key: fe.key,
          title: fe.displayName,
          patterns: rules.choices,
          selectedPatternIndex: idx,
          assignments: featAssignments[fe.key] ?? const {},
        ),
      );
    }
    return result;
  }

  void setFeatPattern(String featKey, int index) {
    final old = Map<int, String?>.from(featAssignments[featKey] ?? const {});
    featPatternIndexes[featKey] = index;
    AbilityChoice? pattern;
    for (final fe in _featEffects) {
      if (fe.key != featKey) continue;
      final rules = fe.mechanics.ability;
      if (rules != null && rules.choices.isNotEmpty) {
        pattern = rules.choices[index.clamp(0, rules.choices.length - 1)];
      }
      break;
    }
    final kept = _preserveCompatibleAssignments(
      old,
      pattern,
      pattern?.from ?? const <String>[],
    );
    if (kept.isEmpty) {
      featAssignments.remove(featKey);
    } else {
      featAssignments[featKey] = kept;
    }
    notifyListeners();
  }

  void setFeatAssignment(String featKey, int slot, String? ability) {
    featAssignments.putIfAbsent(featKey, () => {})[slot] = ability;
    notifyListeners();
  }

  /// Determine which completed downstream steps are affected by edits made on
  /// the Ability Scores step.
  List<CreatorStepId> previewAbilityInvalidation() {
    if (!abilitiesValid || !completedSteps.contains(CreatorStepId.abilities)) {
      return const [];
    }
    final previous = _completedAbilityScores;
    final current = finalScores!;
    if (previous == null) return const [];
    final affected = <CreatorStepId>[];
    final oldCon = abilityModifier(previous['CON'] ?? 10);
    final newCon = abilityModifier(current['CON'] ?? 10);
    if (oldCon != newCon && completedSteps.contains(CreatorStepId.hitPoints)) {
      affected.add(CreatorStepId.hitPoints);
    }
    if (completedSteps.contains(CreatorStepId.spells) &&
        _classSpellCountDependsOnAbility()) {
      final cls = classData;
      final summary = _classSpellSourceSummary();
      if (cls != null && summary != null) {
        final abilityKey = _spellcastingAbilityKey(cls);
        if (abilityKey != null) {
          final oldCount = summary.requiredLeveledCountFor(
            abilityModifier(previous[abilityKey] ?? 10),
          );
          final newCount = summary.requiredLeveledCountFor(
            abilityModifier(current[abilityKey] ?? 10),
          );
          if (oldCount != newCount) {
            affected.add(CreatorStepId.spells);
          }
        }
      }
    }
    return affected;
  }

  void commitAbilitiesAfterContinue() {
    final scores = finalScores;
    if (scores == null) return;
    _completedAbilityScores = Map<String, int>.from(scores);
    completedSteps.add(CreatorStepId.abilities);
    skippedOptional.remove(CreatorStepId.abilities);
  }

  /// Clears already-confirmed downstream steps after the user approved an
  /// ability-score invalidation prompt.
  void clearDownstreamSteps(Iterable<CreatorStepId> steps) {
    for (final step in steps) {
      _clearStepState(step);
      completedSteps.remove(step);
      skippedOptional.remove(step);
    }
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Feat step
  // -------------------------------------------------------------------------

  ManualCheckItem? get selectedFeatManualItem {
    final f = feat;
    if (f == null) return null;
    final mechanics = CreatorMechanics.forFeat(f);
    final hasStructured =
        (mechanics.ability?.isNotEmpty == true) ||
        mechanics.proficiencyGrants.isNotEmpty ||
        mechanics.expertiseGrants.isNotEmpty ||
        mechanics.spellGrants.isNotEmpty;
    if (f.creatorJson == null || mechanics.manual || !hasStructured) {
      return ManualCheckItem(
        id: 'feat:${f.name}:${f.meta?.source ?? ''}',
        title: f.name,
        description: f.text,
      );
    }
    return null;
  }

  List<ManualCheckItem> allManualItems() {
    final items = <ManualCheckItem>[];
    for (final resolved in originFeatSources) {
      final mechanics = CreatorMechanics.forFeat(resolved.data);
      final hasStructured =
          (mechanics.ability?.isNotEmpty == true) ||
          mechanics.proficiencyGrants.isNotEmpty ||
          mechanics.expertiseGrants.isNotEmpty ||
          mechanics.spellGrants.isNotEmpty;
      if (resolved.data.creatorJson == null ||
          mechanics.manual ||
          !hasStructured) {
        items.add(
          ManualCheckItem(
            id: 'origin:${resolved.key}:${resolved.data.name}',
            title: resolved.displayName,
            description: resolved.data.text,
          ),
        );
      }
    }
    final selected = selectedFeatManualItem;
    if (selected != null) items.add(selected);
    return items;
  }

  void setManualChecked(String id, bool value) {
    manualChecks[id] = value;
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Proficiencies / Skills
  // -------------------------------------------------------------------------

  List<_GrantSource> get _grantSources {
    final list = <_GrantSource>[];
    if (race != null) {
      list.add(
        _GrantSource(
          key: 'race',
          title: 'Race',
          mechanics: raceMechanics,
          legacySkills: race!.proficiency,
          includeLegacy:
              raceMechanics.proficiencyGrants.isEmpty &&
              raceMechanics.expertiseGrants.isEmpty,
        ),
      );
    }
    if (background != null) {
      list.add(
        _GrantSource(
          key: 'background',
          title: 'Background',
          mechanics: backgroundMechanics,
          legacySkills: background!.proficiency,
          includeLegacy:
              backgroundMechanics.proficiencyGrants.isEmpty &&
              backgroundMechanics.expertiseGrants.isEmpty,
        ),
      );
    }
    for (final fe in _featEffects) {
      list.add(
        _GrantSource(
          key: fe.key,
          title: fe.displayName,
          mechanics: fe.mechanics,
          legacySkills: fe.data.proficiency,
          includeLegacy:
              fe.mechanics.proficiencyGrants.isEmpty &&
              fe.mechanics.expertiseGrants.isEmpty,
        ),
      );
    }
    return list;
  }

  _FixedProficiencySets get _fixedProficiencySets {
    final skills = <String>{};
    final expertise = <String>{};
    final saves = <String>{};
    final tools = <String>{};
    final languages = <String>{};
    final armor = <String>{};
    final weapons = <String>{};
    for (final source in _grantSources) {
      for (final grant in source.mechanics.proficiencyGrants) {
        for (final option in grant.fixed) {
          _applyOptionToSets(
            option,
            skills: skills,
            expertise: expertise,
            saves: saves,
            tools: tools,
            languages: languages,
            armor: armor,
            weapons: weapons,
          );
        }
      }
      for (final grant in source.mechanics.expertiseGrants) {
        for (final option in grant.fixed) {
          final parts = option.split(':');
          final value = parts.length >= 2 ? parts.sublist(1).join(':') : option;
          expertise.add(value);
          skills.add(value);
        }
      }
      if (source.includeLegacy) {
        for (final skill in legacyFixedSkillKeys(source.legacySkills)) {
          skills.add(skill);
        }
      }
    }
    // Expertise implies proficiency.
    skills.addAll(expertise);
    return _FixedProficiencySets(
      skills: skills,
      expertise: expertise,
      saves: saves,
      tools: tools,
      languages: languages,
      armor: armor,
      weapons: weapons,
    );
  }

  void _applyOptionToSets(
    String option, {
    required Set<String> skills,
    required Set<String> expertise,
    required Set<String> saves,
    required Set<String> tools,
    required Set<String> languages,
    required Set<String> armor,
    required Set<String> weapons,
  }) {
    final parts = option.split(':');
    if (parts.length < 2) return;
    final kind = parts[0];
    final value = parts.sublist(1).join(':');
    switch (kind) {
      case 'skill':
        skills.add(value);
        break;
      case 'expertise':
        expertise.add(value);
        skills.add(value);
        break;
      case 'save':
        saves.add(value);
        break;
      case 'tool':
        tools.add(value);
        break;
      case 'language':
        // Legacy "Any standard/exotic" entries are choices, not literal
        // language names. Until the exporter-provided choice is available,
        // never pollute the character's language list with a placeholder.
        if (!value.toLowerCase().contains('any')) languages.add(value);
        break;
      case 'armor':
        armor.add(value);
        break;
      case 'weapon':
        weapons.add(value);
        break;
    }
  }

  List<String> get availableClassSkillOptions {
    final cls = classData;
    if (cls == null) return const [];
    var options = <String>[];
    for (final part in cls.proficiency.split(',')) {
      final key = skillKeyFromName(part);
      if (key != null && !options.contains(key)) options.add(key);
    }
    if (options.isEmpty) options = List<String>.from(creatorSkillKeys);
    final auto = <String>{
      ..._fixedProficiencySets.skills,
      ..._selectedDecisionSkillKeys(),
    };
    return options.where((skill) => !auto.contains(skill)).toList();
  }

  int get requiredClassSkillCount {
    final cls = classData;
    if (cls == null) return 0;
    final parsed = int.tryParse(cls.numSkills.trim());
    if (parsed == null || parsed <= 0) return 0;
    final options = availableClassSkillOptions;
    return parsed > options.length ? options.length : parsed;
  }

  Set<String> _selectedDecisionSkillKeys() {
    final result = <String>{};
    for (final entry in decisionSelections.entries) {
      for (final option in entry.value) {
        final parts = option.split(':');
        if (parts.length >= 2 &&
            (parts[0] == 'skill' || parts[0] == 'expertise')) {
          result.add(parts.sublist(1).join(':'));
        }
      }
    }
    return result;
  }

  Set<String> get proficientSkills {
    final result = <String>{
      ..._fixedProficiencySets.skills,
      ...classSkillSelections,
      ..._selectedDecisionSkillKeys(),
    };
    return result;
  }

  List<ProficiencyDecision> get proficiencyDecisions {
    final result = <ProficiencyDecision>[];
    for (final source in _grantSources) {
      final regularGrants = source.mechanics.proficiencyGrants;
      for (var gi = 0; gi < regularGrants.length; gi++) {
        final grant = regularGrants[gi];
        for (var ci = 0; ci < grant.choices.length; ci++) {
          final choice = grant.choices[ci];
          result.add(
            ProficiencyDecision(
              id: '${source.key}:prof:$gi:$ci',
              sourceTitle: source.title,
              kind: grant.kind,
              count: choice.count,
              options: List<String>.from(choice.from),
            ),
          );
        }
      }
    }
    // Expertise decisions are resolved after regular skill decisions so the
    // "@proficient" pool includes class, fixed, and chosen skills.
    final proficientForExpertise = <String>{
      ..._fixedProficiencySets.skills,
      ...classSkillSelections,
    };
    for (final source in _grantSources) {
      for (final entry in decisionSelections.entries) {
        if (!entry.key.startsWith('${source.key}:prof:')) continue;
        for (final option in entry.value) {
          final parts = option.split(':');
          if (parts.length >= 2 &&
              (parts[0] == 'skill' || parts[0] == 'expertise')) {
            proficientForExpertise.add(parts.sublist(1).join(':'));
          }
        }
      }
    }
    // The loop above only adds selections from the same source; collect all
    // skill-type decision selections across every source.
    for (final entry in decisionSelections.entries) {
      for (final option in entry.value) {
        final parts = option.split(':');
        if (parts.length >= 2 &&
            (parts[0] == 'skill' || parts[0] == 'expertise')) {
          proficientForExpertise.add(parts.sublist(1).join(':'));
        }
      }
    }
    for (final source in _grantSources) {
      final expertiseGrants = source.mechanics.expertiseGrants;
      for (var gi = 0; gi < expertiseGrants.length; gi++) {
        final grant = expertiseGrants[gi];
        for (var ci = 0; ci < grant.choices.length; ci++) {
          final choice = grant.choices[ci];
          final options = choice.from.contains('@proficient')
              ? (proficientForExpertise.toList()..sort())
              : List<String>.from(choice.from);
          result.add(
            ProficiencyDecision(
              id: '${source.key}:expertise:$gi:$ci',
              sourceTitle: source.title,
              kind: 'expertise',
              count: choice.count,
              options: options
                  .map((s) => s.startsWith('skill:') ? s : 'skill:$s')
                  .toList(),
            ),
          );
        }
      }
    }
    return result;
  }

  List<String> decisionSelected(String id) =>
      decisionSelections[id] ?? const [];

  void toggleDecisionOption(String decisionId, String option) {
    final decision = proficiencyDecisions.firstWhere(
      (d) => d.id == decisionId,
      orElse: () => const ProficiencyDecision(
        id: '',
        sourceTitle: '',
        kind: '',
        count: 0,
        options: [],
      ),
    );
    if (decision.id.isEmpty) return;
    final current = List<String>.from(
      decisionSelections[decisionId] ?? const [],
    );
    if (current.contains(option)) {
      current.remove(option);
    } else if (current.length < decision.count) {
      current.add(option);
    } else {
      return;
    }
    decisionSelections[decisionId] = current;
    _pruneSkillSelections();
    notifyListeners();
  }

  void setDecisionSelection(String decisionId, List<String> options) {
    final decision = proficiencyDecisions.firstWhere(
      (d) => d.id == decisionId,
      orElse: () => const ProficiencyDecision(
        id: '',
        sourceTitle: '',
        kind: '',
        count: 0,
        options: [],
      ),
    );
    if (decision.id.isEmpty) return;
    final allowed = decision.options.toSet();
    final unique = <String>[];
    for (final option in options) {
      if (allowed.contains(option) && !unique.contains(option)) {
        unique.add(option);
        if (unique.length >= decisionRequiredCount(decision)) break;
      }
    }
    decisionSelections[decisionId] = unique;
    _pruneSkillSelections();
    notifyListeners();
  }

  void toggleClassSkill(String skill) {
    if (classSkillSelections.contains(skill)) {
      classSkillSelections.remove(skill);
    } else {
      final options = availableClassSkillOptions;
      if (!options.contains(skill)) return;
      if (classSkillSelections.length >= requiredClassSkillCount) return;
      classSkillSelections.add(skill);
    }
    _pruneSkillSelections();
    notifyListeners();
  }

  void _pruneSkillSelections() {
    final fixed = _fixedProficiencySets.skills;
    for (final entry in decisionSelections.entries) {
      final decision = proficiencyDecisions.where((d) => d.id == entry.key);
      if (decision.isEmpty) continue;
      final d = decision.first;
      final valid = entry.value.where(d.options.contains).toList();
      final deduped = <String>[];
      for (final option in valid) {
        final parts = option.split(':');
        if (parts.length >= 2 && parts[0] == 'skill') {
          final skill = parts.sublist(1).join(':');
          if (fixed.contains(skill) && d.kind != 'expertise') continue;
        }
        deduped.add(option);
      }
      decisionSelections[entry.key] = deduped;
    }
    // Remove class skill choices that became auto-granted by decisions.
    final decisionSkills = _selectedDecisionSkillKeys();
    classSkillSelections.removeWhere(
      (s) => fixed.contains(s) || decisionSkills.contains(s),
    );
    // Prune expertise selections that are no longer proficient or no longer
    // offered by their decision.
    for (final d in proficiencyDecisions.where((d) => d.kind == 'expertise')) {
      final current = decisionSelections[d.id];
      if (current == null) continue;
      final kept = current.where(d.options.contains).toList();
      decisionSelections[d.id] = kept;
    }
  }

  int decisionRequiredCount(ProficiencyDecision decision) {
    return decision.count > decision.options.length
        ? decision.options.length
        : decision.count;
  }

  bool get skillsValid {
    if (classData == null) return false;
    if (classSkillSelections.length != requiredClassSkillCount) return false;
    for (final decision in proficiencyDecisions) {
      final selected = decisionSelections[decision.id] ?? const [];
      if (selected.length != decisionRequiredCount(decision)) return false;
      if (!selected.every(decision.options.contains)) return false;
    }
    return true;
  }

  Set<String> get selectedDecisionSaves {
    final result = <String>{};
    for (final d in proficiencyDecisions.where((d) => d.kind == 'save')) {
      for (final o in decisionSelections[d.id] ?? const []) {
        final parts = o.split(':');
        if (parts.length >= 2) result.add(parts[1]);
      }
    }
    return result;
  }

  Set<String> get classSavingThrows {
    final cls = classData;
    if (cls == null) return {};
    final result = <String>{};
    for (final part in cls.proficiency.split(',')) {
      final trimmed = part.trim();
      for (final entry in savingThrowFieldsByAbility.entries) {
        if (entry.key.toLowerCase() == trimmed.toLowerCase()) {
          result.add(entry.value);
        }
      }
    }
    return result;
  }

  Set<String> get savingThrows => {
    ...classSavingThrows,
    ..._fixedProficiencySets.saves,
    ...selectedDecisionSaves,
  };

  Map<String, bool> get allSkillProficienciesMap {
    final proficient = proficientSkills;
    return {
      for (final skill in creatorSkillKeys) skill: proficient.contains(skill),
    };
  }

  Set<String> get expertiseSkills {
    final result = <String>{..._fixedProficiencySets.expertise};
    for (final d in proficiencyDecisions.where((d) => d.kind == 'expertise')) {
      for (final o in decisionSelections[d.id] ?? const []) {
        final parts = o.split(':');
        if (parts.length >= 2) result.add(parts.sublist(1).join(':'));
      }
    }
    result.removeWhere((s) => !proficientSkills.contains(s));
    return result;
  }

  Map<String, bool> get allSkillExpertiseMap {
    final expertise = expertiseSkills;
    return {
      for (final skill in creatorSkillKeys) skill: expertise.contains(skill),
    };
  }

  Set<String> get toolProficiencies {
    final result = <String>{
      ..._fixedProficiencySets.tools,
      ...selectedTools,
      ..._decisionOptionsOfKind('tool'),
    };
    return result;
  }

  Set<String> get languageProficiencies {
    return <String>{
      ..._fixedProficiencySets.languages,
      ...selectedLanguages,
      ..._decisionOptionsOfKind('language'),
    };
  }

  Set<String> get armorProficiencies {
    return <String>{
      ..._fixedProficiencySets.armor,
      ...selectedArmor,
      ..._decisionOptionsOfKind('armor'),
    };
  }

  Set<String> get weaponProficiencies {
    return <String>{
      ..._fixedProficiencySets.weapons,
      ...selectedWeapons,
      ..._decisionOptionsOfKind('weapon'),
    };
  }

  Set<String> _decisionOptionsOfKind(String kind) {
    final result = <String>{};
    for (final d in proficiencyDecisions) {
      if (d.kind != kind && d.kind != 'mixed') continue;
      for (final option in decisionSelections[d.id] ?? const []) {
        final parts = option.split(':');
        if (parts.length >= 2 && parts[0] == kind) {
          result.add(parts.sublist(1).join(':'));
        }
      }
    }
    return result;
  }

  // -------------------------------------------------------------------------
  // Spells
  // -------------------------------------------------------------------------

  bool get _spellStepApplies =>
      _classSpellSourceSummary() != null || _grantSpellGroups().isNotEmpty;

  String? _spellcastingAbilityKey(ClassData cls) {
    final full = cls.spellAbility.trim().toLowerCase();
    if (full.isEmpty) return null;
    return abilityNamesToKeys[full] ??
        abilityNamesToKeys[full.split(' ').first];
  }

  _ClassSpellSummary? _classSpellSourceSummary() {
    final cls = classData;
    if (cls == null) return null;
    Autolevel? autolevel;
    for (final al in cls.autolevels) {
      if (int.tryParse(al.level.trim()) == level) {
        autolevel = al;
        break;
      }
    }
    final slots = autolevel?.slots?.slots ?? const <int>[];
    var maxSpellLevel = -1;
    for (var i = 1; i < slots.length; i++) {
      if (slots[i] > 0) maxSpellLevel = i;
    }
    if (maxSpellLevel < 1) return null;
    final abilityKey = _spellcastingAbilityKey(cls);
    final spellAbility = cls.spellAbility.trim().isNotEmpty;

    final mechanics = classMechanics.spellcasting;
    if (mechanics == null) {
      // Legacy fallback: we cannot derive class-table counts from old XML, so
      // offer an uncapped eligible list with a clear note.
      return _ClassSpellSummary(
        className: cls.name,
        title: '${cls.name} Spells',
        maxSpellLevel: maxSpellLevel,
        cantripCount: 0,
        exactLeveledCount: null,
        uncapped: true,
        fallbackNote: 'classSpellCountsUnavailable',
        levelDepends: false,
        mode: 'spells',
      );
    }
    final levelRule = mechanics.levels[level];
    if (mechanics.rulesMissing ||
        levelRule == null ||
        levelRule.fallback ||
        !spellAbility ||
        abilityKey == null) {
      return _ClassSpellSummary(
        className: cls.name,
        title: '${cls.name} Spells',
        maxSpellLevel: maxSpellLevel,
        cantripCount: levelRule?.cantrips ?? 0,
        exactLeveledCount: null,
        uncapped: true,
        fallbackNote: 'classSpellCountsUnavailable',
        levelDepends: false,
        mode: mechanics.mode,
      );
    }
    int? exact;
    var dependsOnAbility = false;
    if (levelRule.value != null) {
      exact = levelRule.value;
    } else if (levelRule.formula != null) {
      final scores = finalScores;
      final modifier = scores == null
          ? 0
          : abilityModifier(scores[abilityKey] ?? 10);
      exact = levelRule.formula!.evaluate(
        level: level,
        abilityModifier: modifier,
      );
      dependsOnAbility = true;
    }
    return _ClassSpellSummary(
      className: cls.name,
      title: '${cls.name} Spells',
      maxSpellLevel: maxSpellLevel,
      cantripCount: levelRule.cantrips,
      exactLeveledCount: exact,
      uncapped: exact == null,
      fallbackNote: exact == null ? 'classSpellCountsUnavailable' : null,
      levelDepends: true,
      dependsOnAbility: dependsOnAbility,
      mode: mechanics.mode,
    );
  }

  bool _classSpellCountDependsOnAbility() {
    final summary = _classSpellSourceSummary();
    return summary?.dependsOnAbility ?? false;
  }

  List<_SpellGrantSource> _grantSpellGroups() {
    final result = <_SpellGrantSource>[];
    for (final fe in _featEffects) {
      final grants = fe.mechanics.spellGrants;
      if (grants.isEmpty) continue;
      result.add(
        _SpellGrantSource(
          id: '${fe.key}:spells',
          featKey: fe.key,
          title: fe.displayName,
          displayName: fe.displayName,
          grants: grants,
          preset: fe.preset,
        ),
      );
    }
    // A species or background can carry spell grants directly as well.
    if (race != null && raceMechanics.spellGrants.isNotEmpty) {
      result.add(
        _SpellGrantSource(
          id: 'race:spells',
          featKey: 'race',
          title: race!.name,
          displayName: race!.name,
          grants: raceMechanics.spellGrants,
        ),
      );
    }
    if (background != null && backgroundMechanics.spellGrants.isNotEmpty) {
      result.add(
        _SpellGrantSource(
          id: 'background:spells',
          featKey: 'background',
          title: background!.name,
          displayName: background!.name,
          grants: backgroundMechanics.spellGrants,
        ),
      );
    }
    return result;
  }

  List<SpellGrantGroupView> get spellGrantGroups {
    final views = <SpellGrantGroupView>[];
    for (final group in _grantSpellGroups()) {
      int? selected;
      var locked = false;
      if (group.preset != null && group.preset!.isNotEmpty) {
        final idx = group.grants.indexWhere(
          (g) => (g.variant ?? '').toLowerCase() == group.preset!.toLowerCase(),
        );
        selected = idx >= 0 ? idx : 0;
        locked = true;
      } else if (group.grants.length == 1) {
        selected = 0;
        locked = true;
      } else {
        final stored = spellVariantSelections[group.id];
        if (stored != null && stored >= 0 && stored < group.grants.length) {
          selected = stored;
        } else {
          // Preselect the first variant so the UI never appears to have a
          // selection that the controller does not actually hold.
          selected = 0;
        }
      }
      views.add(
        SpellGrantGroupView(
          id: group.id,
          title: group.title,
          grants: group.grants,
          locked: locked,
          selectedIndex: selected,
        ),
      );
    }
    return views;
  }

  void setSpellVariant(String groupId, int index) {
    final group = _grantSpellGroups().where((g) => g.id == groupId);
    if (group.isEmpty) return;
    if (group.first.preset != null && group.first.preset!.isNotEmpty) return;
    if (index < 0 || index >= group.first.grants.length) return;
    spellVariantSelections[groupId] = index;
    // Remove selections belonging to this group; quota ids are re-created for
    // the newly selected grant.
    spellSelections.removeWhere((key, _) => key.startsWith('spell:$groupId:'));
    spellAbilitySelections.removeWhere(
      (key, _) => key.startsWith('ability:$groupId:'),
    );
    notifyListeners();
  }

  String? spellAbilitySelection(String groupId, CreatorSpellGrant grant) {
    return spellAbilitySelections['ability:$groupId:${grant.id}'];
  }

  void setSpellAbility(String groupId, String grantId, String? ability) {
    spellAbilitySelections['ability:$groupId:$grantId'] = ability;
    notifyListeners();
  }

  static String _normalizeClassToken(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static bool _spellMatchesClass(SpellData spell, String className) {
    final target = _normalizeClassToken(className);
    return spell.classes.any((c) => _normalizeClassToken(c) == target);
  }

  List<SpellQuotaView> spellQuotas() {
    final result = <SpellQuotaView>[];
    final cls = classData;
    final classSummary = _classSpellSourceSummary();
    if (cls != null && classSummary != null) {
      final classSpells = allSpells
          .where((s) => _spellMatchesClass(s, cls.name))
          .toList();
      if (classSummary.fallbackNote != null &&
          classSummary.uncapped &&
          classSummary.cantripCount == 0) {
        final eligible = classSpells.where((s) {
          final lvl = int.tryParse(s.level) ?? 0;
          return lvl >= 0 && lvl <= classSummary.maxSpellLevel;
        }).toList();
        const id = 'class:all';
        result.add(
          SpellQuotaView(
            id: id,
            sourceId: 'class',
            sourceTitle: classSummary.title,
            title: 'spells',
            min: 1,
            max: null,
            exact: false,
            isCantrip: false,
            eligible: eligible,
            selected: spellSelections[id] ?? const [],
            note: classSummary.fallbackNote,
          ),
        );
        return _withGrantedQuotas(result);
      }
      if (classSummary.cantripCount > 0) {
        final eligible = classSpells
            .where((s) => (int.tryParse(s.level) ?? -1) == 0)
            .toList();
        const id = 'class:cantrips';
        result.add(
          SpellQuotaView(
            id: id,
            sourceId: 'class',
            sourceTitle: classSummary.title,
            title: 'cantrips',
            min: classSummary.cantripCount,
            max: classSummary.cantripCount,
            exact: true,
            isCantrip: true,
            eligible: eligible,
            selected: spellSelections[id] ?? const [],
          ),
        );
      }
      if (classSummary.exactLeveledCount != null) {
        final required = classSummary.exactLeveledCount!;
        if (required > 0) {
          final eligible = classSpells.where((s) {
            final lvl = int.tryParse(s.level) ?? 0;
            return lvl >= 1 && lvl <= classSummary.maxSpellLevel;
          }).toList();
          const id = 'class:leveled';
          result.add(
            SpellQuotaView(
              id: id,
              sourceId: 'class',
              sourceTitle: classSummary.title,
              title: classSummary.mode == 'known'
                  ? 'spellsKnown'
                  : 'preparedSpells',
              min: required,
              max: required,
              exact: true,
              isCantrip: false,
              eligible: eligible,
              selected: spellSelections[id] ?? const [],
            ),
          );
        }
      } else if (classSummary.uncapped) {
        final eligible = classSpells.where((s) {
          final lvl = int.tryParse(s.level) ?? 0;
          return lvl >= 1 && lvl <= classSummary.maxSpellLevel;
        }).toList();
        const id = 'class:leveled';
        result.add(
          SpellQuotaView(
            id: id,
            sourceId: 'class',
            sourceTitle: classSummary.title,
            title: 'spells',
            min: 1,
            max: null,
            exact: false,
            isCantrip: false,
            eligible: eligible,
            selected: spellSelections[id] ?? const [],
            note: classSummary.fallbackNote,
          ),
        );
      }
    }
    return _withGrantedQuotas(result);
  }

  List<SpellQuotaView> _withGrantedQuotas(List<SpellQuotaView> base) {
    final result = List<SpellQuotaView>.from(base);
    final groups = spellGrantGroups;
    for (final view in groups) {
      if (view.selectedIndex == null) continue;
      final grant = view.grants[view.selectedIndex!];
      for (var ri = 0; ri < grant.rules.length; ri++) {
        final rule = grant.rules[ri];
        final eligible = _eligibleForGrantedRule(rule);
        final count = rule.count > eligible.length
            ? eligible.length
            : rule.count;
        final id = 'spell:${view.id}:${grant.id}:$ri';
        final title = _ruleTitle(rule);
        result.add(
          SpellQuotaView(
            id: id,
            sourceId: view.id,
            sourceTitle: '${view.title} — ${grant.name}',
            title: title,
            min: count,
            max: count,
            exact: true,
            isCantrip: rule.level == 0,
            eligible: eligible,
            selected: spellSelections[id] ?? const [],
            note: rule.frequency != null ? 'frequency:${rule.frequency}' : null,
          ),
        );
      }
    }
    return result;
  }

  String _ruleTitle(GrantedSpellRule rule) {
    final level = rule.level;
    if (level == 0) return 'cantrips';
    if (level != null) return 'spellLevelN:$level';
    if (rule.spellName != null) return rule.spellName!;
    return rule.kind;
  }

  List<SpellData> _eligibleForGrantedRule(GrantedSpellRule rule) {
    final f = rule.filter;
    final sourceFilter = f['source']?.toString().toLowerCase();
    return allSpells.where((spell) {
      final level = int.tryParse(spell.level);
      if (rule.level != null) {
        if (level == null) return false;
        if (rule.levelNot ? level == rule.level : level != rule.level) {
          return false;
        }
      }
      if (rule.className != null && rule.className!.isNotEmpty) {
        if (!_spellMatchesClass(spell, rule.className!)) {
          return false;
        }
      }
      if (rule.spellName != null &&
          rule.spellName!.isNotEmpty &&
          spell.name.toLowerCase() != rule.spellName!.toLowerCase()) {
        return false;
      }
      if (rule.school != null &&
          rule.school!.isNotEmpty &&
          spell.school.toUpperCase() != rule.school!.toUpperCase()) {
        return false;
      }
      if (sourceFilter != null &&
          sourceFilter.isNotEmpty &&
          (spell.meta?.source ?? '').toLowerCase() != sourceFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  void setSpellQuotaSelection(String quotaId, List<SpellData> spells) {
    spellSelections[quotaId] = List<SpellData>.from(spells);
    notifyListeners();
  }

  bool get spellGrantVariantsValid {
    for (final group in spellGrantGroups) {
      if (group.selectedIndex == null) return false;
      final grant = group.grants[group.selectedIndex!];
      if (grant.abilityChoices.isNotEmpty &&
          (spellAbilitySelections['ability:${group.id}:${grant.id}'] == null)) {
        return false;
      }
    }
    return true;
  }

  bool get spellsValid {
    if (!_spellStepApplies) return true;
    if (!spellGrantVariantsValid) return false;
    return spellQuotas().every((q) => q.satisfied);
  }

  List<SpellData> get selectedSpells {
    final byKey = <String, SpellData>{};
    for (final quota in spellQuotas()) {
      for (final spell in quota.selected) {
        byKey.putIfAbsent(
          '${spell.name.toLowerCase()}|${spell.level}',
          () => spell,
        );
      }
    }
    return byKey.values.toList();
  }

  // -------------------------------------------------------------------------
  // Equipment
  // -------------------------------------------------------------------------

  List<EquipmentGroupView> get equipmentGroups {
    final result = <EquipmentGroupView>[];
    for (final group in classMechanics.equipmentGroups) {
      result.add(
        EquipmentGroupView(
          groupKey: 'class:${group.id}',
          sourceTitle: classData?.name ?? '',
          group: group,
        ),
      );
    }
    for (final group in backgroundMechanics.equipmentGroups) {
      result.add(
        EquipmentGroupView(
          groupKey: 'background:${group.id}',
          sourceTitle: background?.name ?? '',
          group: group,
        ),
      );
    }
    return result;
  }

  void setLoadoutSelection(String groupKey, String? optionKey) {
    if (optionKey == null || optionKey.isEmpty) {
      loadoutSelections.remove(groupKey);
    } else {
      loadoutSelections[groupKey] = optionKey;
    }
    flexibleSelections.removeWhere((key, _) => key.startsWith('$groupKey|'));
    notifyListeners();
  }

  String flexiblePromptKey(String groupKey, String optionKey, int index) =>
      '$groupKey|$optionKey|$index';

  List<FlexiblePromptView> get flexiblePrompts {
    final result = <FlexiblePromptView>[];
    for (final view in equipmentGroups) {
      final selectedKey = loadoutSelections[view.groupKey];
      if (selectedKey == null) continue;
      EquipmentOption? option;
      for (final o in view.group.options) {
        if (o.key == selectedKey) {
          option = o;
          break;
        }
      }
      if (option == null) continue;
      for (var i = 0; i < option.flexible.length; i++) {
        final key = flexiblePromptKey(view.groupKey, option.key, i);
        result.add(
          FlexiblePromptView(
            key: key,
            sourceTitle: view.sourceTitle,
            flexible: option.flexible[i],
            selected: flexibleSelections[key] ?? const [],
          ),
        );
      }
    }
    return result;
  }

  void setFlexibleSelection(String key, List<ItemData> items) {
    flexibleSelections[key] = List<ItemData>.from(items);
    notifyListeners();
  }

  ItemData _resolveEquipmentItem(EquipmentItemRef ref) {
    final keyName = ref.key.split('|').first.trim().toLowerCase();
    final refName = ref.name.trim().toLowerCase();
    final source = ref.source.toUpperCase();
    ItemData? fallback;
    for (final item in allItems) {
      final itemName = item.name.trim().toLowerCase();
      final matchesName =
          (!ref.custom && (itemName == keyName || itemName == refName)) ||
          (ref.custom && itemName == refName);
      if (!matchesName) continue;
      final itemSource = (item.meta?.source ?? '').toUpperCase();
      if (source.isNotEmpty && itemSource == source) return item;
      fallback ??= item;
    }
    if (fallback != null) return fallback;
    return ItemData(
      name: ref.name.isNotEmpty ? ref.name : (ref.displayName ?? ref.key),
      type: '',
      weight: '',
      value: '',
      text: '',
    );
  }

  List<EquipmentLine> get loadoutLines {
    final result = <EquipmentLine>[];
    for (final view in equipmentGroups) {
      final selectedKey = loadoutSelections[view.groupKey];
      if (selectedKey == null) continue;
      EquipmentOption? option;
      for (final o in view.group.options) {
        if (o.key == selectedKey) {
          option = o;
          break;
        }
      }
      if (option == null) continue;
      for (final ref in option.items) {
        result.add(
          EquipmentLine(
            item: _resolveEquipmentItem(ref),
            quantity: ref.quantity < 1 ? 1 : ref.quantity,
            custom: ref.custom,
          ),
        );
      }
    }
    return result;
  }

  EquipmentCurrency get loadoutCurrency {
    var total = const EquipmentCurrency();
    for (final view in equipmentGroups) {
      final selectedKey = loadoutSelections[view.groupKey];
      if (selectedKey == null) continue;
      for (final option in view.group.options) {
        if (option.key == selectedKey) {
          total = total + option.currency;
          break;
        }
      }
    }
    return total;
  }

  List<EquipmentLine> get effectiveEquipmentLines {
    final result = <EquipmentLine>[...loadoutLines];
    for (final key in flexibleSelections.keys) {
      final items = flexibleSelections[key] ?? const [];
      for (final item in items) {
        result.add(EquipmentLine(item: item, quantity: 1));
      }
    }
    for (final item in manualItems) {
      result.add(EquipmentLine(item: item, quantity: 1, manual: true));
    }
    return result;
  }

  /// Aggregated inventory used for review and saving.
  List<EquipmentLine> get aggregatedEquipment {
    final byKey = <String, EquipmentLine>{};
    for (final line in effectiveEquipmentLines) {
      final key =
          '${line.item.name.toLowerCase()}|${line.item.type}|'
          '${line.custom ? 'custom' : ''}';
      final existing = byKey[key];
      if (existing == null) {
        byKey[key] = line;
      } else {
        byKey[key] = EquipmentLine(
          item: existing.item,
          quantity: existing.quantity + line.quantity,
          custom: existing.custom,
          manual: existing.manual,
        );
      }
    }
    return byKey.values.toList();
  }

  void addManualItems(List<ItemData> items) {
    for (final item in items) {
      manualItems.add(item);
    }
    notifyListeners();
  }

  void setManualItems(List<ItemData> items) {
    manualItems
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  void removeManualItemAt(int index) {
    if (index < 0 || index >= manualItems.length) return;
    manualItems.removeAt(index);
    notifyListeners();
  }

  List<String> get equipmentIssues {
    final issues = <String>[];
    for (final prompt in flexiblePrompts) {
      if (prompt.selected.length != prompt.flexible.count) {
        issues.add(
          'Flexible picker incomplete: ${prompt.flexible.label} '
          '(${prompt.selected.length}/${prompt.flexible.count})',
        );
      } else if (prompt.selected.any(
        (item) => !flexibleEquipmentAccepts(prompt.flexible, item),
      )) {
        issues.add(
          'Flexible picker contains an item outside its category: '
          '${prompt.flexible.label}',
        );
      }
    }
    return issues;
  }

  bool get equipmentValid => equipmentIssues.isEmpty;

  // -------------------------------------------------------------------------
  // Hit points
  // -------------------------------------------------------------------------

  int get hitDieFaces {
    final cls = classData;
    if (cls == null) return 8;
    return classMechanics.hitDie ?? parseHitDieFaces(cls.hd);
  }

  @Deprecated('Use hitDieFaces')
  int get hitDie => hitDieFaces;

  int get _firstLevelHp => max(1, hitDieFaces + constitutionModifier);
  int get _perLevelMedian =>
      max(1, (hitDieFaces / 2).ceil() + 1 + constitutionModifier);

  int get medianHp {
    if (level <= 0) return 0;
    return _firstLevelHp + _perLevelMedian * (level - 1);
  }

  int get rolledHp {
    if (rolledHpParts.length != level) return 0;
    return rolledHpParts.fold(0, (a, b) => a + b);
  }

  void setHpMethod(String method) {
    hpMethod = method;
    if (method == 'roll' &&
        (rolledHpParts.length != level || rolledHpParts.isEmpty)) {
      rollHp();
      return;
    }
    notifyListeners();
  }

  void rollHp() {
    final parts = <int>[_firstLevelHp];
    for (var i = 1; i < level; i++) {
      final roll = _random.nextInt(hitDieFaces) + 1 + constitutionModifier;
      parts.add(max(1, roll));
    }
    rolledHpParts = parts;
    notifyListeners();
  }

  void setCustomHp(String raw) {
    final trimmed = raw.trim();
    hpCustomValue = trimmed.isEmpty ? null : int.tryParse(trimmed);
    notifyListeners();
  }

  int? get hpValue {
    switch (hpMethod) {
      case 'median':
        return medianHp;
      case 'roll':
        return rolledHpParts.length == level ? rolledHp : null;
      case 'custom':
        return hpCustomValue;
      default:
        return null;
    }
  }

  bool get hpValid {
    final value = hpValue;
    return value != null && value > 0;
  }

  String? get hpError {
    if (hpValid) return null;
    if (hpMethod == 'custom') return 'hpCustomInvalid';
    if (hpMethod == 'roll') return 'hpRollInvalid';
    return 'hpInvalid';
  }

  // -------------------------------------------------------------------------
  // Step validation, summary, save
  // -------------------------------------------------------------------------

  bool get canContinueCurrent {
    switch (currentStep) {
      case CreatorStepId.identity:
        return identityValid;
      case CreatorStepId.origin:
        return race != null && classData != null && background != null;
      case CreatorStepId.feat:
        return true;
      case CreatorStepId.abilities:
        return abilitiesValid;
      case CreatorStepId.skills:
        return skillsValid;
      case CreatorStepId.spells:
        return spellsValid;
      case CreatorStepId.equipment:
        return equipmentValid;
      case CreatorStepId.hitPoints:
        return hpValid;
      case CreatorStepId.review:
        return canCreate;
    }
  }

  bool isOptionalStep(CreatorStepId step) =>
      step == CreatorStepId.feat || step == CreatorStepId.equipment;

  bool isOptionalStepEmpty(CreatorStepId step) {
    switch (step) {
      case CreatorStepId.feat:
        return feat == null;
      case CreatorStepId.equipment:
        return manualItems.isEmpty &&
            loadoutSelections.isEmpty &&
            flexibleSelections.isEmpty;
      default:
        return false;
    }
  }

  void goToStep(CreatorStepId step) {
    if (!isStepReachable(step)) return;
    if (step == currentStep) return;
    currentStep = step;
    notifyListeners();
  }

  void goNext() {
    if (!canContinueCurrent) return;
    final step = currentStep;
    if (step == CreatorStepId.abilities) {
      commitAbilitiesAfterContinue();
    } else if (step != CreatorStepId.review) {
      completedSteps.add(step);
      if (isOptionalStep(step) && isOptionalStepEmpty(step)) {
        skippedOptional.add(step);
      } else {
        skippedOptional.remove(step);
      }
    }
    final next = nextStep;
    if (next != null) currentStep = next;
    notifyListeners();
  }

  void skipCurrentOptional() {
    if (!isOptionalStep(currentStep) || !isOptionalStepEmpty(currentStep)) {
      return;
    }
    final step = currentStep;
    if (step == CreatorStepId.feat) feat = null;
    if (step == CreatorStepId.equipment) {
      manualItems.clear();
      loadoutSelections.clear();
      flexibleSelections.clear();
    }
    completedSteps.add(step);
    skippedOptional.add(step);
    final next = nextStep;
    if (next != null) currentStep = next;
    notifyListeners();
  }

  void goBack() {
    final prev = previousStep;
    if (prev == null) return;
    currentStep = prev;
    notifyListeners();
  }

  bool get allStepsComplete {
    final steps = visibleSteps.where((s) => s != CreatorStepId.review);
    return steps.every(completedSteps.contains);
  }

  bool get canCreate =>
      allStepsComplete &&
      identityValid &&
      race != null &&
      classData != null &&
      background != null &&
      abilitiesValid &&
      skillsValid &&
      spellsValid &&
      equipmentValid &&
      hpValid;

  CharacterCreationRequest? buildRequest() {
    if (!canCreate) return null;
    final scores = finalScores!;
    final manual = allManualItems();
    final manualNotes = manual.map((item) {
      final checked = manualChecks[item.id] == true;
      final status = checked ? 'resolved' : 'open';
      final description = item.description.trim();
      return '[${item.title}] ($status)'
          '${description.isEmpty ? '' : ': $description'}';
    }).toList();
    return CharacterCreationRequest(
      name: name.trim(),
      level: level,
      race: race!,
      classData: classData!,
      background: background!,
      feat: feat,
      grantedFeats: [for (final origin in originFeatSources) origin.data],
      abilityScores: scores,
      hp: hpValue!,
      skillProficiencies: allSkillProficienciesMap,
      skillExpertise: allSkillExpertiseMap,
      savingThrows: {for (final s in savingThrows) s: true},
      spells: selectedSpells,
      equipment: aggregatedEquipment,
      currency: loadoutCurrency,
      toolProficiencies: toolProficiencies,
      languageProficiencies: languageProficiencies,
      armorProficiencies: armorProficiencies,
      weaponProficiencies: weaponProficiencies,
      manualNotes: manualNotes,
    );
  }

  /// Resets only pending state after the page is disposed; not used for
  /// persistence because drafts intentionally do not survive restarts.
  void disposeDraft() {
    _pendingChange = null;
    _pendingAffected = const [];
  }
}

class _OriginAbilitySource {
  final String title;
  final CreatorAbilityRules rules;
  final Map<String, int> extraFixed;
  final AbilityChoice? customPattern;

  const _OriginAbilitySource({
    required this.title,
    required this.rules,
    required this.extraFixed,
    required this.customPattern,
  });
}

class _FixedProficiencySets {
  final Set<String> skills;
  final Set<String> expertise;
  final Set<String> saves;
  final Set<String> tools;
  final Set<String> languages;
  final Set<String> armor;
  final Set<String> weapons;

  _FixedProficiencySets({
    required this.skills,
    required this.expertise,
    required this.saves,
    required this.tools,
    required this.languages,
    required this.armor,
    required this.weapons,
  });
}

class _GrantSource {
  final String key;
  final String title;
  final CreatorMechanics mechanics;
  final String legacySkills;
  final bool includeLegacy;

  const _GrantSource({
    required this.key,
    required this.title,
    required this.mechanics,
    required this.legacySkills,
    required this.includeLegacy,
  });
}

class _ClassSpellSummary {
  final String className;
  final String title;
  final int maxSpellLevel;
  final int cantripCount;
  final int? exactLeveledCount;
  final bool uncapped;
  final String? fallbackNote;
  final bool levelDepends;
  final bool dependsOnAbility;
  final String mode;

  const _ClassSpellSummary({
    required this.className,
    required this.title,
    required this.maxSpellLevel,
    required this.cantripCount,
    required this.exactLeveledCount,
    required this.uncapped,
    required this.fallbackNote,
    required this.levelDepends,
    this.dependsOnAbility = false,
    required this.mode,
  });

  int requiredLeveledCountFor(int abilityModifier) {
    if (exactLeveledCount != null) return exactLeveledCount!;
    return 1;
  }
}

class _SpellGrantSource {
  final String id;
  final String featKey;
  final String title;
  final String displayName;
  final List<CreatorSpellGrant> grants;
  final String? preset;

  const _SpellGrantSource({
    required this.id,
    required this.featKey,
    required this.title,
    required this.displayName,
    required this.grants,
    this.preset,
  });
}

String _abilityRulesFingerprint(CreatorAbilityRules? rules) {
  if (rules == null) return '';
  final fixed = rules.fixed.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  final fixedText = fixed.map((e) => '${e.key}:${e.value}').join(',');
  final choices = rules.choices
      .map((c) => '${c.from.join('+')}=>${c.amounts.join(',')}')
      .join('|');
  return 'f:$fixedText|c:$choices';
}

String _mechanicsProficiencyFingerprint(CreatorMechanics m) {
  String grant(CreatorProficiencyGrant g) {
    final fixed = [...g.fixed]..sort();
    final choices = g.choices
        .map((c) => '${c.count}:[${[...c.from]..sort()}]')
        .join(',');
    return '${g.kind}:${fixed.join(',')}:$choices';
  }

  final grants = m.proficiencyGrants.map(grant).join(';');
  final expertise = m.expertiseGrants.map(grant).join(';');
  return '$grants#$expertise';
}

String _mechanicsSpellFingerprint(CreatorMechanics m) {
  String rule(GrantedSpellRule r) {
    final keys = r.filter.keys.toList()..sort();
    final filter = keys.map((k) => '$k=${r.filter[k]}').join(',');
    return '${r.kind}:${r.count}:$filter:${r.frequency ?? ''}';
  }

  return m.spellGrants
      .map(
        (g) =>
            '${g.id}:${g.name}:${g.variant ?? ''}:${g.ability ?? ''}:'
            '${g.abilityChoices.join(',')}:[${g.rules.map(rule).join('|')}]',
      )
      .join(';');
}

extension _StringCaseExt on String {
  bool equalsIgnoreCase(String other) => toLowerCase() == other.toLowerCase();
}

const Set<String> _simpleWeaponNames = {
  'club',
  'dagger',
  'greatclub',
  'handaxe',
  'javelin',
  'light hammer',
  'mace',
  'quarterstaff',
  'sickle',
  'spear',
  'light crossbow',
  'dart',
  'shortbow',
  'sling',
};

/// Whether an item is allowed for a flexible creator equipment prompt.
bool flexibleEquipmentAccepts(FlexibleEquipment flexible, ItemData item) {
  final type = flexible.type.toLowerCase();
  final category = flexible.category.toLowerCase();
  final label = flexible.label.toLowerCase();
  final name = item.name.trim().toLowerCase();
  final itemType = item.type.trim().toUpperCase();

  final wantsWeapon =
      type.contains('weapon') ||
      label.contains('weapon') ||
      label.contains('waffe');
  if (wantsWeapon) {
    if (!isWikiWeaponItem(item)) return false;
    if (category.contains('martial')) {
      return !_simpleWeaponNames.contains(name);
    }
    if (category.contains('simple')) {
      return _simpleWeaponNames.contains(name);
    }
    return true;
  }

  final wantsShield =
      type.contains('shield') ||
      category.contains('shield') ||
      label.contains('shield') ||
      label.contains('schild');
  if (wantsShield) {
    return itemType == 'S' ||
        name.contains('shield') ||
        name.contains('schild');
  }

  final wantsArmor =
      type.contains('armor') ||
      category.contains('armor') ||
      label.contains('armor') ||
      label.contains('rüst');
  if (wantsArmor) return item.isArmorLike;

  final wantsTool =
      type.contains('tool') ||
      category.contains('tool') ||
      label.contains('tool') ||
      label.contains('werkzeug') ||
      type.contains('focus') ||
      label.contains('focus') ||
      label.contains('instrument');
  if (wantsTool) {
    return itemType == 'T' ||
        itemType == 'AF' ||
        itemType == 'INS' ||
        name.contains('tool') ||
        name.contains('instrument') ||
        name.contains('focus');
  }

  if (type.contains('gear') ||
      category.contains('gear') ||
      label.contains('gear') ||
      label.contains('adventuring') ||
      label.contains('pack')) {
    return !isWikiWeaponItem(item) && !item.isArmorLike;
  }
  return true;
}
