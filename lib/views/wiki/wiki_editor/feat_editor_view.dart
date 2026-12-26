import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/configs/colours.dart';

import 'package:dnd/widgets/dnd_unsaved_guard.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/views/wiki/wiki_editor/wiki_editor_chrome.dart';

class AddFeatPage extends StatefulWidget {
  final Future<void> Function(FeatData) onSave;
  final FeatData? existingFeat;

  const AddFeatPage({super.key, required this.onSave, this.existingFeat});

  @override
  AddFeatPageState createState() => AddFeatPageState();
}

class AddFeatPageState extends State<AddFeatPage> {
  final _nameController = TextEditingController();
  final _prerequisiteController = TextEditingController();
  final _textController = TextEditingController();
  final _modifierController = TextEditingController();

  final List<String> _abilities = [
    'Strength',
    'Dexterity',
    'Constitution',
    'Intelligence',
    'Wisdom',
    'Charisma',
  ];
  String? _selectedAbility;
  int _modifierValue = 1;
  bool _modifierEdited = false;
  bool _saving = false;
  String? _nameError;

  bool get _isDirty {
    final e = widget.existingFeat;
    return _modifierEdited ||
        _nameController.text != (e?.name ?? '') ||
        _prerequisiteController.text != (e?.prerequisite ?? '') ||
        _textController.text != (e?.text ?? '');
  }

  @override
  void initState() {
    super.initState();
    if (widget.existingFeat != null) {
      _loadExistingFeat();
    }
  }

  void _loadExistingFeat() {
    final feat = widget.existingFeat!;
    _nameController.text = feat.name;
    _prerequisiteController.text = feat.prerequisite ?? '';
    _textController.text = feat.text;
    _modifierController.text = feat.modifier ?? '';

    // Parse modifier (e.g., "Dexterity +1")
    if (feat.modifier != null && feat.modifier!.isNotEmpty) {
      final parts = feat.modifier!.trim().split(' ');
      if (parts.length == 2) {
        final ability = parts[0];
        if (_abilities.contains(ability)) {
          _selectedAbility = ability;
          final value = int.tryParse(parts[1].replaceAll('+', ''));
          if (value != null) {
            _modifierValue = value;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _prerequisiteController.dispose();
    _textController.dispose();
    _modifierController.dispose();
    super.dispose();
  }

  Future<void> _saveFeat() async {
    if (_saving) return;
    final loc = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _nameError = loc.featNameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    final existing = widget.existingFeat;
    String? modifier;
    if (_modifierEdited) {
      if (_selectedAbility != null) {
        modifier = '$_selectedAbility +$_modifierValue';
      }
    } else {
      // Preserve non-standard or structured modifier data untouched.
      modifier = existing?.modifier;
    }

    final featData = FeatData(
      name: trimmedName,
      prerequisite: _prerequisiteController.text.trim().isEmpty
          ? null
          : _prerequisiteController.text.trim(),
      text: _textController.text.trim(),
      modifier: modifier,
      proficiency: existing?.proficiency ?? '',
      modifiers: existing?.modifiers ?? const [],
      creatorJson: existing?.creatorJson,
    );

    try {
      await widget.onSave(featData);
      if (!mounted) return;
      Navigator.pop(context, featData);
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
          title: widget.existingFeat == null ? loc.addFeat : loc.editFeat,
          iconAsset: DndIcons.book,
          actions: [
            WikiEditorSaveButton(isSaving: _saving, onPressed: _saveFeat),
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
                        loc.name,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColorLight,
                        ),
                      ),
                      const SizedBox(height: 8),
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
                      const SizedBox(height: 16),
                      TextField(
                        controller: _prerequisiteController,
                        decoration: InputDecoration(
                          labelText:
                              '${loc.requirement} (${loc.creatorOptional})',
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _textController,
                        decoration: InputDecoration(
                          labelText: loc.description,
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                        maxLines: 8,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${loc.modifier} (${loc.creatorOptional})',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColorLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: DndDropdownButtonFormField<String>(
                              // ignore: deprecated_member_use
                              value: _selectedAbility,
                              decoration: InputDecoration(
                                labelText: loc.ability,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                              items: _abilities.map((ability) {
                                return DropdownMenuItem(
                                  value: ability,
                                  child: Text(ability),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedAbility = value;
                                  _modifierEdited = true;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DndDropdownButtonFormField<int>(
                              // ignore: deprecated_member_use
                              value: _modifierValue,
                              decoration: InputDecoration(
                                labelText: loc.value,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                              items: [1, 2].map((value) {
                                return DropdownMenuItem(
                                  value: value,
                                  child: Text('+$value'),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _modifierValue = value ?? 1;
                                  _modifierEdited = true;
                                });
                              },
                            ),
                          ),
                        ],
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
