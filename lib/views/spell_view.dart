import 'dart:async';

import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/units.dart' hide formatDndWeight;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_unsaved_guard.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_stepper_button.dart';

enum _SpellFilter { all, prepared, known }

enum _SpellMenuAction { toggleStatus, edit, delete }

class SpellManagementPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser wikiParser;
  final Widget? leading;

  const SpellManagementPage({
    super.key,
    required this.profileManager,
    required this.wikiParser,
    this.leading,
  });

  @override
  SpellManagementPageState createState() => SpellManagementPageState();
}

class SpellManagementPageState extends State<SpellManagementPage> {
  bool get _editable => !widget.profileManager.isReadOnly;

  late final RollStorage _rollStorage = widget.profileManager is RollStorage
      ? widget.profileManager as RollStorage
      : InMemoryRollStorage();

  int? get _activeCharacterId => widget.profileManager is ProfileManager
      ? (widget.profileManager as ProfileManager).selectedID
      : null;

  String? get _activeCharacterName => widget.profileManager is ProfileManager
      ? (widget.profileManager as ProfileManager).selectedProfile
      : null;

  final TextEditingController _spellAttackController = TextEditingController();
  final TextEditingController _spellDcController = TextEditingController();
  final TextEditingController _spellcastingClassController =
      TextEditingController();
  final TextEditingController _spellcastingAbilityController =
      TextEditingController();
  final TextEditingController _spellSearchController = TextEditingController();
  final DndSaveController _saveController = DndSaveController();

  String _spellQuery = '';
  _SpellFilter _spellFilter = _SpellFilter.all;
  final Set<int> _expandedSpellLevels = <int>{};

  List<Spell> spells = [];
  List<Map<String, dynamic>> _spellSlots = [];

  @override
  void dispose() {
    appUnits.removeListener(_handleUnitsChanged);
    _spellAttackController.dispose();
    _spellDcController.dispose();
    _spellcastingClassController.dispose();
    _spellcastingAbilityController.dispose();
    _spellSearchController.dispose();
    _saveController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    appUnits.addListener(_handleUnitsChanged);
    _initializeFields();
    _fetchSpells();
  }

  void _handleUnitsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initializeFields() async {
    final initialStats = await widget.profileManager.getStats();
    final initialInfo = await widget.profileManager.getProfileInfo();
    if (!mounted) return;
    if (initialStats.isNotEmpty) {
      _spellAttackController.text =
          (initialStats.first[Defines.statSpellAttackBonus] ?? 0).toString();
      _spellDcController.text =
          (initialStats.first[Defines.statSpellSaveDC] ?? 0).toString();
    }
    if (initialInfo.isNotEmpty) {
      _spellcastingClassController.text =
          (initialInfo.first[Defines.infoSpellcastingClass] ?? '').toString();
      _spellcastingAbilityController.text =
          (initialInfo.first[Defines.infoSpellcastingAbility] ?? '').toString();
    }
  }

