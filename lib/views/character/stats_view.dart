import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

String _abilityKeyForStatField(String field) {
  switch (field) {
    case Defines.statDEX:
      return 'DEX';
    case Defines.statCON:
      return 'CON';
    case Defines.statINT:
      return 'INT';
    case Defines.statWIS:
      return 'WIS';
    case Defines.statCHA:
      return 'CHA';
    case Defines.statSTR:
    default:
      return 'STR';
  }
}

String _abilityKeyForSaveField(String field) {
  switch (field) {
    case Defines.saveDex:
      return 'DEX';
    case Defines.saveCon:
      return 'CON';
    case Defines.saveInt:
      return 'INT';
    case Defines.saveWis:
      return 'WIS';
    case Defines.saveCha:
      return 'CHA';
    case Defines.saveStr:
    default:
      return 'STR';
  }
}

const Map<String, String> _rollSkillAbilityKeys = {
  Defines.skillAcrobatics: 'DEX',
  Defines.skillAnimalHandling: 'WIS',
  Defines.skillArcana: 'INT',
  Defines.skillAthletics: 'STR',
  Defines.skillDeception: 'CHA',
  Defines.skillHistory: 'INT',
  Defines.skillInsight: 'WIS',
  Defines.skillIntimidation: 'CHA',
  Defines.skillInvestigation: 'INT',
  Defines.skillMedicine: 'WIS',
  Defines.skillNature: 'INT',
  Defines.skillPerception: 'WIS',
  Defines.skillPerformance: 'CHA',
  Defines.skillPersuasion: 'CHA',
  Defines.skillReligion: 'INT',
  Defines.skillSleightOfHand: 'DEX',
  Defines.skillStealth: 'DEX',
  Defines.skillSurvival: 'WIS',
};

class StatsPage extends StatefulWidget {
  final CharacterDataSource profileManager;

  const StatsPage({super.key, required this.profileManager});

  @override
  StatsPageState createState() => StatsPageState();
}

class StatsPageState extends State<StatsPage> {
  late final RollStorage _rollStorage = widget.profileManager is RollStorage
      ? widget.profileManager as RollStorage
      : InMemoryRollStorage();

  int? get _activeCharacterId => widget.profileManager is ProfileManager
      ? (widget.profileManager as ProfileManager).selectedID
      : null;

  String? get _activeCharacterName => widget.profileManager is ProfileManager
      ? (widget.profileManager as ProfileManager).selectedProfile
      : null;

  Future<CharacterRollSnapshot> _loadRollSnapshot() =>
      CharacterRollResolver(widget.profileManager).loadSnapshot();

  Future<void> _openRoll(
    RollContextKind kind,
    String contextName,
    DiceExpression Function(CharacterRollSnapshot snapshot) buildExpression,
  ) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final snapshot = await _loadRollSnapshot();
      if (!mounted) return;
      await openCheckDiceTray(
        context,
        storage: _rollStorage,
        snapshot: snapshot,
        expression: buildExpression(snapshot),
        contextKind: kind,
        contextName: contextName,
        characterId: _activeCharacterId,
        characterName: _activeCharacterName,
      );
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _rollAbility(String field, String name) {
    final key = _abilityKeyForStatField(field);
    return _openRoll(
      RollContextKind.abilityCheck,
      name,
      (snapshot) => snapshot.abilityCheck(key),
    );
  }

  Future<void> _rollSave(String field, String name) {
    final key = _abilityKeyForSaveField(field);
    return _openRoll(
      RollContextKind.savingThrow,
      name,
      (snapshot) => snapshot.savingThrow(key),
    );
  }

  Future<void> _rollSkill(String field, String name) {
    final key = _rollSkillAbilityKeys[field] ?? 'INT';
    return _openRoll(
      RollContextKind.skillCheck,
      name,
      (snapshot) => snapshot.skillCheck(field, key),
    );
  }

  int strength = 10;
  int dexterity = 10;
  int constitution = 10;
  int intelligence = 10;
  int wisdom = 10;
  int charisma = 10;

  int proficiencyBonus = 0;

  int saveStrProficiency = 0;
  int saveDexProficiency = 0;
  int saveConProficiency = 0;
  int saveIntProficiency = 0;
  int saveWisProficiency = 0;
  int saveChaProficiency = 0;

