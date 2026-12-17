import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/views/character_creator/creator_views.dart';
import 'package:material_ui/material_ui.dart';

class CharacterCreatorPage extends StatefulWidget {
  final WikiParser wikiParser;
  final ProfileManager profileManager;
  const CharacterCreatorPage({
    super.key,
    required this.wikiParser,
    required this.profileManager,
  });

  @override
  State<CharacterCreatorPage> createState() => _CharacterCreatorPageState();
}

class _CharacterCreatorPageState extends State<CharacterCreatorPage> {
  final TextEditingController _nameController = TextEditingController();

  bool raceSelected = false;
  bool classSelected = false;
  bool backgroundSelected = false;
  bool featSelected = false;
  bool skillsSelected = false;
  bool abilityScoresSet = false;
  bool spellsSelected = false;
  bool itemsSelected = false;
  bool hpSet = false;

  RaceData? _selectedRace;
  ClassData? _selectedClass;
  BackgroundData? _selectedBackground;
  FeatData? _selectedFeat;
  Map<String, int>? _selectedFinalScores;
  Map<String, bool>? _selectedProficiencies;
  Map<String, bool>? _selectedExpertise;
  List<String>? _selectedSavingThrows;
  List<SpellData> _selectedSpells = [];
  List<ItemData> _selectedItems = [];
  int _selectedLevel = 1;
  int? _selectedHP;

  // Persistent state for sub-pages
  Map<String, dynamic>? _abilityScoreState;
  Map<String, dynamic>? _skillSelectionState;
  Map<String, dynamic>? _hpSelectionState;
  bool _isSaving = false;
  String? _nameError;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  int _maxSpellLevelFor(ClassData classData, int level) {
    final autolevels = classData.autolevels;
    if (autolevels.isEmpty) return -1;
    final autolevel = autolevels.firstWhere(
      (entry) => int.tryParse(entry.level) == level && entry.slots != null,
      orElse: () => autolevels.firstWhere(
        (entry) => entry.slots != null,
        orElse: () => autolevels.first,
      ),
    );
    final slots = autolevel.slots?.slots;
    if (slots == null || slots.isEmpty) return -1;
    var maxLevel = -1;
    for (var i = 0; i < slots.length; i++) {
      if (slots[i] > 0) maxLevel = i;
    }
    return maxLevel;
  }

  bool _isEligibleCreatorSpell(
    SpellData spell,
    ClassData classData,
    int maxLevel,
  ) {
    if (!spell.classes.contains(classData.name)) return false;
    final spellLevel = int.tryParse(spell.level) ?? 0;
    return spellLevel <= maxLevel;
  }

  bool _hasSpells() {
    if (_selectedClass == null) return false;
    // Check if class has spellcasting ability defined
    if (_selectedClass!.spellAbility.isNotEmpty) return true;
    // Fallback: check if any autolevel has slots defined
    return _selectedClass!.autolevels.any(
      (al) => al.slots != null && al.slots!.slots.isNotEmpty,
    );
  }

  int _completedSteps() {
    int done = 0;
    if (raceSelected) done++;
    if (classSelected) done++;
    if (backgroundSelected) done++;
    if (skillsSelected) done++;
    if (abilityScoresSet) done++;
    if (itemsSelected) done++;
    if (hpSet) done++;
    if (_hasSpells() && spellsSelected) done++;
    return done;
  }

  int _totalSteps() => 7 + (_hasSpells() ? 1 : 0);

