import 'package:dnd/configs/colours.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_editor/race_editor_view.dart';

import 'package:dnd/widgets/dnd_unsaved_guard.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/views/wiki/wiki_editor/wiki_editor_chrome.dart';

class AddBackgroundPage extends StatefulWidget {
  final Future<void> Function(BackgroundData) onSave;
  final BackgroundData? existingBackground;

  const AddBackgroundPage({
    super.key,
    required this.onSave,
    this.existingBackground,
  });

  @override
  AddBackgroundPageState createState() => AddBackgroundPageState();
}

class AddBackgroundPageState extends State<AddBackgroundPage> {
  final _nameController = TextEditingController();
  final _proficiencyController = TextEditingController();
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
  bool _edited = false;
  bool _saving = false;
  String? _nameError;

  bool get _isDirty {
    final e = widget.existingBackground;
    return _edited ||
        _nameController.text != (e?.name ?? '') ||
        _proficiencyController.text != (e?.proficiency ?? '') ||
        _selectedProficiencies.join(', ') != (e?.proficiency ?? '');
  }

  @override
  void initState() {
    super.initState();
    if (widget.existingBackground != null) {
      _loadExistingBackground();
    }
  }

  void _loadExistingBackground() {
    final bg = widget.existingBackground!;
    _nameController.text = bg.name;
    _proficiencyController.text = bg.proficiency;
    _traits.addAll(bg.traits);

    // Parse proficiencies
    if (bg.proficiency.isNotEmpty) {
      _selectedProficiencies = bg.proficiency
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _proficiencyController.dispose();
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

  Future<void> _saveBackground() async {
    if (_saving) return;
    final loc = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _nameError = loc.wikiNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final backgroundData = BackgroundData(
      name: trimmedName,
      proficiency: _selectedProficiencies.join(', '),
      traits: _traits,
      // Preserve data this editor does not expose.
      creatorJson: widget.existingBackground?.creatorJson,
    );

    try {
      await widget.onSave(backgroundData);
      if (!mounted) return;
      Navigator.pop(context, backgroundData);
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
          title: widget.existingBackground == null
              ? loc.addBackground
              : loc.editBackground,
          iconAsset: DndIcons.book,
          actions: [
            WikiEditorSaveButton(isSaving: _saving, onPressed: _saveBackground),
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
                        loc.backgrounds,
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