  int skillProfAcro = 0;
  int skillProfAnim = 0;
  int skillProfArca = 0;
  int skillProfAthl = 0;
  int skillProfDece = 0;
  int skillProfHist = 0;
  int skillProfInsi = 0;
  int skillProfInti = 0;
  int skillProfInve = 0;
  int skillProfMedi = 0;
  int skillProfNatu = 0;
  int skillProfPerc = 0;
  int skillProfPerf = 0;
  int skillProfPers = 0;
  int skillProfReli = 0;
  int skillProfSlei = 0;
  int skillProfStea = 0;
  int skillProfSurv = 0;
  int skillJack = 0;

  int skillExAcro = 0;
  int skillExAnim = 0;
  int skillExArca = 0;
  int skillExAthl = 0;
  int skillExDece = 0;
  int skillExHist = 0;
  int skillExInsi = 0;
  int skillExInti = 0;
  int skillExInve = 0;
  int skillExMedi = 0;
  int skillExNatu = 0;
  int skillExPerc = 0;
  int skillExPerf = 0;
  int skillExPers = 0;
  int skillExReli = 0;
  int skillExSlei = 0;
  int skillExStea = 0;
  int skillExSurv = 0;

  final Map<String, int> _sourceSaveBonuses = {};
  final Map<String, int> _sourceSkillBonuses = {};
  final Map<String, int> _sourceSkillPassives = {};

  @override
  void initState() {
    super.initState();
    _loadCharacterData();
  }

  void refreshContent() {
    _loadCharacterData();
  }

  Future<void> updateStats(String field, dynamic newScore) async {
    await widget.profileManager.updateStats(field: field, value: newScore);
    setState(() {
      _loadCharacterData();
    });
  }

  Future<void> updateSaves(String field, dynamic newScore) async {
    await widget.profileManager.updateSavingThrows(
      field: field,
      value: newScore,
    );
    setState(() {
      _loadCharacterData();
    });
  }

  Future<void> updateSkills(
    String field,
    int proficiency,
    int? expertise,
  ) async {
    await widget.profileManager.updateSkills(
      skill: field,
      proficiency: proficiency,
      expertise: expertise,
    );
    setState(() {
      _loadCharacterData();
    });
  }

