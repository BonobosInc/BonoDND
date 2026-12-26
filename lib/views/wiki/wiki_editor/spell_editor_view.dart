import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';
import 'package:dnd/views/wiki/wiki_editor/wiki_editor_chrome.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

import 'package:dnd/widgets/dnd_unsaved_guard.dart';

class AddSpellPage extends StatefulWidget {
  final Future<void> Function(SpellData) onSave;
  final SpellData? existingSpell;

  const AddSpellPage({super.key, required this.onSave, this.existingSpell});

  @override
  AddSpellPageState createState() => AddSpellPageState();
}

class AddSpellPageState extends State<AddSpellPage> {
  final _nameController = TextEditingController();
  final _levelController = TextEditingController();
  final _timeController = TextEditingController();
  final _rangeController = TextEditingController();
  final _componentsController = TextEditingController();
  final _durationController = TextEditingController();
  final _textController = TextEditingController();
  final List<String> _classes = [];
  final _classInputController = TextEditingController();

  String _selectedLevel = '0';
  String? _selectedSchool;
  bool _ritual = false;
  String? _initialSchool;
  bool _initialRitual = false;
  String _initialRangeText = '';
  bool _saving = false;
  String? _nameError;
  String? _schoolError;

  bool get _isDirty {
    final e = widget.existingSpell;
    return _nameController.text != (e?.name ?? '') ||
        _levelController.text != (e?.level ?? '') ||
        _selectedLevel != (e?.level ?? '0') ||
        _selectedSchool != _initialSchool ||
        _ritual != _initialRitual ||
        _timeController.text != (e?.time ?? '') ||
        _rangeController.text != _initialRangeText ||
        _componentsController.text != (e?.components ?? '') ||
        _durationController.text != (e?.duration ?? '') ||
        _textController.text != (e?.text ?? '') ||
        _classInputController.text.isNotEmpty ||
        _classes.join(', ') != (e?.classes ?? const []).join(', ');
  }

  @override
  void initState() {
    super.initState();
    if (widget.existingSpell != null) {
      _loadExistingSpell();
    }
    _initialRangeText = _rangeController.text;
    _initialSchool = _selectedSchool;
    _initialRitual = _ritual;
  }

  void _loadExistingSpell() {
    final spell = widget.existingSpell!;
    _nameController.text = spell.name;
    _levelController.text = spell.level;
    _selectedLevel = spell.level;
    _selectedSchool = normalizeSpellSchoolCode(spell.school);
    _ritual = parseSpellRitualFlag(spell.ritual);
    _timeController.text = spell.time;
    _rangeController.text = formatDndLength(spell.range);
    _componentsController.text = spell.components;
    _durationController.text = spell.duration;
    _textController.text = spell.text;
    _classes.addAll(spell.classes);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _levelController.dispose();
    _timeController.dispose();
    _rangeController.dispose();
    _componentsController.dispose();
    _durationController.dispose();
    _textController.dispose();
    _classInputController.dispose();
    super.dispose();
  }

  void _addClass() {
    final className = _classInputController.text.trim();
    if (className.isNotEmpty && !_classes.contains(className)) {
      setState(() {
        _classes.add(className);
        _classInputController.clear();
      });
    }
  }

  Future<void> _saveSpell() async {
    if (_saving) return;
    final loc = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    final nameError = trimmedName.isEmpty ? loc.spellNameRequired : null;
    final schoolError = _selectedSchool == null ? loc.wikiSchoolRequired : null;
    if (nameError != null || schoolError != null) {
      setState(() {
        _nameError = nameError;
        _schoolError = schoolError;
      });
      return;
    }
    setState(() {
      _nameError = null;
      _schoolError = null;
      _saving = true;
    });
    final existing = widget.existingSpell;
    final spellData = SpellData(
      name: trimmedName,
      classes: _classes,
      level: _selectedLevel,
      school: _selectedSchool!,
      ritual: _ritual ? 'YES' : 'NO',
      time: _timeController.text.trim(),
      range: canonicalLengthFromInput(_rangeController.text),
      components: _componentsController.text.trim(),
      duration: _durationController.text.trim(),
      text: _textController.text.trim(),
      rolls: existing?.rolls ?? const [],
      automation: existing?.automation ?? '',
    );

    try {
      await widget.onSave(spellData);
      if (!mounted) return;
      Navigator.pop(context, spellData);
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
          title: widget.existingSpell == null
              ? loc.addSpellWiki
              : loc.editSpell,
          iconAsset: DndIcons.spell,
          actions: [
            WikiEditorSaveButton(isSaving: _saving, onPressed: _saveSpell),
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
                        loc.spells,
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
                            child: DndDropdownButtonFormField<String>(
                              // ignore: deprecated_member_use
                              value: _selectedLevel,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: loc.level,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: '0',
                                  child: Text('0 (${loc.cantrip})'),
                                ),
                                DropdownMenuItem(value: '1', child: Text('1')),
                                DropdownMenuItem(value: '2', child: Text('2')),
                                DropdownMenuItem(value: '3', child: Text('3')),
                                DropdownMenuItem(value: '4', child: Text('4')),
                                DropdownMenuItem(value: '5', child: Text('5')),
                                DropdownMenuItem(value: '6', child: Text('6')),
                                DropdownMenuItem(value: '7', child: Text('7')),
                                DropdownMenuItem(value: '8', child: Text('8')),
                                DropdownMenuItem(value: '9', child: Text('9')),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedLevel = value ?? '0';
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DndDropdownButtonFormField<String>(
                              key: const ValueKey('wiki-spell-school-field'),
                              initialValue: _selectedSchool,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: loc.school,
                                errorText: _schoolError,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                              hint: Text(loc.creatorChoose),
                              items: [
                                for (final code in canonicalSpellSchoolCodes)
                                  DropdownMenuItem(
                                    value: code,
                                    child: Text(spellSchoolLabel(loc, code)),
                                  ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _selectedSchool = value;
                                  _schoolError = null;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: SwitchListTile(
                              key: const ValueKey('wiki-spell-ritual-field'),
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text(loc.ritual),
                              value: _ritual,
                              onChanged: (value) {
                                setState(() => _ritual = value);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _timeController,
                              decoration: InputDecoration(
                                labelText: loc.castingtime,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _rangeController,
                              decoration: InputDecoration(
                                labelText: loc.range,
                                hintText: loc.reachHint(
                                  lengthUnitSymbol() == 'm' ? '18 m' : '60 ft',
                                ),
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _componentsController,
                              decoration: InputDecoration(
                                labelText: loc.components,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _durationController,
                        decoration: InputDecoration(
                          labelText: loc.duration,
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 12),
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
                      Text(
                        loc.classesKey,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColorLight,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _classInputController,
                              decoration: InputDecoration(
                                labelText: loc.classesKey,
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(Icons.add, color: AppColors.accentTeal),
                            onPressed: _addClass,
                            tooltip: loc.add,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8.0,
                        children: _classes.map((className) {
                          return Chip(
                            label: Text(className),
                            deleteIcon: const Icon(Icons.close),
                            onDeleted: () {
                              setState(() {
                                _classes.remove(className);
                              });
                            },
                          );
                        }).toList(),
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
