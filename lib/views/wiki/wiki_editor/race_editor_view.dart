import 'package:dnd/configs/colours.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';

import 'package:dnd/widgets/dnd_unsaved_guard.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/views/wiki/wiki_editor/wiki_editor_chrome.dart';

class AddRacePage extends StatefulWidget {
  final Future<void> Function(RaceData) onSave;
  final RaceData? existingRace;

  const AddRacePage({super.key, required this.onSave, this.existingRace});

  @override
  AddRacePageState createState() => AddRacePageState();
}

class AddRacePageState extends State<AddRacePage> {
  final _nameController = TextEditingController();
  final _sizeController = TextEditingController();
  final _speedController = TextEditingController();
  final _abilityController = TextEditingController();
  final _proficiencyController = TextEditingController();
  final _spellAbilityController = TextEditingController();
  final List<FeatureData> _traits = [];

  final List<String> _allSkills = [
    'Acrobatics',
    'Animal Handling',
    'Arcana',
    'Athletics',
    'Deception',
    'History',
    'Insight',
    'Intimidation',
    'Investigation',
    'Medicine',
    'Nature',
    'Perception',
    'Performance',
    'Persuasion',
    'Religion',
    'Sleight of Hand',
    'Stealth',
    'Survival',
  ];
  Set<String> _selectedProficiencies = {};

  final List<Map<String, String>> _abilities = [
    {'full': 'Strength', 'abbr': 'Str'},
    {'full': 'Dexterity', 'abbr': 'Dex'},
    {'full': 'Constitution', 'abbr': 'Con'},
    {'full': 'Intelligence', 'abbr': 'Int'},
    {'full': 'Wisdom', 'abbr': 'Wis'},
    {'full': 'Charisma', 'abbr': 'Cha'},
  ];
  Map<String, int> _abilityModifiers = {};
  bool _abilityModifiersEdited = false;
  bool _edited = false;
  bool _saving = false;
  String? _nameError;
  String? _speedError;

  bool get _isDirty {
    final e = widget.existingRace;
    return _edited ||
        _abilityModifiersEdited ||
        _nameController.text != (e?.name ?? '') ||
        _sizeController.text != (e?.size ?? '') ||
        _speedController.text != (e?.speed.toString() ?? '') ||
        _selectedProficiencies.join(', ') != (e?.proficiency ?? '') ||
        _spellAbilityController.text != (e?.spellAbility ?? '');
  }

  @override
  void initState() {
    super.initState();
    if (widget.existingRace != null) {
      _loadExistingRace();
    }
  }