  Future<void> _onCreateCharacter() async {
    if (_isSaving) return;
    final loc = AppLocalizations.of(context)!;
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = loc.nameRequired);
      return;
    }
    if (_nameError != null) {
      setState(() => _nameError = null);
    }

    // Check required steps including spell selection for spellcasting classes
    bool allStepsComplete =
        raceSelected &&
        classSelected &&
        backgroundSelected &&
        skillsSelected &&
        abilityScoresSet &&
        (_hasSpells() ? spellsSelected : true) &&
        hpSet;

    if (!allStepsComplete) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.completeallsteps)));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.profileManager.characterCreator(
        name,
        _selectedRace!,
        _selectedClass!,
        _selectedBackground!,
        _selectedFeat,
        _selectedFinalScores!,
        _selectedLevel,
        _selectedHP!,
        _selectedProficiencies,
        _selectedExpertise,
        _selectedSavingThrows,
        _selectedSpells,
        _selectedItems,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  void _navigateTo<T>(Widget page, void Function(T? result) onReturn) {
    Navigator.of(context)
        .push<T>(MaterialPageRoute(builder: (_) => page))
        .then((result) {
          onReturn(result);
        });
  }

  String _stepIcon(AppLocalizations loc, String title) {
    if (title == loc.chooserace) return DndIcons.person;
    if (title == loc.chooseclass) {
      return DndIcons.classIcon(_selectedClass?.name);
    }
    if (title == loc.choosebackground) return DndIcons.book;
    if (title == loc.choosefeat) return DndIcons.star;
    if (title == loc.chooseskills) return DndIcons.skillCheck;
    if (title == loc.setabilityscores) return DndIcons.d20;
    if (title == loc.choosespells) return DndIcons.spell;
    if (title == loc.setHitPoints) return DndIcons.hpFull;
    if (title == loc.chooseitems) return DndIcons.backpack;
    return DndIcons.character;
  }

  Widget _buildStepTile({
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    required bool completed,
    required bool enabled,
  }) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final iconAsset = _stepIcon(loc, title);

    final card = DndCard(
      onTap: enabled ? onTap : null,
      accentColor: completed ? p.accentTeal : (enabled ? p.gold : null),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          DndIconBadge(
            asset: iconAsset,
            size: 42,
            iconSize: 22,
            color: !enabled ? p.textMuted : (completed ? p.accentTeal : p.gold),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: enabled ? p.textPrimary : p.textMuted,
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (completed)
            DndIcon(
              DndIcons.proficiencyProficient,
              size: 22,
              color: p.accentTeal,
            )
          else
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: enabled
                  ? p.textSecondary
                  : p.textMuted.withValues(alpha: 0.5),
            ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(opacity: enabled ? 1 : 0.55, child: card),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final shouldPop = await _showExitConfirmationDialog(context);
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: loc.characterCreator,
          iconAsset: DndIcons.character,
          actions: [
            Tooltip(
              message: loc.level,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: DropdownButton<int>(
                  // ignore: deprecated_member_use
                  value: _selectedLevel,
                  borderRadius: BorderRadius.circular(12),
                  dropdownColor: AppColors.dialogBackground,
                  underline: Container(),
                  icon: Icon(
                    Icons.arrow_drop_down,
                    color: AppColors.textColorLight,
                  ),
                  items: List.generate(20, (index) => index + 1)
                      .map(
                        (level) => DropdownMenuItem<int>(
                          value: level,
                          child: Text(
                            'Level $level',
                            style: TextStyle(color: AppColors.textColorLight),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedLevel = value;
                      });
                    }
                  },
                  selectedItemBuilder: (BuildContext context) {
                    return List.generate(20, (index) => index + 1)
                        .map(
                          (level) => Center(
                            child: Text(
                              'Lvl $level',
                              style: TextStyle(
                                color: AppColors.textColorLight,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                        .toList();
                  },
                ),
              ),
            ),
            IconButton(
              icon: _isSaving
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.palette.gold,
                      ),
                    )
                  : const Icon(Icons.save),
              tooltip: loc.create,
              onPressed: _isSaving ? null : _onCreateCharacter,
            ),
          ],
        ),
        body: DndBackdrop(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DndCard(
                      accentColor: AppColors.palette.gold,
                      padding: const EdgeInsets.all(16.0),
                      child: TextField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                        style: const TextStyle(
                          fontFamily: 'Cinzel',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          labelText: loc.name,
                          hintText: loc.entercharactername,
                          errorText: _nameError,
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(14),
                            child: DndIcon(
                              DndIcons.person,
                              size: 19,
                              color: AppColors.palette.gold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_completedSteps()} / ${_totalSteps()} ${loc.stepsComplete}',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.palette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _totalSteps() > 0
                                  ? _completedSteps() / _totalSteps()
                                  : 0,
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Race Tile - always enabled
                    _buildStepTile(
                      title: loc.chooserace,
                      subtitle: _selectedRace?.name,
                      completed: raceSelected,
                      enabled: true,
                      onTap: () async {
                        final race = await pushWikiSinglePicker<RaceData>(
                          context: context,
                          parser: widget.wikiParser,
                          category: WikiCategory.races,
                          title: loc.chooserace,
                        );
                        if (race != null && mounted) {
                          setState(() {
                            raceSelected = true;
                            _selectedRace = race;
                          });
                        }
                      },
                    ),

                    // Class Tile - enabled if race selected
                    _buildStepTile(
                      title: loc.chooseclass,
                      subtitle: _selectedClass?.name,
                      completed: classSelected,
                      enabled: raceSelected,
                      onTap: () async {
                        final classData = await pushWikiSinglePicker<ClassData>(
                          context: context,
                          parser: widget.wikiParser,
                          category: WikiCategory.classes,
                          title: loc.chooseclass,
                        );
                        if (classData != null && mounted) {
                          setState(() {
                            classSelected = true;
                            _selectedClass = classData;
                          });
                        }
                      },
                    ),

                    // Background Tile - enabled if class selected
                    _buildStepTile(
                      title: loc.choosebackground,
                      subtitle: _selectedBackground?.name,
                      completed: backgroundSelected,
                      enabled: classSelected,
                      onTap: () async {
                        final background =
                            await pushWikiSinglePicker<BackgroundData>(
                              context: context,
                              parser: widget.wikiParser,
                              category: WikiCategory.backgrounds,
                              title: loc.choosebackground,
                            );
                        if (background != null && mounted) {
                          setState(() {
                            backgroundSelected = true;
                            _selectedBackground = background;
                          });
                        }
                      },
                    ),

                    // Feat Tile - enabled if background selected
                    _buildStepTile(
                      title: loc.choosefeat,
                      subtitle: _selectedFeat != null
                          ? '${_selectedFeat!.name}${_selectedFeat!.modifier != null && _selectedFeat!.modifier!.isNotEmpty ? ' (${_selectedFeat!.modifier})' : ''}'
                          : null,
                      completed: featSelected,
                      enabled: classSelected,
                      onTap: () async {
                        final feat = await pushWikiSinglePicker<FeatData>(
                          context: context,
                          parser: widget.wikiParser,
                          category: WikiCategory.feats,
                          title: loc.choosefeat,
                        );
                        if (feat != null && mounted) {
                          setState(() {
                            featSelected = true;
                            _selectedFeat = feat;
                          });
                        }
                      },
                    ),

                    // Skill Selection Tile - enabled if class selected
                    _buildStepTile(
                      title: loc.chooseskills,
                      subtitle: skillsSelected
                          ? '${_selectedProficiencies?.values.where((v) => v).length ?? 0} proficiencies'
                          : null,
                      completed: skillsSelected,
                      enabled: classSelected,
                      onTap: () => _navigateTo<Map<String, dynamic>>(
                        SkillSelectionPage(
                          classData: _selectedClass!,
                          featData: _selectedFeat,
                          backgroundData: _selectedBackground,
                          raceData: _selectedRace,
                          initialSelectedSkills:
                              _skillSelectionState?['proficiencies'],
                          initialSelectedExpertise:
                              _skillSelectionState?['expertise'],
                        ),
                        (result) {
                          if (result != null) {
                            setState(() {
                              _skillSelectionState = result;
                              _selectedProficiencies =
                                  result['proficiencies'] as Map<String, bool>?;
                              _selectedExpertise =
                                  result['expertise'] as Map<String, bool>?;
                              _selectedSavingThrows =
                                  result['savingThrows'] as List<String>?;

                              // Mark as skills selected if any selections exist
                              skillsSelected =
                                  _selectedProficiencies != null &&
                                  _selectedProficiencies!.values.any((v) => v);
                            });
                          }
                        },
                      ),
                    ),

                    // Ability Scores Tile - enabled if skills selected
                    _buildStepTile(
                      title: loc.setabilityscores,
                      completed: abilityScoresSet,
                      enabled: skillsSelected,
                      onTap: () => _navigateTo<Map<String, dynamic>>(
                        AbilityScoresPage(
                          bonusInput: _selectedRace?.ability ?? "",
                          initialAbilityScores:
                              _abilityScoreState?['abilityScores'],
                          initialMethod: _abilityScoreState?['method'],
                          initialRolledValues:
                              _abilityScoreState?['rolledValues'],
                          initialRolledAssignments:
                              _abilityScoreState?['rolledAssignments'],
                          initialBonusAssignments:
                              _abilityScoreState?['bonusAssignments'],
                          initialPointBuyScores:
                              _abilityScoreState?['pointBuyScores'],
                        ),
                        (result) {
                          if (result != null) {
                            setState(() {
                              _abilityScoreState = result;
                              _selectedFinalScores =
                                  result['finalScores'] as Map<String, int>?;

                              // Mark as set if all scores are valid
                              abilityScoresSet =
                                  _selectedFinalScores != null &&
                                  _selectedFinalScores!.length == 6 &&
                                  !_selectedFinalScores!.values.any(
                                    (v) => v < 0,
                                  );
                            });
                          }
                        },
                      ),
                    ),

                    // Spells Tile - enabled if ability scores set (only for spellcasting classes)
                    if (_hasSpells())
                      _buildStepTile(
                        title: loc.choosespells,
                        subtitle: _selectedSpells.isNotEmpty
                            ? '${_selectedSpells.length} ${loc.spells.toLowerCase()}'
                            : null,
                        completed: spellsSelected,
                        enabled: abilityScoresSet && classSelected,
                        onTap: () async {
                          final classData = _selectedClass!;
                          final maxSpellLevel = _maxSpellLevelFor(
                            classData,
                            _selectedLevel,
                          );
                          final selectedSpells =
                              await pushWikiMultiPicker<SpellData>(
                                context: context,
                                parser: widget.wikiParser,
                                category: WikiCategory.spells,
                                title: loc.choosespells,
                                banner: WikiPickerBanner(
                                  message: loc.wikiCreatorSpellContext(
                                    classData.name,
                                    '${maxSpellLevel < 0 ? 0 : maxSpellLevel}',
                                  ),
                                ),
                                entryFilter: (entry) =>
                                    entry is SpellData &&
                                    _isEligibleCreatorSpell(
                                      entry,
                                      classData,
                                      maxSpellLevel,
                                    ),
                                initialSelection: _selectedSpells,
                                confirmLabel: (count, l) => l.wikiSelectCount(
                                  '$count',
                                  count == 1 ? l.spell : l.spells,
                                ),
                              );
                          if (selectedSpells != null && mounted) {
                            setState(() {
                              spellsSelected = true;
                              _selectedSpells = selectedSpells;
                            });
                          }
                        },
                      ),

                    // Items Tile - enabled if ability scores set (or spells if applicable)
                    _buildStepTile(
                      title: loc.chooseitems,
                      subtitle: _selectedItems.isNotEmpty
                          ? '${_selectedItems.length} ${loc.items}'
                          : null,
                      completed: itemsSelected,
                      enabled: (_hasSpells()
                          ? spellsSelected
                          : abilityScoresSet),
                      onTap: () async {
                        final selectedItems =
                            await pushWikiMultiPicker<ItemData>(
                              context: context,
                              parser: widget.wikiParser,
                              category: WikiCategory.items,
                              title: loc.chooseitems,
                              initialSelection: _selectedItems,
                              confirmLabel: (count, l) => l.wikiSelectCount(
                                '$count',
                                count == 1 ? l.item : l.items,
                              ),
                            );
                        if (selectedItems != null && mounted) {
                          setState(() {
                            itemsSelected = true;
                            _selectedItems = selectedItems;
                          });
                        }
                      },
                    ),

                    // HP Tile - enabled if items selected
                    _buildStepTile(
                      title: loc.setHitPoints,
                      subtitle: _selectedHP != null
                          ? loc.hpDisplay(_selectedHP!)
                          : null,
                      completed: hpSet,
                      enabled: itemsSelected && classSelected,
                      onTap: () => _navigateTo<Map<String, dynamic>>(
                        HPSelectionPage(
                          classData: _selectedClass!,
                          level: _selectedLevel,
                          constitutionModifier: _selectedFinalScores != null
                              ? ((_selectedFinalScores!['CON'] ?? 10) - 10) ~/ 2
                              : 0,
                          initialMethod: _hpSelectionState?['method'],
                          initialRolledHP: _hpSelectionState?['rolledHP'],
                          initialCustomHP: _hpSelectionState?['customHP'],
                        ),
                        (result) {
                          if (result != null) {
                            setState(() {
                              _hpSelectionState = result;
                              _selectedHP = result['hp'] as int?;
                              hpSet = _selectedHP != null && _selectedHP! > 0;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ), // Column
              ), // ConstrainedBox
            ), // Center
          ), // SingleChildScrollView
        ), // DndBackdrop
      ), // Scaffold
    ); // PopScope
  }

  Future<bool> _showExitConfirmationDialog(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    return showDndConfirmDialog(
      context,
      title: loc.exitCharacterCreator,
      message: loc.exitConfirmationMessage,
      confirmLabel: loc.yes,
      cancelLabel: loc.no,
      iconAsset: DndIcons.close,
      destructive: true,
    );
  }
}