  Future<void> _fetchSpells() async {
    final results = await Future.wait([
      widget.profileManager.getAllSpells(),
      widget.profileManager.getSpellSlots(),
    ]);
    if (!mounted) return;
    final spellsWithLevels = results[0];
    final slots = results[1];
    final nextSpells = <Spell>[];

    for (final spell in spellsWithLevels) {
      int level;
      final rawLevel = spell['level'];
      if (rawLevel is String) {
        level = int.tryParse(rawLevel) ?? 0;
      } else if (rawLevel is int) {
        level = rawLevel;
      } else if (rawLevel is num) {
        level = rawLevel.toInt();
      } else {
        continue;
      }
      if (level < 0 || level > 9) continue;
      nextSpells.add(
        Spell(
          name: (spell['spellname'] ?? '').toString(),
          description: (spell['description'] ?? '').toString(),
          status: (spell['status'] ?? Defines.spellKnown).toString(),
          level: level,
          reach: (spell['reach'] ?? '').toString(),
          duration: (spell['duration'] ?? '').toString(),
          automation: normalizeRollAutomationJson(spell['automation']),
          uuid: spell['ID'],
        ),
      );
    }
    nextSpells.sort((a, b) {
      final levelCompare = a.level.compareTo(b.level);
      if (levelCompare != 0) return levelCompare;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    setState(() {
      spells = nextSpells;
      _spellSlots = slots;
    });
  }

  Future<void> _fetchAndUpdateSlots() async {
    final slots = await widget.profileManager.getSpellSlots();
    if (!mounted) return;
    setState(() {
      _spellSlots = slots;
    });
  }

  Future<void> _rollSpell(Spell spell) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final snapshot = await CharacterRollResolver(widget.profileManager)
          .loadSnapshot();
      if (!mounted) return;
      await openSpellDiceTray(
        context,
        storage: _rollStorage,
        snapshot: snapshot,
        spellRow: {
          'ID': spell.uuid,
          'spellname': spell.name,
          'level': spell.level,
          'description': spell.description,
          'automation': spell.automation,
        },
        spellName: spell.name,
        characterId: _activeCharacterId,
        characterName: _activeCharacterName,
        canSaveSetup: _editable,
      );
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _updateField(String field, String value) async {
    if (!_editable) return;
    await _saveController.save(() async {
      if (field == Defines.statSpellAttackBonus ||
          field == Defines.statSpellSaveDC) {
        await widget.profileManager.updateStats(field: field, value: value);
      } else {
        await widget.profileManager.updateProfileInfo(
          field: field,
          value: value,
        );
      }
    });
  }

  Future<void> _showAddOptions() async {
    final loc = AppLocalizations.of(context)!;
    await showDndAddOptionsSheet(
      context,
      title: loc.addSpell,
      newLabel: loc.wikiNewSpell,
      importLabel: loc.wikiImportSpellsFromWiki,
      onNew: () => _openSpellEditor(isNew: true),
      onImport: _importSpellsFromWiki,
    );
  }

  Future<void> _openSpellEditor({Spell? spell, bool isNew = false}) async {
    final loc = AppLocalizations.of(context)!;
    final initial =
        spell ??
        Spell(
          name: '',
          description: '',
          status: Defines.spellKnown,
          level: Defines.spellZero,
          reach: '',
          duration: '',
          automation: spell?.automation ?? '',
        );
    final saved = await showDndSheet<bool>(
      context,
      dismissible: false,
      builder: (sheetContext, isWide) => _SpellEditorSheet(
        isWide: isWide,
        spell: initial,
        isNew: isNew,
        onSubmit: (updated) => _persistSpell(updated, isNew: isNew),
      ),
    );
    if (saved == true && mounted) {
      showDndSnackBar(context, loc.saved);
    }
  }

  Future<void> _persistSpell(Spell spell, {required bool isNew}) async {
    final loc = AppLocalizations.of(context)!;
    final trimmedDescription = spell.description.trim();
    final finalDescription = trimmedDescription.isEmpty
        ? loc.nodescription
        : trimmedDescription;
    if (isNew) {
      await widget.profileManager.addSpellWithAutomation(
        spellName: spell.name,
        status: spell.status,
        level: spell.level,
        description: finalDescription,
        reach: spell.reach ?? '',
        duration: spell.duration ?? '',
        automation: spell.automation,
      );
    } else {
      await widget.profileManager.updateSpell(
        spellName: spell.name,
        status: spell.status,
        level: spell.level,
        description: finalDescription,
        reach: spell.reach ?? '',
        duration: spell.duration ?? '',
        uuid: spell.uuid,
      );
    }
    _expandedSpellLevels.add(spell.level);
    await _fetchSpells();
  }

  Future<void> _setSpellStatus(Spell spell, String status) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await widget.profileManager.updateSpell(
        spellName: spell.name,
        status: status,
        level: spell.level,
        description: spell.description,
        reach: spell.reach ?? '',
        duration: spell.duration ?? '',
        uuid: spell.uuid,
      );
      await _fetchSpells();
      if (mounted) showDndSnackBar(context, loc.saved);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _showDeleteConfirmationDialog(Spell spell) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.confirmdelete,
      message: loc.confirmItemDelete(spell.name),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.spell,
      destructive: true,
    );
    if (confirmed) {
      await _deleteSpell(spell.uuid!);
    }
  }

  Future<void> _deleteSpell(dynamic uuid) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await widget.profileManager.removeSpell(uuid);
      await _fetchSpells();
      if (mounted) showDndSnackBar(context, loc.deleted);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _importSpellsFromWiki() async {
    final loc = AppLocalizations.of(context)!;
    final selected = await pushWikiMultiPicker<SpellData>(
      context: context,
      parser: widget.wikiParser,
      category: WikiCategory.spells,
      title: loc.wikiImportSpellsTitle,
      iconAsset: DndIcons.spellbook,
      confirmLabel: (count, l) =>
          l.wikiImportCount('$count', count == 1 ? l.spell : l.spells),
    );
    if (selected == null || selected.isEmpty || !mounted) return;
    for (final spellData in selected) {
      final spell = _convertSpellDataToSpell(spellData);
      _expandedSpellLevels.add(spell.level);
      final finalDescription = spell.description.trim().isEmpty
          ? loc.nodescription
          : spell.description;
      await widget.profileManager.addSpellWithAutomation(
        spellName: spell.name,
        status: spell.status,
        level: spell.level,
        description: finalDescription,
        reach: spell.reach ?? '',
        duration: spell.duration ?? '',
        automation: spell.automation,
      );
    }
    await _fetchSpells();
    if (!mounted) return;
    final noun = selected.length == 1 ? loc.spell : loc.spells;
    showDndSnackBar(context, loc.wikiImportedCount('${selected.length}', noun));
  }