  void _loadExistingRace() {
    final race = widget.existingRace!;
    _nameController.text = race.name;
    _sizeController.text = race.size;
    _speedController.text = race.speed.toString();
    _abilityController.text = race.ability;
    _proficiencyController.text = race.proficiency;
    _spellAbilityController.text = race.spellAbility;
    _traits.addAll(race.traits);

    // Parse proficiencies
    if (race.proficiency.isNotEmpty) {
      _selectedProficiencies = race.proficiency
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
    }

    // Parse ability modifiers (e.g., "Str 2, Cha 1" or "Strength +2, Charisma +1")
    if (race.ability.isNotEmpty) {
      final modifiers = race.ability
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty);
      for (final modifier in modifiers) {
        final parts = modifier.split(' ');
        if (parts.length == 2) {
          final abilityStr = parts[0];
          final value = int.tryParse(parts[1].replaceAll('+', ''));
          if (value != null) {
            // Find the ability by abbreviation or full name
            final ability = _abilities.firstWhere(
              (a) => a['abbr'] == abilityStr || a['full'] == abilityStr,
              orElse: () => {'full': '', 'abbr': ''},
            );
            if (ability['abbr']!.isNotEmpty) {
              _abilityModifiers[ability['abbr']!] = value;
            }
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sizeController.dispose();
    _speedController.dispose();
    _abilityController.dispose();
    _proficiencyController.dispose();
    _spellAbilityController.dispose();
    super.dispose();
  }

  void _editTrait({FeatureData? trait}) async {
    final updatedTrait = await showDndDialog<FeatureData>(
      context: context,
      builder: (BuildContext context) {
        return TraitEditDialog(trait: trait);
      },
    );

    if (updatedTrait != null) {
      _edited = true;
      setState(() {
        if (trait != null) {
          final index = _traits.indexOf(trait);
          if (index != -1) {
            _traits[index] = updatedTrait;
          }
        } else {
          _traits.add(updatedTrait);
        }
      });
    }
  }

  void _showProficiencySelector() async {
    final selected = await showDndDialog<Set<String>>(
      context: context,
      builder: (context) => ProficiencySelector(
        allSkills: _allSkills,
        selectedSkills: Set.from(_selectedProficiencies),
      ),
    );

    if (selected != null) {
      _edited = true;
      setState(() {
        _selectedProficiencies = selected;
      });
    }
  }

  void _showAbilityModifierSelector() async {
    final modifiers = await showDndDialog<Map<String, int>>(
      context: context,
      builder: (context) => AbilityModifierSelector(
        abilities: _abilities,
        currentModifiers: Map.from(_abilityModifiers),
      ),
    );

    if (modifiers != null) {
      setState(() {
        _abilityModifiers = modifiers;
        _abilityModifiersEdited = true;
      });
    }
  }

  Future<void> _saveRace() async {
    if (_saving) return;
    final loc = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    final speedText = _speedController.text.trim();
    final parsedSpeed = int.tryParse(speedText);
    final nameError = trimmedName.isEmpty ? loc.wikiNameRequired : null;
    final speedError = parsedSpeed == null || parsedSpeed < 0
        ? loc.invalidNumber
        : null;
    if (nameError != null || speedError != null) {
      setState(() {
        _nameError = nameError;
        _speedError = speedError;
      });
      return;
    }
    setState(() {
      _nameError = null;
      _speedError = null;
      _saving = true;
    });
    // Build ability string from modifiers (e.g., "Str 2, Cha 1")
    final abilityString = _abilityModifiers.entries
        .map((e) => '${e.key} ${e.value}')
        .join(', ');
    final existing = widget.existingRace;

    final raceData = RaceData(
      name: trimmedName,
      size: _sizeController.text.trim(),
      speed: parsedSpeed ?? 30,
      // Preserve non-simple ability text unless the user changed modifiers.
      ability: !_abilityModifiersEdited && existing != null
          ? existing.ability
          : abilityString,
      proficiency: _selectedProficiencies.join(', '),
      spellAbility: _spellAbilityController.text.trim(),
      traits: _traits,
      // Preserve data this editor does not expose.
      creatorJson: existing?.creatorJson,
    );

    try {
      await widget.onSave(raceData);
      if (!mounted) return;
      Navigator.pop(context, raceData);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DndUnsavedGuard(
      isDirty: () => _isDirty,
      child: Scaffold(
        appBar: DndAppBar(
          title: widget.existingRace == null ? loc.addRace : loc.editRace,
          iconAsset: DndIcons.person,
          actions: [
            WikiEditorSaveButton(isSaving: _saving, onPressed: _saveRace),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: AppColors.cardColor,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${loc.races} ${loc.description}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColorLight,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: loc.name,
                          errorText: _nameError,
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _sizeController,
                              decoration: InputDecoration(
                                labelText: loc.size,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _speedController,
                              onChanged: (_) {
                                if (_speedError != null) {
                                  setState(() => _speedError = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: loc.movement,
                                errorText: _speedError,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => _showAbilityModifierSelector(),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: loc.abilityscoreincrease,
                            border: const OutlineInputBorder(),
                            filled: true,
                            fillColor: AppColors.primaryColor,
                          ),
                          child: Text(
                            _abilityModifiers.isEmpty
                                ? loc.wikiSelectAbilityIncreases
                                : _abilityModifiers.entries
                                      .map((e) => '${e.key} ${e.value}')
                                      .join(', '),
                            style: TextStyle(
                              color: _abilityModifiers.isEmpty
                                  ? AppColors.textColorDark
                                  : AppColors.textColorLight,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => _showProficiencySelector(),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: loc.abilities,
                            border: const OutlineInputBorder(),
                            filled: true,
                            fillColor: AppColors.primaryColor,
                          ),
                          child: Text(
                            _selectedProficiencies.isEmpty
                                ? loc.wikiSelectProficiencies
                                : _selectedProficiencies.join(', '),
                            style: TextStyle(
                              color: _selectedProficiencies.isEmpty
                                  ? AppColors.textColorDark
                                  : AppColors.textColorLight,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _spellAbilityController,
                        decoration: InputDecoration(
                          labelText: loc.spellcastingability,
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                color: AppColors.cardColor,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            loc.traits,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textColorLight,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _editTrait(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accentTeal,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.add, size: 20),
                            label: Text(loc.addTrait),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _traits.length,
                        itemBuilder: (context, index) {
                          final trait = _traits[index];
                          return Card(
                            color: AppColors.cardColor,
                            elevation: 4.0,
                            margin: const EdgeInsets.symmetric(
                              vertical: 8.0,
                              horizontal: 0,
                            ),
                            child: ListTile(
                              title: Text(
                                trait.name,
                                style: TextStyle(
                                  color: AppColors.textColorLight,
                                ),
                              ),
                              subtitle: Text(
                                trait.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textColorLight.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                              onTap: () => _editTrait(trait: trait),
                              trailing: IconButton(
                                icon: Icon(
                                  Icons.delete,
                                  color: AppColors.textColorDark,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _traits.remove(trait);
                                  });
                                },
                              ),
                              tileColor: AppColors.cardColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProficiencySelector extends StatefulWidget {
  final List<String> allSkills;
  final Set<String> selectedSkills;

  const ProficiencySelector({
    super.key,
    required this.allSkills,
    required this.selectedSkills,
  });

  @override
  State<ProficiencySelector> createState() => _ProficiencySelectorState();
}

class _ProficiencySelectorState extends State<ProficiencySelector> {
  late Set<String> selected;

  @override
  void initState() {
    super.initState();
    selected = Set.from(widget.selectedSkills);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return DndDialog(
      title: AppLocalizations.of(context)!.selectAbilities,
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.allSkills.length,
          itemBuilder: (context, index) {
            final skill = widget.allSkills[index];
            return CheckboxListTile(
              title: Text(skill),
              value: selected.contains(skill),
              onChanged: (checked) {
                setState(() {
                  if (checked == true) {
                    selected.add(skill);
                  } else {
                    selected.remove(skill);
                  }
                });
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.abort),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, selected),
          child: Text(loc.save),
        ),
      ],
    );
  }
}

class TraitEditDialog extends StatefulWidget {
  final FeatureData? trait;

  const TraitEditDialog({super.key, this.trait});

  @override
  State<TraitEditDialog> createState() => _TraitEditDialogState();
}

class _TraitEditDialogState extends State<TraitEditDialog> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String? _nameError;
  String? _descError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.trait?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.trait?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _saveTrait() {
    final loc = AppLocalizations.of(context)!;
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    if (name.isEmpty || description.isEmpty) {
      setState(() {
        _nameError = name.isEmpty ? loc.wikiNameRequired : null;
        _descError = description.isEmpty ? loc.wikiDescriptionRequired : null;
      });
      return;
    }
    Navigator.of(context)
        .pop(FeatureData(name: name, description: description));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DndDialog(
      title: widget.trait == null ? loc.addTrait : loc.editTrait,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              decoration: InputDecoration(
                labelText: loc.name,
                errorText: _nameError,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              onChanged: (_) {
                if (_descError != null) setState(() => _descError = null);
              },
              decoration: InputDecoration(
                labelText: loc.description,
                errorText: _descError,
                border: const OutlineInputBorder(),
              ),
              maxLines: 5,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textColorDark),
          child: Text(loc.cancel),
        ),
        ElevatedButton(
          onPressed: _saveTrait,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentTeal,
            foregroundColor: Colors.white,
          ),
          child: Text(loc.save),
        ),
      ],
    );
  }
}

class AbilityModifierSelector extends StatefulWidget {
  final List<Map<String, String>> abilities;
  final Map<String, int> currentModifiers;

  const AbilityModifierSelector({
    super.key,
    required this.abilities,
    required this.currentModifiers,
  });

  @override
  State<AbilityModifierSelector> createState() =>
      _AbilityModifierSelectorState();
}

class _AbilityModifierSelectorState extends State<AbilityModifierSelector> {
  late Map<String, int> modifiers;

  @override
  void initState() {
    super.initState();
    modifiers = Map.from(widget.currentModifiers);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return DndDialog(
      title: AppLocalizations.of(context)!.selectAbilityIncreases,
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.abilities.length,
          itemBuilder: (context, index) {
            final ability = widget.abilities[index];
            final abbr = ability['abbr']!;
            final fullName = ability['full']!;
            final currentValue = modifiers[abbr];

            return Card(
              color: AppColors.cardColor,
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$fullName ($abbr)',
                        style: TextStyle(
                          color: AppColors.textColorLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    DndDropdownButton<int?>(
                      value: currentValue,
                      hint: Text(AppLocalizations.of(context)!.creatorNone),
                      dropdownColor: AppColors.cardColor,
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            AppLocalizations.of(context)!.creatorNone,
                            style: TextStyle(color: AppColors.textColorLight),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 1,
                          child: Text(
                            '1',
                            style: TextStyle(color: AppColors.textColorLight),
                          ),
                        ),
                        DropdownMenuItem(
                          value: 2,
                          child: Text(
                            '2',
                            style: TextStyle(color: AppColors.textColorLight),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          if (value == null) {
                            modifiers.remove(abbr);
                          } else {
                            modifiers[abbr] = value;
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.abort),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, modifiers),
          child: Text(loc.save),
        ),
      ],
    );
  }
}