  Future<void> _loadCharacterData() async {
    // Load character data in parallel, then apply one rebuild.
    final results = await Future.wait([
      widget.profileManager.getStats(),
      widget.profileManager.getSavingThrows(),
      widget.profileManager.getSkills(),
    ]);
    final stats = results[0];
    final saves = results[1];
    final skills = results[2];

    if (!mounted) return;

    setState(() {
      // Loading stats
      if (stats.isNotEmpty) {
        Map<String, dynamic> characterStats = stats.first;
        strength = characterStats[Defines.statSTR] ?? 10;
        dexterity = characterStats[Defines.statDEX] ?? 10;
        constitution = characterStats[Defines.statCON] ?? 10;
        intelligence = characterStats[Defines.statINT] ?? 10;
        wisdom = characterStats[Defines.statWIS] ?? 10;
        charisma = characterStats[Defines.statCHA] ?? 10;
        proficiencyBonus = characterStats[Defines.statProficiencyBonus] ?? 0;
      }

      // Loading saving throws
      if (saves.isNotEmpty) {
        Map<String, dynamic> characterStats = saves.first;
        _sourceSaveBonuses.clear();
        for (final entry in characterStats.entries) {
          if (entry.value is Map) continue;
          if (entry.value is int) {
            if (entry.key.startsWith('saveBonus_')) {
              _sourceSaveBonuses[entry.key.substring('saveBonus_'.length)] =
                  entry.value as int;
            }
          }
        }
        saveStrProficiency = characterStats[Defines.saveStr] ?? 0;
        saveDexProficiency = characterStats[Defines.saveDex] ?? 0;
        saveConProficiency = characterStats[Defines.saveCon] ?? 0;
        saveIntProficiency = characterStats[Defines.saveInt] ?? 0;
        saveWisProficiency = characterStats[Defines.saveWis] ?? 0;
        saveChaProficiency = characterStats[Defines.saveCha] ?? 0;
      }

      // Loading skills and expertise
      if (skills.isNotEmpty) {
        for (var skill in skills) {
          if (skill['skill'] is String) {
            if (skill['total'] is int) {
              _sourceSkillBonuses[skill['skill']] = skill['total'];
            }
            if (skill['passive'] is int) {
              _sourceSkillPassives[skill['skill']] = skill['passive'];
            }
          }
          final proficiency = skill['proficiency'] ?? 0;
          final expertise = skill['expertise'] ?? 0;
          switch (skill['skill']) {
            case Defines.skillAcrobatics:
              skillProfAcro = proficiency;
              skillExAcro = expertise;
              break;
            case Defines.skillAnimalHandling:
              skillProfAnim = proficiency;
              skillExAnim = expertise;
              break;
            case Defines.skillArcana:
              skillProfArca = proficiency;
              skillExArca = expertise;
              break;
            case Defines.skillAthletics:
              skillProfAthl = proficiency;
              skillExAthl = expertise;
              break;
            case Defines.skillDeception:
              skillProfDece = proficiency;
              skillExDece = expertise;
              break;
            case Defines.skillHistory:
              skillProfHist = proficiency;
              skillExHist = expertise;
              break;
            case Defines.skillInsight:
              skillProfInsi = proficiency;
              skillExInsi = expertise;
              break;
            case Defines.skillIntimidation:
              skillProfInti = proficiency;
              skillExInti = expertise;
              break;
            case Defines.skillInvestigation:
              skillProfInve = proficiency;
              skillExInve = expertise;
              break;
            case Defines.skillMedicine:
              skillProfMedi = proficiency;
              skillExMedi = expertise;
              break;
            case Defines.skillNature:
              skillProfNatu = proficiency;
              skillExNatu = expertise;
              break;
            case Defines.skillPerception:
              skillProfPerc = proficiency;
              skillExPerc = expertise;
              break;
            case Defines.skillPerformance:
              skillProfPerf = proficiency;
              skillExPerf = expertise;
              break;
            case Defines.skillPersuasion:
              skillProfPers = proficiency;
              skillExPers = expertise;
              break;
            case Defines.skillReligion:
              skillProfReli = proficiency;
              skillExReli = expertise;
              break;
            case Defines.skillSleightOfHand:
              skillProfSlei = proficiency;
              skillExSlei = expertise;
              break;
            case Defines.skillStealth:
              skillProfStea = proficiency;
              skillExStea = expertise;
              break;
            case Defines.skillSurvival:
              skillProfSurv = proficiency;
              skillExSurv = expertise;
              break;
            case Defines.skillJackofAllTrades:
              skillJack = proficiency;
              break;
          }
        }
      }
    });
  }

  String _abilityIconForField(String field) {
    switch (field) {
      case Defines.statSTR:
        return DndIcons.strength;
      case Defines.statDEX:
        return DndIcons.dexterity;
      case Defines.statCON:
        return DndIcons.constitution;
      case Defines.statINT:
        return DndIcons.intelligence;
      case Defines.statWIS:
        return DndIcons.wisdom;
      case Defines.statCHA:
        return DndIcons.charisma;
    }
    return DndIcons.d20;
  }