  Spell _convertSpellDataToSpell(SpellData spellData) {
    int level = Defines.spellZero;
    try {
      level = int.parse(spellData.level);
    } catch (_) {
      level = Defines.spellZero;
    }
    return Spell(
      name: spellData.name,
      description: spellData.text,
      status: Defines.spellKnown,
      level: level,
      reach: spellData.range,
      duration: spellData.duration,
      automation: normalizeRollAutomationJson(spellData.automation),
    );
  }

  Future<void> _showSpellDetails(Spell spell) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final accent = _accentForLevel(spell.level, p);
    final isPrepared = spell.status == Defines.spellPrep;
    await showDndSheet<void>(
      context,
      builder: (sheetContext, isWide) {
        final description = spell.description.trim();
        return DndSheetFrame(
          isWide: isWide,
          title: spell.name,
          subtitle: '${loc.spellDetails} · ${_levelTitle(spell.level, loc)}',
          iconAsset: DndIcons.spell,
          iconColor: accent,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DndBadge(
                    label: _statusLabel(spell.status, loc),
                    iconAsset: isPrepared
                        ? DndIcons.proficiencyProficient
                        : DndIcons.proficiencyUnskilled,
                    color: isPrepared ? p.gold : p.textSecondary,
                  ),
                  DndBadge(
                    label: _levelTitle(spell.level, loc),
                    iconAsset: DndIcons.spellbook,
                    color: accent,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DndSheetSection(
                title: loc.wikiDetails,
                iconAsset: DndIcons.spell,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if ((spell.reach ?? '').trim().isNotEmpty)
                      DndStatChip(
                        iconAsset: DndIcons.reach,
                        label: '${loc.reach}: ${formatDndLength(spell.reach)}',
                      ),
                    if ((spell.duration ?? '').trim().isNotEmpty)
                      DndStatChip(
                        iconAsset: DndIcons.time,
                        label: '${loc.duration}: ${spell.duration!.trim()}',
                        color: p.accentCyan,
                      ),
                  ],
                ),
              ),
              DndSheetSection(
                title: loc.description,
                iconAsset: DndIcons.book,
                padding: EdgeInsets.zero,
                child: Text(
                  description.isEmpty || description == loc.nodescription
                      ? loc.nodescription
                      : description,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    height: 1.55,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (_editable)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: p.error),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _showDeleteConfirmationDialog(spell);
                },
                child: Text(loc.delete),
              ),
            if (_editable)
              TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _openSpellEditor(spell: spell);
                },
                child: Text(loc.edit),
              ),
            if (_editable)
              TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _setSpellStatus(
                    spell,
                    isPrepared ? Defines.spellKnown : Defines.spellPrep,
                  );
                },
                child: Text(isPrepared ? loc.markKnown : loc.markPrepared),
              ),
            DndPrimaryButton(
              label: loc.rollButton,
              iconAsset: DndIcons.roll,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _rollSpell(spell);
              },
            ),
            if (!_editable)
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(loc.close),
              ),
          ],
        );
      },
    );
  }

  Future<void> _showManageSlots() async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    await showDndSheet<void>(
      context,
      builder: (sheetContext, isWide) {
        return DndSheetFrame(
          isWide: isWide,
          title: loc.manageSlots,
          iconAsset: DndIcons.spellbook,
          body: Column(
            children: [
              for (var level = 1; level <= 9; level++) ...[
                if (level > 1) const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final (total, current) = _spellSlotValues(level);
                    final accent = _accentForLevel(level, p);
                    return DndActionTile(
                      title: _levelTitle(level, loc),
                      subtitle:
                          '${loc.slotsUsed} $current/$total · ${loc.total} $total',
                      iconAsset: DndIcons.spell,
                      accentColor: accent,
                      onTap: _editable
                          ? () {
                              Navigator.of(sheetContext).pop();
                              _editSpellSlots(level);
                            }
                          : null,
                    );
                  },
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: Text(loc.close),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSpellcastingFields() {
    final loc = AppLocalizations.of(context)!;
    return DndCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_editable)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DndAutoSaveIndicator(controller: _saveController),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final fields = <Widget>[
                _buildCastingField(
                  controller: _spellAttackController,
                  label: loc.spellattack,
                  onChanged: (value) =>
                      _updateField(Defines.statSpellAttackBonus, value),
                  isIntegerField: true,
                  iconAsset: DndIcons.d20,
                ),
                _buildCastingField(
                  controller: _spellDcController,
                  label: loc.spelldc,
                  onChanged: (value) =>
                      _updateField(Defines.statSpellSaveDC, value),
                  isIntegerField: true,
                  iconAsset: DndIcons.target,
                ),
                _buildCastingField(
                  controller: _spellcastingClassController,
                  label: loc.spellclass,
                  onChanged: (value) =>
                      _updateField(Defines.infoSpellcastingClass, value),
                  iconAsset: DndIcons.classIcon('wizard'),
                ),
                _buildCastingField(
                  controller: _spellcastingAbilityController,
                  label: loc.spellcastingability,
                  onChanged: (value) =>
                      _updateField(Defines.infoSpellcastingAbility, value),
                  iconAsset: DndIcons.abilityIcon('intelligence'),
                ),
              ];
              if (constraints.maxWidth >= 640) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < fields.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: fields[i]),
                    ],
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: fields[0]),
                      const SizedBox(width: 12),
                      Expanded(child: fields[1]),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: fields[2]),
                      const SizedBox(width: 12),
                      Expanded(child: fields[3]),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCastingField({
    required TextEditingController controller,
    required String label,
    required Function(String) onChanged,
    bool isIntegerField = false,
    String? iconAsset,
  }) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 26,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (iconAsset != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: DndIcon(iconAsset, size: 13, color: p.gold),
                ),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    letterSpacing: 0.2,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          enabled: _editable,
          textAlign: TextAlign.left,
          keyboardType: isIntegerField
              ? TextInputType.number
              : TextInputType.text,
          inputFormatters: isIntegerField
              ? <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly]
              : [],
          style: TextStyle(
            fontFamily: isIntegerField ? 'Cinzel' : 'Inter',
            fontSize: isIntegerField ? 16 : 14,
            fontWeight: isIntegerField ? FontWeight.w600 : FontWeight.w400,
            color: p.textPrimary,
          ),
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          onChanged: (value) {
            if (isIntegerField) {
              if (value.isEmpty || int.tryParse(value) != null) {
                onChanged(value);
              } else {
                controller.clear();
              }
            } else {
              onChanged(value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildSlotSummary(AppLocalizations loc, DndPalette p) {
    final activeLevels = [
      for (var level = 1; level <= 9; level++)
        if (_spellSlotValues(level).$1 > 0 ||
            spells.any((spell) => spell.level == level))
          level,
    ];
    if (activeLevels.isEmpty) {
      return DndCard(
        padding: const EdgeInsets.all(16),
        child: Text(
          loc.noSpellSlotsYet,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            height: 1.4,
            color: p.textSecondary,
          ),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        int columns;
        if (constraints.maxWidth >= 860) {
          columns = 3;
        } else if (constraints.maxWidth >= 520) {
          columns = 2;
        } else {
          columns = 1;
        }
        const spacing = 10.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return DndAnimatedListSize(
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final level in activeLevels)
                DndEntrance(
                  key: ValueKey('spell-slot-$level'),
                  travel: 6,
                  child: SizedBox(
                    width: cardWidth,
                    child: _buildSlotCard(level, loc, p),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSlotCard(int level, AppLocalizations loc, DndPalette p) {
    final (total, current) = _spellSlotValues(level);
    final accent = _accentForLevel(level, p);
    return DndCard(
      key: ValueKey('spell-slot-card-$level'),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      accentColor: accent,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(DndRadius.sm),
              onTap: _editable ? () => _editSpellSlots(level) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _levelTitle(level, loc),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    DndAnimatedNumber(
                      value: current,
                      formatter: (value) => '${loc.slotsUsed} $value/$total',
                      pulse: true,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_editable && total > 0) ...[
            Opacity(
              opacity: current > 0 ? 1 : 0.45,
              child: DndStepButton(
                icon: Icons.remove_rounded,
                color: p.damage,
                tooltip: loc.restoreSpellSlot,
                onStep: () {
                  if (current > 0) {
                    unawaited(_updateCurrentSlots(level, current - 1, total));
                  }
                },
              ),
            ),
            const SizedBox(width: 6),
            Opacity(
              opacity: current < total ? 1 : 0.45,
              child: DndStepButton(
                icon: Icons.add_rounded,
                color: p.health,
                tooltip: loc.useSpellSlot,
                onStep: () {
                  if (current < total) {
                    unawaited(_updateCurrentSlots(level, current + 1, total));
                  }
                },
              ),
            ),
          ] else if (_editable)
            IconButton(
              tooltip: loc.edit,
              icon: Icon(Icons.edit_outlined, size: 19, color: p.gold),
              onPressed: () => _editSpellSlots(level),
            )
          else
            DndAnimatedNumber(
              value: current,
              formatter: (value) => '$value/$total',
              style: TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
        ],
      ),
    );
  }

  List<Spell> _filteredSpells() {
    final query = _spellQuery.trim().toLowerCase();
    return spells.where((spell) {
      final matchesFilter = switch (_spellFilter) {
        _SpellFilter.all => true,
        _SpellFilter.prepared => spell.status == Defines.spellPrep,
        _SpellFilter.known => spell.status != Defines.spellPrep,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return [
        spell.name,
        spell.description,
        spell.reach ?? '',
        spell.duration ?? '',
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
  }

  Map<int, List<Spell>> _groupSpells(List<Spell> list) {
    final grouped = <int, List<Spell>>{};
    for (final spell in list) {
      grouped.putIfAbsent(spell.level, () => []).add(spell);
    }
    return grouped;
  }

  String _levelTitle(int level, AppLocalizations loc) =>
      level == 0 ? loc.cantrip : '${loc.level} $level';

  String _statusLabel(String status, AppLocalizations loc) =>
      status == Defines.spellPrep ? loc.preparedSpell : loc.knownSpell;

  Color _accentForLevel(int level, DndPalette p) {
    final accents = [
      p.textSecondary,
      p.accentPurple,
      p.accentOrange,
      p.accentTeal,
      p.accentPink,
      p.accentCyan,
      p.accentYellow,
      p.health,
      p.tempHealth,
      p.error,
    ];
    return accents[level % accents.length];
  }

  Future<void> _updateCurrentSlots(
    int levelIndex,
    int currentSlots,
    int totalSlots,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final spellSlotKey = _getSpellSlotKey(levelIndex);
    try {
      await widget.profileManager.updateSpellSlots(
        spellslot: spellSlotKey,
        total: totalSlots,
        spent: currentSlots,
      );
      await _fetchAndUpdateSlots();
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _editSpellSlots(int levelIndex) async {
    if (!_editable) return;
    final loc = AppLocalizations.of(context)!;
    final (totalSlots, currentSlots) = _spellSlotValues(levelIndex);
    final spellSlotKey = _getSpellSlotKey(levelIndex);
    if (!mounted) return;

    showDndDialog(
      context: context,
      builder: (context) {
        int newTotal = totalSlots;
        int newCurrent = currentSlots;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final p = DndPalette.of(context);

            Widget counterRow({
              required String label,
              required int value,
              required VoidCallback onDecrement,
              required VoidCallback onIncrement,
            }) {
              Widget step(IconData icon, Color color, VoidCallback onTap) {
                return IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: p.surfaceAlt,
                    side: BorderSide(color: p.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(DndRadius.sm),
                    ),
                  ),
                  icon: Icon(icon, color: color),
                  onPressed: onTap,
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: p.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      step(Icons.remove_rounded, p.damage, onDecrement),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '$value',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      step(Icons.add_rounded, p.health, onIncrement),
                    ],
                  ),
                ],
              );
            }

            return DndDialog(
              title:
                  '${loc.spellslotsforlevel} ${levelIndex == 0 ? loc.cantrip : levelIndex}',
              iconAsset: DndIcons.spell,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  counterRow(
                    label: loc.total,
                    value: newTotal,
                    onDecrement: () {
                      setDialogState(() {
                        if (newTotal > 0) newTotal--;
                        if (newCurrent > newTotal) newCurrent = newTotal;
                      });
                    },
                    onIncrement: () {
                      setDialogState(() {
                        newTotal++;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  counterRow(
                    label: loc.current,
                    value: newCurrent,
                    onDecrement: () {
                      setDialogState(() {
                        if (newCurrent > 0) newCurrent--;
                      });
                    },
                    onIncrement: () {
                      setDialogState(() {
                        if (newCurrent < newTotal) newCurrent++;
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
                    await widget.profileManager.updateSpellSlots(
                      spellslot: spellSlotKey,
                      total: newTotal,
                      spent: newCurrent,
                    );
                    await _fetchAndUpdateSlots();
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

  (int, int) _spellSlotValues(int levelIndex) {
    int totalSlots = 0;
    int currentSlots = 0;
    final spellSlotKey = _getSpellSlotKey(levelIndex);
    for (final slot in _spellSlots) {
      if (slot['spellslot'] == spellSlotKey) {
        totalSlots = (slot['total'] as num?)?.toInt() ?? 0;
        currentSlots = (slot['spent'] as num?)?.toInt() ?? 0;
      }
    }
    return (totalSlots, currentSlots);
  }

  String _getSpellSlotKey(int levelIndex) {
    switch (levelIndex) {
      case 0:
        return Defines.slotZero;
      case 1:
        return Defines.slotOne;
      case 2:
        return Defines.slotTwo;
      case 3:
        return Defines.slotThree;
      case 4:
        return Defines.slotFour;
      case 5:
        return Defines.slotFive;
      case 6:
        return Defines.slotSix;
      case 7:
        return Defines.slotSeven;
      case 8:
        return Defines.slotEight;
      case 9:
        return Defines.slotNine;
      default:
        return Defines.slotZero;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final hasSpells = spells.isNotEmpty;
    final visible = _filteredSpells();
    final grouped = _groupSpells(visible);
    final sortedLevels = grouped.keys.toList()..sort();
    final filteringSpells =
        _spellQuery.trim().isNotEmpty || _spellFilter != _SpellFilter.all;
    final preparedCount = spells
        .where((spell) => spell.status == Defines.spellPrep)
        .length;

    return Scaffold(
      appBar: DndAppBar(
        title: loc.spellbook,
        iconAsset: DndIcons.spellbook,
        leading: widget.leading,
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasSpells) ...[
                    DndCollectionHeader(
                      summary:
                          '${spells.length} ${spells.length == 1 ? loc.spell : loc.spells} · ${loc.preparedCount('$preparedCount')}',
                      summaryIconAsset: DndIcons.spellbook,
                      addLabel: loc.addSpell,
                      addIconAsset: DndIcons.spell,
                      onAdd: _editable ? _showAddOptions : null,
                    ),
                    const SizedBox(height: 20),
                  ],
                  DndSectionHeader(
                    title: loc.spellcasting,
                    iconAsset: DndIcons.spell,
                  ),
                  const SizedBox(height: 10),
                  _buildSpellcastingFields(),
                  if (hasSpells) ...[
                    const SizedBox(height: 22),
                    DndSectionHeader(
                      title: loc.spellslots,
                      iconAsset: DndIcons.spellbook,
                      trailing: _editable
                          ? TextButton(
                              onPressed: _showManageSlots,
                              child: Text(loc.manageSlots),
                            )
                          : null,
                    ),
                    const SizedBox(height: 10),
                    _buildSlotSummary(loc, p),
                    const SizedBox(height: 22),
                    if (spells.length > 4) ...[
                      DndCollectionSearchField(
                        controller: _spellSearchController,
                        hintText: loc.searchSpells,
                        clearTooltip: loc.clearSearch,
                        onChanged: (value) =>
                            setState(() => _spellQuery = value),
                        onClear: () {
                          _spellSearchController.clear();
                          setState(() => _spellQuery = '');
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    DndFilterChips<_SpellFilter>(
                      options: [
                        DndFilterOption(
                          value: _SpellFilter.all,
                          label: loc.filterAll,
                        ),
                        DndFilterOption(
                          value: _SpellFilter.prepared,
                          label: loc.filterPrepared,
                        ),
                        DndFilterOption(
                          value: _SpellFilter.known,
                          label: loc.filterKnown,
                        ),
                      ],
                      selected: _spellFilter,
                      onSelected: (value) =>
                          setState(() => _spellFilter = value),
                    ),
                    const SizedBox(height: 16),
                    if (visible.isEmpty)
                      DndCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            DndIcon(
                              DndIcons.search,
                              size: 28,
                              color: p.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              loc.noresultfound,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Cinzel',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              loc.noSearchResultsHint,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                height: 1.4,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () {
                                _spellSearchController.clear();
                                setState(() {
                                  _spellQuery = '';
                                  _spellFilter = _SpellFilter.all;
                                });
                              },
                              child: Text(loc.clearFilters),
                            ),
                          ],
                        ),
                      )
                    else
                      for (var i = 0; i < sortedLevels.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _buildSpellLevelSection(
                          sortedLevels[i],
                          grouped[sortedLevels[i]]!,
                          loc,
                          p,
                          expanded:
                              filteringSpells ||
                              _expandedSpellLevels.contains(sortedLevels[i]),
                          onToggle: filteringSpells
                              ? null
                              : () => setState(() {
                                  final level = sortedLevels[i];
                                  if (!_expandedSpellLevels.remove(level)) {
                                    _expandedSpellLevels.add(level);
                                  }
                                }),
                        ),
                      ],
                  ] else ...[
                    const SizedBox(height: 12),
                    DndEmptyState(
                      iconAsset: DndIcons.spellbook,
                      title: loc.spells,
                      message: loc.noSpellsYet,
                      actionLabel: _editable ? loc.addSpell : null,
                      onAction: _editable ? _showAddOptions : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpellLevelSection(
    int level,
    List<Spell> levelSpells,
    AppLocalizations loc,
    DndPalette p, {
    required bool expanded,
    required VoidCallback? onToggle,
  }) {
    final accent = _accentForLevel(level, p);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: onToggle != null,
          expanded: expanded,
          child: Tooltip(
            message: expanded ? loc.collapseLevel : loc.expandLevel,
            excludeFromSemantics: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('spell-level-header-$level'),
                borderRadius: BorderRadius.circular(12),
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      DndIconBadge(
                        asset: DndIcons.spell,
                        size: 30,
                        iconSize: 16,
                        color: accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _levelTitle(level, loc),
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 16.5,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      DndAnimatedNumber(
                        value: levelSpells.length,
                        pulse: true,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: expanded ? 0.25 : 0,
                        duration: DndMotion.durationFor(
                          context,
                          DndMotion.expansion,
                        ),
                        curve: DndMotion.standardCurve,
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 22,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: DndMotion.durationFor(context, DndMotion.expansion),
            curve: DndMotion.standardCurve,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 700;
                        const spacing = 14.0;
                        final cardWidth = wide
                            ? (constraints.maxWidth - spacing) / 2
                            : constraints.maxWidth;
                        return DndAnimatedListSize(
                          child: Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final spell in levelSpells)
                                DndEntrance(
                                  key: ValueKey(
                                    'spell-card-${spell.uuid ?? spell.name}',
                                  ),
                                  travel: 6,
                                  child: SizedBox(
                                    width: cardWidth,
                                    child: _buildSpellCard(
                                      spell,
                                      accent,
                                      loc,
                                      p,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }

  Widget _buildSpellCard(
    Spell spell,
    Color accent,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final isPrepared = spell.status == Defines.spellPrep;
    final reach = formatDndLength(spell.reach);
    final duration = (spell.duration ?? '').trim();

    return DndCollectionCard(
      iconAsset: DndIcons.spell,
      accentColor: accent,
      title: spell.name,
      badges: [
        DndBadge(
          label: isPrepared ? loc.filterPrepared : loc.filterKnown,
          iconAsset: isPrepared
              ? DndIcons.proficiencyProficient
              : DndIcons.proficiencyUnskilled,
          color: isPrepared ? p.gold : p.textSecondary,
        ),
      ],
      stats: [
        if (reach.isNotEmpty)
          DndStatChip(iconAsset: DndIcons.reach, label: '${loc.reach}: $reach'),
        if (duration.isNotEmpty)
          DndStatChip(
            iconAsset: DndIcons.time,
            label: '${loc.duration}: $duration',
            color: p.accentCyan,
          ),
      ],
      onTap: () => _showSpellDetails(spell),
      quickAction: IconButton(
        tooltip: loc.rollQuickRoll(spell.name),
        icon: DndIcon(DndIcons.roll, size: 19, color: p.gold),
        onPressed: () => _rollSpell(spell),
      ),
      menu: _editable
          ? DndOverflowMenu<_SpellMenuAction>(
              tooltip: loc.moreActions,
              items: [
                DndMenuItem(
                  value: _SpellMenuAction.toggleStatus,
                  label: isPrepared ? loc.markKnown : loc.markPrepared,
                  icon: isPrepared
                      ? Icons.radio_button_unchecked_rounded
                      : Icons.check_circle_outline_rounded,
                ),
                DndMenuItem(
                  value: _SpellMenuAction.edit,
                  label: loc.edit,
                  icon: Icons.edit_outlined,
                ),
                DndMenuItem(
                  value: _SpellMenuAction.delete,
                  label: loc.delete,
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                ),
              ],
              onSelected: (action) {
                switch (action) {
                  case _SpellMenuAction.toggleStatus:
                    _setSpellStatus(
                      spell,
                      isPrepared ? Defines.spellKnown : Defines.spellPrep,
                    );
                  case _SpellMenuAction.edit:
                    _openSpellEditor(spell: spell);
                  case _SpellMenuAction.delete:
                    _showDeleteConfirmationDialog(spell);
                }
              },
            )
          : null,
    );
  }
}

class _SpellEditorSheet extends StatefulWidget {
  final bool isWide;
  final Spell spell;
  final bool isNew;
  final Future<void> Function(Spell spell) onSubmit;

  const _SpellEditorSheet({
    required this.isWide,
    required this.spell,
    required this.isNew,
    required this.onSubmit,
  });

  @override
  State<_SpellEditorSheet> createState() => _SpellEditorSheetState();
}

class _SpellEditorSheetState extends State<_SpellEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _reachController;
  late final TextEditingController _durationController;
  late int _level;
  late String _status;
  bool _submitting = false;
  bool _initializedDescription = false;
  late final Map<TextEditingController, String> _initialTexts;
  late final int _initialLevel;
  late final String _initialStatus;
  String? _nameError;
  String? _reachError;

  bool get _isDirty {
    for (final entry in _initialTexts.entries) {
      if (entry.key.text != entry.value) return true;
    }
    return _level != _initialLevel || _status != _initialStatus;
  }

  @override
  void initState() {
    super.initState();
    final spell = widget.spell;
    _nameController = TextEditingController(text: spell.name);
    _descriptionController = TextEditingController(text: spell.description);
    _reachController = TextEditingController(
      text: formatDndLength(spell.reach),
    );
    _durationController = TextEditingController(text: spell.duration ?? '');
    _level = spell.level.clamp(0, 9);
    _status = spell.status == Defines.spellPrep
        ? Defines.spellPrep
        : Defines.spellKnown;
    _nameController.addListener(() {
      if (mounted && _nameError != null) setState(() => _nameError = null);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedDescription) return;
    _initializedDescription = true;
    final loc = AppLocalizations.of(context);
    if (loc != null && _descriptionController.text == loc.nodescription) {
      _descriptionController.clear();
    }
    _initialTexts = {
      _nameController: _nameController.text,
      _descriptionController: _descriptionController.text,
      _reachController: _reachController.text,
      _durationController: _durationController.text,
    };
    _initialLevel = _level;
    _initialStatus = _status;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _reachController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final loc = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _nameError = loc.spellNameRequired);
      return;
    }
    final reachText = _reachController.text.trim();
    final looksLikeRange = RegExp(
      r'ft|feet|foot|\bm\b|meters?|metres?',
      caseSensitive: false,
    ).hasMatch(reachText);
    final reachValid =
        reachText.isEmpty ||
        RegExp(r'^[^0-9]+$').hasMatch(reachText) ||
        RegExp(r'^[0-9.,/\s]+$').hasMatch(reachText) ||
        looksLikeRange;
    if (!reachValid) {
      setState(() => _reachError = loc.spellReachInvalid);
      return;
    }
    setState(() {
      _nameError = null;
      _reachError = null;
      _submitting = true;
    });
    final updated = Spell(
      name: trimmedName,
      description: _descriptionController.text,
      status: _status,
      level: _level,
      reach: canonicalLengthFromInput(reachText),
      duration: _durationController.text.trim(),
      automation: widget.spell.automation,
      uuid: widget.isNew ? null : widget.spell.uuid,
    );
    try {
      await widget.onSubmit(updated);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndUnsavedGuard(
      isDirty: () => _isDirty,
      child: DndSheetFrame(
        isWide: widget.isWide,
        title: widget.isNew ? loc.addSpell : loc.editSpell,
        subtitle: widget.isNew ? null : widget.spell.name,
        iconAsset: DndIcons.spell,
        iconColor: p.accentPurple,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DndSheetSection(
              title: loc.spell,
              iconAsset: DndIcons.spell,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndLabeledTextField(
                    key: const ValueKey('spell-name-field'),
                    label: loc.spellname,
                    controller: _nameController,
                    autofocus: widget.isNew,
                    textInputAction: TextInputAction.next,
                    errorText: _nameError,
                  ),
                  const SizedBox(height: 12),
                  DndResponsiveFieldWrap(
                    minColumnWidth: 380,
                    children: [
                      DndLabeledDropdown<int>(
                        label: loc.level,
                        value: _level,
                        items: [
                          for (var level = 0; level <= 9; level++)
                            DropdownMenuItem<int>(
                              value: level,
                              child: Text(
                                level == 0
                                    ? loc.cantrip
                                    : '${loc.level} $level',
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _level = value);
                          }
                        },
                      ),
                      DndLabeledDropdown<String>(
                        label: loc.status,
                        value: _status,
                        items: [
                          DropdownMenuItem<String>(
                            value: Defines.spellPrep,
                            child: Text(loc.preparedSpell),
                          ),
                          DropdownMenuItem<String>(
                            value: Defines.spellKnown,
                            child: Text(loc.knownSpell),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _status = value);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            DndSheetSection(
              title: loc.wikiDetails,
              iconAsset: DndIcons.book,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndResponsiveFieldWrap(
                    minColumnWidth: 380,
                    children: [
                      DndLabeledTextField(
                        key: const ValueKey('spell-reach-field'),
                        label: loc.reach,
                        controller: _reachController,
                        hintText: loc.reachHint(
                          lengthUnitSymbol() == 'm' ? '18 m' : '60 ft',
                        ),
                        errorText: _reachError,
                        textInputAction: TextInputAction.next,
                      ),
                      DndLabeledTextField(
                        key: const ValueKey('spell-duration-field'),
                        label: loc.duration,
                        controller: _durationController,
                        hintText: loc.spellDurationHint,
                        textInputAction: TextInputAction.next,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DndLabeledTextField(
                    key: const ValueKey('spell-description-field'),
                    label: loc.description,
                    controller: _descriptionController,
                    maxLines: 5,
                    minLines: 4,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _submitting
                ? null
                : () => closeDndEditor(context, () => _isDirty),
            child: Text(loc.abort),
          ),
          FilledButton(
            onPressed: _submitting ? null : _save,
            child: _submitting
                ? DndCircularProgressIndicator(
                    size: DndSpinnerSize.compact,
                    color: p.onGold,
                  )
                : Text(loc.save),
          ),
        ],
      ),
    );
  }
}

class Spell {
  String name;
  String description;
  String status;
  int level;
  String? reach;
  String? duration;
  String automation;
  Object? uuid;

  Spell({
    required this.name,
    required this.description,
    required this.status,
    required this.level,
    this.reach = '',
    this.duration = '',
    this.automation = '',
    this.uuid,
  });
}
