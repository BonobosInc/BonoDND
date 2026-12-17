import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/views/dice/dice_entry.dart';

import 'spell_editing_view.dart';

import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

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
        spellRow: {'ID': spell.uuid, 'spellname': spell.name},
        spellName: spell.name,
        characterId: _activeCharacterId,
        characterName: _activeCharacterName,
        canSaveSetup: _editable,
      );
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  final TextEditingController _spellAttackController = TextEditingController();
  final TextEditingController _spellDcController = TextEditingController();
  final TextEditingController _spellcastingClassController =
      TextEditingController();
  final TextEditingController _spellcastingAbilityController =
      TextEditingController();
  final TextEditingController _spellSearchController = TextEditingController();
  final DndSaveController _saveController = DndSaveController();
  String _spellQuery = '';

  List<List<Spell>> spellLevels = List.generate(10, (index) => []);
  List<Map<String, dynamic>> _spellSlots = [];

  @override
  void dispose() {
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
    _initializeFields();
    _fetchSpells();
  }

  Future<void> _initializeFields() async {
    var initialStats = await widget.profileManager.getStats();
    var initialInfo = await widget.profileManager.getProfileInfo();

    int spellAttackBonus = initialStats[0][Defines.statSpellAttackBonus] ?? 0;
    int spellSaveDC = initialStats[0][Defines.statSpellSaveDC] ?? 0;
    String spellcastingClass =
        initialInfo[0][Defines.infoSpellcastingClass] ?? "";
    String spellcastingAbility =
        initialInfo[0][Defines.infoSpellcastingAbility] ?? "";

    _spellAttackController.text = spellAttackBonus.toString();

    _spellDcController.text = spellSaveDC.toString();

    _spellcastingClassController.text = spellcastingClass;

    _spellcastingAbilityController.text = spellcastingAbility;
  }

  Future<void> _fetchSpells() async {
    final results = await Future.wait([
      widget.profileManager.getAllSpells(),
      widget.profileManager.getSpellSlots(),
    ]);
    final spellsWithLevels = results[0];
    final slots = results[1];
    final nextLevels = List.generate(10, (index) => <Spell>[]);

    final showAll = widget.profileManager.listAllSpells;

    for (var spell in spellsWithLevels) {
      if ((showAll || spell['status'] == Defines.spellPrep) &&
          spell['level'] != null) {
        int level;

        if (spell['level'] is String) {
          level = int.tryParse(spell['level']) ?? 0;
        } else if (spell['level'] is int) {
          level = spell['level'];
        } else {
          continue;
        }

        Spell spellObj = Spell(
          name: spell['spellname'] ?? '',
          description: spell['description'] ?? '',
          status: spell['status'] ?? '',
          level: level,
          reach: spell['reach'] ?? '',
          duration: spell['duration'] ?? '',
          uuid: spell['ID'],
        );

        if (level >= 0 && level < nextLevels.length) {
          nextLevels[level].add(spellObj);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      spellLevels = nextLevels;
      _spellSlots = slots;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.spellbook,
        iconAsset: DndIcons.spellbook,
        leading: widget.leading,
        actions: [
          if (_editable)
            IconButton(
              icon: DndIcon(DndIcons.settings, size: 21, color: p.gold),
              tooltip: loc.editspells,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SpellEditingPage(
                      profileManager: widget.profileManager,
                      wikiParser: widget.wikiParser,
                    ),
                  ),
                );
                await _fetchSpells();
              },
            ),
        ],
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DndSectionHeader(
                    title: loc.spellcasting,
                    iconAsset: DndIcons.spell,
                  ),
                  const SizedBox(height: 12),
                  _buildSpellcastingFields(),
                  const SizedBox(height: 26),
                  DndSectionHeader(
                    title: loc.spells,
                    iconAsset: DndIcons.spellbook,
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: TextField(
                      controller: _spellSearchController,
                      onChanged: (value) => setState(() => _spellQuery = value),
                      decoration: InputDecoration(
                        hintText: loc.searchSpells,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(13),
                          child: DndIcon(
                            DndIcons.search,
                            size: 18,
                            color: p.textMuted,
                          ),
                        ),
                        suffixIcon: _spellQuery.isEmpty
                            ? null
                            : IconButton(
                                tooltip: loc.clearSearch,
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: p.textSecondary,
                                ),
                                onPressed: () {
                                  _spellSearchController.clear();
                                  setState(() => _spellQuery = '');
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildSpellLevelFields(),
                ],
              ),
            ),
          ),
        ),
      ),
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
              final columns = constraints.maxWidth >= 640 ? 4 : 2;
              const spacing = 12.0;
              final tileWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              final fields = <Widget>[
                _buildTextField(
                  controller: _spellAttackController,
                  label: loc.spellattack,
                  hint: '',
                  onChanged: (value) =>
                      _updateField(Defines.statSpellAttackBonus, value),
                  isIntegerField: true,
                  iconAsset: DndIcons.d20,
                ),
                _buildTextField(
                  controller: _spellDcController,
                  label: loc.spelldc,
                  hint: '',
                  onChanged: (value) =>
                      _updateField(Defines.statSpellSaveDC, value),
                  isIntegerField: true,
                  iconAsset: DndIcons.target,
                ),
                _buildTextField(
                  controller: _spellcastingClassController,
                  label: loc.spellclass,
                  hint: '',
                  onChanged: (value) =>
                      _updateField(Defines.infoSpellcastingClass, value),
                  iconAsset: DndIcons.classIcon('wizard'),
                ),
                _buildTextField(
                  controller: _spellcastingAbilityController,
                  label: loc.spellcastingability,
                  hint: '',
                  onChanged: (value) =>
                      _updateField(Defines.infoSpellcastingAbility, value),
                  iconAsset: DndIcons.abilityIcon('intelligence'),
                ),
              ];
              return Wrap(
                spacing: spacing,
                runSpacing: 12,
                children: [
                  for (final field in fields)
                    SizedBox(width: tileWidth, child: field),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required Function(String) onChanged,
    bool isIntegerField = false,
    String? iconAsset,
  }) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (iconAsset != null) ...[
              DndIcon(iconAsset, size: 14, color: p.gold),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                label.toUpperCase(),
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
          ],
        ),
        const SizedBox(height: 6),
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
            fontSize: isIntegerField ? 17 : 14,
            fontWeight: isIntegerField ? FontWeight.w600 : FontWeight.w400,
            color: p.textPrimary,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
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

  Widget _buildSpellLevelFields() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final query = _spellQuery.trim().toLowerCase();
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount;
        if (constraints.maxWidth > 1040) {
          crossAxisCount = 3;
        } else if (constraints.maxWidth > 640) {
          crossAxisCount = 2;
        } else {
          crossAxisCount = 1;
        }
        const spacing = 14.0;
        final tileWidth =
            (constraints.maxWidth - spacing * (crossAxisCount - 1)) /
            crossAxisCount;

        final cards = <Widget>[];
        for (
          int levelIndex = 0;
          levelIndex < spellLevels.length;
          levelIndex++
        ) {
          final visibleSpells = spellLevels[levelIndex]
              .where(
                (spell) =>
                    query.isEmpty || spell.name.toLowerCase().contains(query),
              )
              .toList();
          if (query.isNotEmpty && visibleSpells.isEmpty) continue;

          cards.add(
            SizedBox(
              width: tileWidth,
              child: DndCard(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (levelIndex > 0 && _editable) {
                          _editSpellSlots(levelIndex);
                        }
                      },
                      child: Row(
                        children: [
                          if (levelIndex > 0) _buildDecrementButton(levelIndex),
                          Expanded(
                            child: Text(
                              levelIndex == 0
                                  ? loc.cantrip
                                  : '${loc.level} $levelIndex',
                              style: TextStyle(
                                fontFamily: 'Cinzel',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (levelIndex > 0)
                            _buildSpellSlotControls(levelIndex),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (visibleSpells.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4, left: 2),
                        child: Text(
                          '\u2014',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            color: p.textMuted,
                          ),
                        ),
                      )
                    else
                      ..._buildSpellNames(levelIndex, query: query),
                  ],
                ),
              ),
            ),
          );
        }

        if (cards.isEmpty) {
          return DndCard(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Text(
                loc.noresultfound,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  color: p.textSecondary,
                ),
              ),
            ),
          );
        }

        return Wrap(spacing: spacing, runSpacing: spacing, children: cards);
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

  Widget _buildDecrementButton(int levelIndex) {
    final p = DndPalette.of(context);
    final (totalSlots, currentSlots) = _spellSlotValues(levelIndex);
    return IconButton(
      tooltip: AppLocalizations.of(context)!.restoreSpellSlot,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: const EdgeInsets.all(8),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        backgroundColor: Color.alphaBlend(
          p.damage.withValues(alpha: p.isDark ? 0.14 : 0.10),
          p.surface,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.xs),
        ),
      ),
      icon: Icon(Icons.remove_rounded, size: 18, color: p.damage),
      onPressed: () {
        if (currentSlots > 0) {
          _updateCurrentSlots(levelIndex, currentSlots - 1, totalSlots);
        }
      },
    );
  }

  Widget _buildSpellSlotControls(int levelIndex) {
    final p = DndPalette.of(context);
    final loc = AppLocalizations.of(context)!;
    final (totalSlots, currentSlots) = _spellSlotValues(levelIndex);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${loc.slotsUsed} $currentSlots/$totalSlots',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: p.textSecondary,
          ),
        ),
        IconButton(
          tooltip: loc.useSpellSlot,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: const EdgeInsets.all(8),
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(
            backgroundColor: Color.alphaBlend(
              p.health.withValues(alpha: p.isDark ? 0.14 : 0.10),
              p.surface,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DndRadius.xs),
            ),
          ),
          icon: Icon(Icons.add_rounded, size: 18, color: p.health),
          onPressed: () {
            if (currentSlots < totalSlots) {
              _updateCurrentSlots(levelIndex, currentSlots + 1, totalSlots);
            }
          },
        ),
      ],
    );
  }

  Future<void> _updateCurrentSlots(
    int levelIndex,
    int currentSlots,
    int totalSlots,
  ) async {
    final loc = AppLocalizations.of(context)!;
    String spellSlotKey = _getSpellSlotKey(levelIndex);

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

  List<Widget> _buildSpellNames(int levelIndex, {String query = ''}) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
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
    final accent = accents[levelIndex % accents.length];

    return [
      Wrap(
        alignment: WrapAlignment.start,
        spacing: 8.0,
        runSpacing: 8.0,
        children: [
          for (final spell in spellLevels[levelIndex].where(
            (spell) =>
                query.isEmpty || spell.name.toLowerCase().contains(query),
          ))
            GestureDetector(
              onTap: () async {
                Map<String, dynamic> spelldata = await widget.profileManager
                    .getSpell(spell.uuid!);
                if (!mounted) return;
                _showSpellDescription(spell.name, spelldata);
              },
              child: Container(
                constraints: const BoxConstraints(maxWidth: 190),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    accent.withValues(alpha: p.isDark ? 0.08 : 0.06),
                    p.surfaceAlt,
                  ),
                  borderRadius: BorderRadius.circular(DndRadius.sm),
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.profileManager.listAllSpells) ...[
                      Tooltip(
                        message: spell.status == Defines.spellPrep
                            ? loc.preparedSpell
                            : loc.knownSpell,
                        child: DndIcon(
                          spell.status == Defines.spellPrep
                              ? DndIcons.proficiencyProficient
                              : DndIcons.proficiencyUnskilled,
                          size: 14,
                          color: spell.status == Defines.spellPrep
                              ? p.gold
                              : p.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        spell.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Tooltip(
                      message: loc.rollSpellRoll,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _rollSpell(spell),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: DndIcon(
                            DndIcons.roll,
                            size: 15,
                            color: p.gold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ];
  }

  void _showSpellDescription(String spellName, Map<String, dynamic> spellData) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return DndDialog(
          title: spellName,
          iconAsset: DndIcons.spell,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DndBadge(
                    label: '${loc.reach}: ${spellData['reach'] ?? loc.unknown}',
                    iconAsset: DndIcons.reach,
                    color: p.accentOrange,
                  ),
                  DndBadge(
                    label:
                        '${loc.duration}: ${spellData['duration'] ?? loc.unknown}',
                    iconAsset: DndIcons.time,
                    color: p.accentCyan,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                loc.description.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                spellData['description'] ?? loc.nodescription,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  height: 1.5,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(loc.close),
            ),
          ],
        );
      },
    );
  }

  void _editSpellSlots(int levelIndex) async {
    final loc = AppLocalizations.of(context)!;
    final (totalSlots, currentSlots) = _spellSlotValues(levelIndex);
    final spellSlotKey = _getSpellSlotKey(levelIndex);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        int newTotal = totalSlots;
        int newCurrent = currentSlots;

        return StatefulBuilder(
          builder: (context, setState) {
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
                      setState(() {
                        if (newTotal > 0) newTotal--;
                      });
                    },
                    onIncrement: () {
                      setState(() {
                        newTotal++;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  counterRow(
                    label: loc.current,
                    value: newCurrent,
                    onDecrement: () {
                      setState(() {
                        if (newCurrent > 0) newCurrent--;
                      });
                    },
                    onIncrement: () {
                      setState(() {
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

  Future<void> _fetchAndUpdateSlots() async {
    final slots = await widget.profileManager.getSpellSlots();
    if (!mounted) return;
    setState(() {
      _spellSlots = slots;
    });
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
}