  Widget _buildHeader(String title, String iconAsset) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DndSectionHeader(title: title, iconAsset: iconAsset),
    );
  }

  Widget _divider(DndPalette p, {double indent = 14}) =>
      Divider(height: 1, indent: indent, endIndent: 14, color: p.divider);

  Widget _buildStatRow(
    String statName,
    int abilityScore,
    String field,
    String iconAsset,
    Color color,
  ) {
    final p = DndPalette.of(context);
    int abilityModifier = ((abilityScore - 10) / 2).floor();

    final card = Builder(
      builder: (triggerContext) => DndCard(
        padding: const EdgeInsets.all(12),
        accentColor: color,
        onTap: () => _showEditDialog(statName, abilityScore, field),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                DndIconBadge(
                  asset: iconAsset,
                  size: 28,
                  iconSize: 15,
                  color: color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: p.textSecondary,
                    ),
                  ),
                ),
                Tooltip(
                  message: AppLocalizations.of(context)!.edit,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: p.textMuted,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context)!
                      .rollQuickRoll(statName),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () => _rollAbility(field, statName),
                  icon: DndIcon(DndIcons.roll, size: 17, color: p.gold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                DndAnimatedNumber(
                  value: abilityScore,
                  pulse: true,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: DndAnimatedNumber(
                    value: abilityModifier,
                    formatter: (value) => value >= 0 ? '+$value' : '$value',
                    pulse: true,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: abilityModifier >= 0 ? p.success : p.error,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return Tooltip(
      message: AppLocalizations.of(context)!.tapToEdit,
      child: Semantics(
        button: true,
        label: '${AppLocalizations.of(context)!.edit} $statName',
        child: card,
      ),
    );
  }

  Future<void> _showEditDialog(
    String statName,
    int currentScore,
    String field,
  ) async {
    final loc = AppLocalizations.of(context)!;
    int newScore = currentScore;

    await showDndDialog(
      context: context,
      builder: (context) {
        final dp = DndPalette.of(context);
        return StatefulBuilder(
          builder: (context, setState) {
            return DndDialog(
              title: '${loc.edit} $statName',
              iconAsset: _abilityIconForField(field),
              content: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: dp.surfaceAlt,
                      side: BorderSide(color: dp.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(DndRadius.sm),
                      ),
                    ),
                    icon: Icon(Icons.remove_rounded, color: dp.damage),
                    onPressed: () {
                      if (newScore > 0) {
                        setState(() {
                          newScore--;
                        });
                      }
                    },
                  ),
                  SizedBox(
                    width: 84,
                    child: Text(
                      '$newScore',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: dp.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: dp.surfaceAlt,
                      side: BorderSide(color: dp.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(DndRadius.sm),
                      ),
                    ),
                    icon: Icon(Icons.add_rounded, color: dp.success),
                    onPressed: () {
                      setState(() {
                        newScore++;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: () async {
                    updateStats(field, newScore);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showSavingThrowDialog(
    String statName,
    int proficiency,
    String field,
  ) async {
    final loc = AppLocalizations.of(context)!;
    await showDndDialog(
      context: context,
      builder: (context) {
        final dp = DndPalette.of(context);
        return StatefulBuilder(
          builder: (context, setState) {
            return DndDialog(
              title: '${loc.savingThrowfor} $statName',
              iconAsset: DndIcons.savingThrow,
              content: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  loc.proficiencyBonus,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: dp.textPrimary,
                  ),
                ),
                value: proficiency == 1,
                onChanged: (bool? value) {
                  setState(() {
                    proficiency = value == true ? 1 : 0;
                  });
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: () async {
                    updateSaves(field, proficiency);
                    if (mounted) {
                      setState(() {
                        _loadCharacterData();
                      });
                    }
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSavingThrowRow(
    String statName,
    int proficiency,
    String field,
    int abilityScore,
  ) {
    final p = DndPalette.of(context);
    int abilityModifier = ((abilityScore - 10) / 2).floor();
    int savingThrowBonus =
        _sourceSaveBonuses[field] ??
        (proficiency == 1
            ? abilityModifier + proficiencyBonus
            : abilityModifier);

    final isProficient = proficiency == 1;

    final loc = AppLocalizations.of(context)!;
    return Tooltip(
      message: loc.tapToEdit,
      child: Semantics(
        button: true,
        label: '${loc.edit} $statName',
        child: Builder(
          builder: (rowContext) => InkWell(
            onTap: () => _showSavingThrowDialog(statName, proficiency, field),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  DndIconBadge(
                    asset: DndIcons.savingThrow,
                    size: 34,
                    iconSize: 18,
                    color: isProficient ? p.gold : p.textMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      statName,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if (isProficient)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.gold,
                        ),
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DndAnimatedNumber(
                        value: savingThrowBonus,
                        formatter: (value) => value >= 0 ? '+$value' : '$value',
                        pulse: true,
                        style: TextStyle(
                          fontFamily: 'Cinzel',
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: isProficient ? p.gold : p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.edit_rounded, size: 11, color: p.textMuted),
                    ],
                  ),
                  IconButton(
                    tooltip: loc.rollQuickRoll(statName),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    padding: EdgeInsets.zero,
                    onPressed: () => _rollSave(field, statName),
                    icon: DndIcon(DndIcons.roll, size: 18, color: p.gold),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSkillDialog(
    String skillName,
    int proficiency,
    int hasExpertise,
    String field,
  ) async {
    final loc = AppLocalizations.of(context)!;
    await showDndDialog(
      context: context,
      builder: (context) {
        final dp = DndPalette.of(context);
        return StatefulBuilder(
          builder: (context, setState) {
            return DndDialog(
              title: '${loc.editskillfor} $skillName',
              iconAsset: DndIcons.skillIcon(field),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      loc.proficiency,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: dp.textPrimary,
                      ),
                    ),
                    value: proficiency == 1,
                    onChanged: (bool? value) {
                      setState(() {
                        proficiency = value == true ? 1 : 0;
                        if (proficiency == 0) {
                          hasExpertise = 0;
                        }
                      });
                    },
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      loc.expertise,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: proficiency == 1 ? dp.textPrimary : dp.textMuted,
                      ),
                    ),
                    value: hasExpertise == 1,
                    onChanged: proficiency == 1
                        ? (bool? value) {
                            setState(() {
                              hasExpertise = value == true ? 1 : 0;
                            });
                          }
                        : null,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      loc.jack,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: dp.textPrimary,
                      ),
                    ),
                    value: skillJack == 1,
                    onChanged: (bool? value) {
                      setState(() {
                        skillJack = value == true ? 1 : 0;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: () async {
                    updateSkills(field, proficiency, hasExpertise);
                    updateSkills(Defines.skillJackofAllTrades, skillJack, null);
                    if (mounted) {
                      setState(() {
                        _loadCharacterData();
                      });
                    }
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSkillRow(
    String skillName,
    int proficiency,
    int hasExpertise,
    String field,
    int abilityScore,
  ) {
    final p = DndPalette.of(context);
    final loc = AppLocalizations.of(context)!;
    int abilityModifier = ((abilityScore - 10) / 2).floor();

    int skillBonus = _sourceSkillBonuses[field] ?? abilityModifier;

    if (_sourceSkillBonuses.containsKey(field)) {
      // Foundry supplies the final total, including item and feature bonuses.
    } else if (skillJack == 1 && proficiency != 1 && hasExpertise != 1) {
      skillBonus += 1;
    } else {
      if (proficiency == 1) {
        skillBonus += proficiencyBonus;
        if (hasExpertise == 1) {
          skillBonus += proficiencyBonus;
        }
      }
    }

    final isProficient = proficiency == 1;
    final isExpertise = hasExpertise == 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          DndIconBadge(
            asset: DndIcons.skillIcon(field),
            size: 34,
            iconSize: 18,
            color: isProficient ? p.gold : p.textMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              skillName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ),
          if (isProficient)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: Tooltip(
                message: isExpertise ? loc.expertise : loc.proficiency,
                child: DndIcon(
                  isExpertise
                      ? DndIcons.proficiencyExpertise
                      : DndIcons.proficiencyProficient,
                  size: 16,
                  color: p.gold,
                ),
              ),
            ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: '${loc.edit} $skillName',
            child: Tooltip(
              message: loc.edit,
              child: Builder(
                builder: (bonusContext) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _showSkillDialog(
                    skillName,
                    proficiency,
                    hasExpertise,
                    field,
                  ),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 50),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(DndRadius.sm),
                      border: Border.all(
                        color: isProficient
                            ? p.gold.withValues(alpha: 0.45)
                            : p.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DndAnimatedNumber(
                          value: skillBonus,
                          formatter: (value) =>
                              value >= 0 ? '+$value' : '$value',
                          pulse: true,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: isProficient ? p.gold : p.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.edit_rounded, size: 11, color: p.textMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            tooltip: loc.rollQuickRoll(skillName),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            padding: EdgeInsets.zero,
            onPressed: () => _rollSkill(field, skillName),
            icon: DndIcon(DndIcons.roll, size: 17, color: p.gold),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillsSection() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    final List<Map<String, dynamic>> skillData = [
      {
        'name': loc.skillAcrobatics,
        'prof': skillProfAcro,
        'ex': skillExAcro,
        'define': Defines.skillAcrobatics,
        'ability': dexterity,
        'description': loc.skillAcrobaticsDescription,
        'attribute': loc.dexterityShort,
      },
      {
        'name': loc.skillAnimalHandling,
        'prof': skillProfAnim,
        'ex': skillExAnim,
        'define': Defines.skillAnimalHandling,
        'ability': wisdom,
        'description': loc.skillAnimalHandlingDescription,
        'attribute': loc.wisdomShort,
      },
      {
        'name': loc.skillArcana,
        'prof': skillProfArca,
        'ex': skillExArca,
        'define': Defines.skillArcana,
        'ability': intelligence,
        'description': loc.skillArcanaDescription,
        'attribute': loc.intelligenceShort,
      },
      {
        'name': loc.skillAthletics,
        'prof': skillProfAthl,
        'ex': skillExAthl,
        'define': Defines.skillAthletics,
        'ability': strength,
        'description': loc.skillAthleticsDescription,
        'attribute': loc.strengthShort,
      },
      {
        'name': loc.skillDeception,
        'prof': skillProfDece,
        'ex': skillExDece,
        'define': Defines.skillDeception,
        'ability': charisma,
        'description': loc.skillDeceptionDescription,
        'attribute': loc.charismaShort,
      },
      {
        'name': loc.skillHistory,
        'prof': skillProfHist,
        'ex': skillExHist,
        'define': Defines.skillHistory,
        'ability': intelligence,
        'description': loc.skillHistoryDescription,
        'attribute': loc.intelligenceShort,
      },
      {
        'name': loc.skillInsight,
        'prof': skillProfInsi,
        'ex': skillExInsi,
        'define': Defines.skillInsight,
        'ability': wisdom,
        'description': loc.skillInsightDescription,
        'attribute': loc.wisdomShort,
      },
      {
        'name': loc.skillIntimidation,
        'prof': skillProfInti,
        'ex': skillExInti,
        'define': Defines.skillIntimidation,
        'ability': charisma,
        'description': loc.skillIntimidationDescription,
        'attribute': loc.charismaShort,
      },
      {
        'name': loc.skillInvestigation,
        'prof': skillProfInve,
        'ex': skillExInve,
        'define': Defines.skillInvestigation,
        'ability': intelligence,
        'description': loc.skillInvestigationDescription,
        'attribute': loc.intelligenceShort,
      },
      {
        'name': loc.skillMedicine,
        'prof': skillProfMedi,
        'ex': skillExMedi,
        'define': Defines.skillMedicine,
        'ability': wisdom,
        'description': loc.skillMedicineDescription,
        'attribute': loc.wisdomShort,
      },
      {
        'name': loc.skillNature,
        'prof': skillProfNatu,
        'ex': skillExNatu,
        'define': Defines.skillNature,
        'ability': intelligence,
        'description': loc.skillNatureDescription,
        'attribute': loc.intelligenceShort,
      },
      {
        'name': loc.skillPerception,
        'prof': skillProfPerc,
        'ex': skillExPerc,
        'define': Defines.skillPerception,
        'ability': wisdom,
        'description': loc.skillPerceptionDescription,
        'attribute': loc.wisdomShort,
      },
      {
        'name': loc.skillPerformance,
        'prof': skillProfPerf,
        'ex': skillExPerf,
        'define': Defines.skillPerformance,
        'ability': charisma,
        'description': loc.skillPerformanceDescription,
        'attribute': loc.charismaShort,
      },
      {
        'name': loc.skillPersuasion,
        'prof': skillProfPers,
        'ex': skillExPers,
        'define': Defines.skillPersuasion,
        'ability': charisma,
        'description': loc.skillPersuasionDescription,
        'attribute': loc.charismaShort,
      },
      {
        'name': loc.skillReligion,
        'prof': skillProfReli,
        'ex': skillExReli,
        'define': Defines.skillReligion,
        'ability': intelligence,
        'description': loc.skillReligionDescription,
        'attribute': loc.intelligenceShort,
      },
      {
        'name': loc.skillSleightOfHand,
        'prof': skillProfSlei,
        'ex': skillExSlei,
        'define': Defines.skillSleightOfHand,
        'ability': dexterity,
        'description': loc.skillSleightOfHandDescription,
        'attribute': loc.dexterityShort,
      },
      {
        'name': loc.skillStealth,
        'prof': skillProfStea,
        'ex': skillExStea,
        'define': Defines.skillStealth,
        'ability': dexterity,
        'description': loc.skillStealthDescription,
        'attribute': loc.dexterityShort,
      },
      {
        'name': loc.skillSurvival,
        'prof': skillProfSurv,
        'ex': skillExSurv,
        'define': Defines.skillSurvival,
        'ability': wisdom,
        'description': loc.skillSurvivalDescription,
        'attribute': loc.wisdomShort,
      },
    ];

    skillData.sort((a, b) => a['name'].compareTo(b['name']));

    return DndCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (int index = 0; index < skillData.length; index++) ...[
            Builder(
              builder: (skillContext) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final skill = skillData[index];
                  showDndDialog(
                    context: context,
                    builder: (dialogContext) => DndDialog(
                      title: '${skill['name']} (${skill['attribute']})',
                      iconAsset: DndIcons.skillIcon(skill['define']),
                      content: Text(
                        skill['description'] ?? '',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          height: 1.5,
                          color: DndPalette.of(dialogContext).textSecondary,
                        ),
                      ),
                      actions: [
                        FilledButton(
                          onPressed: () => Navigator.of(dialogContext).pop(),
                          child: Text(loc.ok),
                        ),
                      ],
                    ),
                  );
                },
                child: _buildSkillRow(
                  skillData[index]['name'],
                  skillData[index]['prof'],
                  skillData[index]['ex'],
                  skillData[index]['define'],
                  skillData[index]['ability'],
                ),
              ),
            ),
            if (index != skillData.length - 1)
              Divider(height: 1, indent: 60, color: p.divider),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    final abilities = [
      {
        'name': loc.strength,
        'score': strength,
        'field': Defines.statSTR,
        'icon': DndIcons.strength,
        'color': p.accentOrange,
      },
      {
        'name': loc.dexterity,
        'score': dexterity,
        'field': Defines.statDEX,
        'icon': DndIcons.dexterity,
        'color': p.accentTeal,
      },
      {
        'name': loc.constitution,
        'score': constitution,
        'field': Defines.statCON,
        'icon': DndIcons.constitution,
        'color': p.accentPink,
      },
      {
        'name': loc.intelligence,
        'score': intelligence,
        'field': Defines.statINT,
        'icon': DndIcons.intelligence,
        'color': p.accentCyan,
      },
      {
        'name': loc.wisdom,
        'score': wisdom,
        'field': Defines.statWIS,
        'icon': DndIcons.wisdom,
        'color': p.accentPurple,
      },
      {
        'name': loc.charisma,
        'score': charisma,
        'field': Defines.statCHA,
        'icon': DndIcons.charisma,
        'color': p.accentYellow,
      },
    ];

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 520;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isCompact ? 16 : 20,
              16,
              isCompact ? 16 : 20,
              32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(loc.statistic, DndIcons.character),
                LayoutBuilder(
                  builder: (context, gridConstraints) {
                    final columns = gridConstraints.maxWidth >= 560 ? 3 : 2;
                    const spacing = 10.0;
                    final tileWidth =
                        (gridConstraints.maxWidth - spacing * (columns - 1)) /
                        columns;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final ability in abilities)
                          SizedBox(
                            width: tileWidth,
                            child: _buildStatRow(
                              ability['name'] as String,
                              ability['score'] as int,
                              ability['field'] as String,
                              ability['icon'] as String,
                              ability['color'] as Color,
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                _buildHeader(loc.savingThrows, DndIcons.savingThrow),
                DndCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _buildSavingThrowRow(
                        loc.strength,
                        saveStrProficiency,
                        Defines.saveStr,
                        strength,
                      ),
                      _divider(p),
                      _buildSavingThrowRow(
                        loc.dexterity,
                        saveDexProficiency,
                        Defines.saveDex,
                        dexterity,
                      ),
                      _divider(p),
                      _buildSavingThrowRow(
                        loc.constitution,
                        saveConProficiency,
                        Defines.saveCon,
                        constitution,
                      ),
                      _divider(p),
                      _buildSavingThrowRow(
                        loc.intelligence,
                        saveIntProficiency,
                        Defines.saveInt,
                        intelligence,
                      ),
                      _divider(p),
                      _buildSavingThrowRow(
                        loc.wisdom,
                        saveWisProficiency,
                        Defines.saveWis,
                        wisdom,
                      ),
                      _divider(p),
                      _buildSavingThrowRow(
                        loc.charisma,
                        saveChaProficiency,
                        Defines.saveCha,
                        charisma,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildHeader(loc.skills, DndIcons.skillCheck),
                _buildSkillsSection(),
              ],
            ),
          );
        },
      ),
    );
  }
}
