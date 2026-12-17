import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

class SpellEditingPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser wikiParser;

  const SpellEditingPage({
    super.key,
    required this.profileManager,
    required this.wikiParser,
  });

  @override
  SpellEditingPageState createState() => SpellEditingPageState();
}

class SpellEditingPageState extends State<SpellEditingPage> {
  final List<Spell> spells = [];

  late Map<String, String> statusMapping;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final loc = AppLocalizations.of(context)!;

      setState(() {
        statusMapping = {
          Defines.spellPrep: loc.preparedSpell,
          Defines.spellKnown: loc.knownSpell,
        };
      });

      _fetchSpells();
    });
  }

  Future<void> _fetchSpells() async {
    List<Map<String, dynamic>> fetchedSpells = await widget.profileManager
        .getAllSpells();
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;

    setState(() {
      spells.clear();
      for (var spell in fetchedSpells) {
        spells.add(
          Spell(
            name: spell['spellname'],
            description: spell['description'] ?? '',
            status: spell['status'] ?? loc.unknown,
            level: spell['level'] is int ? spell['level'] : 0,
            reach: spell['reach'] ?? '',
            duration: spell['duration'] ?? '',
            uuid: spell['ID'],
          ),
        );
      }
      spells.sort((a, b) => a.level.compareTo(b.level));
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.editspells,
        iconAsset: DndIcons.spellbook,
        actions: [
          PopupMenuButton<String>(
            tooltip: loc.add,
            icon: Icon(Icons.add_rounded, color: p.gold),
            onSelected: (value) {
              if (value == 'new') {
                _showAddSpellDialog();
              } else if (value == 'wiki') {
                _importSpellsFromWiki();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'new',
                child: Row(
                  children: [
                    Icon(Icons.add_rounded, size: 18, color: p.textSecondary),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        loc.wikiNewSpell,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'wiki',
                child: Row(
                  children: [
                    DndIcon(DndIcons.book, size: 18, color: p.textSecondary),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        loc.wikiImportSpellsFromWiki,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: DndBackdrop(
        child: spells.isEmpty
            ? SingleChildScrollView(
                child: Center(
                  child: DndEmptyState(
                    iconAsset: DndIcons.spellbook,
                    title: loc.spells,
                    message: loc.noSpellsYet,
                    actionLabel: loc.add,
                    onAction: () => _showAddOptionsSheet(context),
                  ),
                ),
              )
            : _buildSpellList(),
      ),
    );
  }

  Future<void> _showAddOptionsSheet(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        Widget option({
          required IconData icon,
          required String label,
          required String value,
        }) {
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.12),
                borderRadius: BorderRadius.circular(DndRadius.md),
              ),
              child: Icon(icon, color: p.gold, size: 22),
            ),
            title: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            onTap: () => Navigator.of(sheetContext).pop(value),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  loc.addSpell,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                option(
                  icon: Icons.add_rounded,
                  label: loc.wikiNewSpell,
                  value: 'new',
                ),
                const SizedBox(height: 4),
                option(
                  icon: Icons.menu_book_rounded,
                  label: loc.wikiImportSpellsFromWiki,
                  value: 'wiki',
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(loc.abort),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (choice == 'new') {
      _showAddSpellDialog();
    } else if (choice == 'wiki') {
      await _importSpellsFromWiki();
    }
  }

  Future<void> _importSpellsFromWiki() async {
    final loc = AppLocalizations.of(context)!;
    final selected = await pushWikiMultiPicker<SpellData>(
      context: context,
      parser: widget.wikiParser,
      category: WikiCategory.spells,
      title: loc.wikiImportSpellsTitle,
      confirmLabel: (count, l) =>
          l.wikiImportCount('$count', count == 1 ? l.spell : l.spells),
    );
    if (selected == null || selected.isEmpty || !mounted) return;
    for (final spellData in selected) {
      final spell = _convertSpellDataToSpell(spellData);
      final finalDescription = spell.description.isEmpty
          ? loc.nodescription
          : spell.description;
      await widget.profileManager.addSpell(
        spellName: spell.name,
        status: spell.status,
        level: spell.level,
        description: finalDescription,
        reach: spell.reach ?? '',
        duration: spell.duration ?? '',
      );
    }
    await _fetchSpells();
    if (!mounted) return;
    final noun = selected.length == 1 ? loc.spell : loc.spells;
    showDndSnackBar(context, loc.wikiImportedCount('${selected.length}', noun));
  }

  Widget _buildSpellList() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    Map<int, List<Spell>> groupedSpells = {};
    for (var spell in spells) {
      groupedSpells.putIfAbsent(spell.level, () => []).add(spell);
    }

    List<int> sortedLevels = groupedSpells.keys.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              for (final level in sortedLevels)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DndCard(
                    padding: EdgeInsets.zero,
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        initiallyExpanded: true,
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        leading: DndIconBadge(
                          asset: DndIcons.spell,
                          size: 34,
                          iconSize: 18,
                          color: p.accentPurple,
                        ),
                        title: Text(
                          level == 0 ? loc.cantrip : '${loc.level} $level',
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        children: [
                          for (
                            int i = 0;
                            i < groupedSpells[level]!.length;
                            i++
                          ) ...[
                            _buildSpellTile(groupedSpells[level]![i]),
                            if (i != groupedSpells[level]!.length - 1)
                              Divider(height: 1, indent: 50, color: p.divider),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpellTile(Spell spell) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final isPrepared = spell.status == Defines.spellPrep;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: DndIcon(DndIcons.spell, size: 19, color: p.gold),
      title: Text(spell.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: DndBadge(
            label: _getStatus(spell.status),
            iconAsset: isPrepared
                ? DndIcons.proficiencyProficient
                : DndIcons.proficiencyUnskilled,
            color: isPrepared ? p.gold : p.textSecondary,
          ),
        ),
      ),
      trailing: IconButton(
        icon: Icon(Icons.close_rounded, color: p.textSecondary, size: 19),
        tooltip: loc.delete,
        onPressed: () => _showDeleteConfirmationDialog(spell),
      ),
      onTap: () => _showSpellDetails(spell),
    );
  }

  Spell _convertSpellDataToSpell(SpellData spellData) {
    String name = spellData.name;
    String description = spellData.text;
    String? reach = spellData.range;
    String? duration = spellData.duration;

    int level = Defines.spellZero;
    try {
      level = int.parse(spellData.level);
    } catch (e) {
      level = Defines.spellZero;
    }

    return Spell(
      name: name,
      description: description,
      status: Defines.spellKnown,
      level: level,
      reach: reach,
      duration: duration,
    );
  }

  void _showAddSpellDialog() {
    var newspell = true;
    _showSpellDialog(
      Spell(
        name: '',
        description: '',
        status: Defines.spellKnown,
        level: Defines.spellZero,
        reach: '',
        duration: '',
      ),
      newspell,
    );
  }

  void _showSpellDetails(Spell spell) {
    var newSpell = false;
    _showSpellDialog(spell, newSpell);
  }

  void _showSpellDialog(Spell spell, bool newSpell) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController nameController = TextEditingController(
      text: spell.name,
    );
    final TextEditingController descriptionController = TextEditingController(
      text: spell.description,
    );
    final TextEditingController reachController = TextEditingController(
      text: spell.reach,
    );
    final TextEditingController durationController = TextEditingController(
      text: spell.duration,
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        String? nameError;
        bool isSaving = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> save() async {
              final trimmedName = nameController.text.trim();
              if (trimmedName.isEmpty) {
                setDialogState(() => nameError = loc.spellNameRequired);
                return;
              }
              setDialogState(() {
                nameError = null;
                isSaving = true;
              });
              spell.name = trimmedName;
              try {
                if (newSpell) {
                  await _addSpell(
                    spell,
                    descriptionController.text,
                    reachController.text,
                    durationController.text,
                  );
                } else {
                  await _updateSpell(
                    spell,
                    descriptionController.text,
                    reachController.text,
                    durationController.text,
                  );
                }
                if (!mounted) return;
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(true);
                }
                showDndSnackBar(this.context, loc.saved);
              } catch (_) {
                if (!mounted) return;
                setDialogState(() => isSaving = false);
                if (dialogContext.mounted) {
                  showDndErrorSnackBar(dialogContext, loc.operationFailed);
                }
              }
            }

            return DndDialog(
              title: newSpell ? loc.addSpell : loc.editSpell,
              iconAsset: DndIcons.spell,
              content: _buildSpellDetailForm(
                spell,
                nameController,
                descriptionController,
                reachController,
                durationController,
                nameError: nameError,
                isNew: newSpell,
                onNameChanged: () {
                  if (nameError != null) {
                    setDialogState(() => nameError = null);
                  }
                },
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: isSaving ? null : save,
                  child: isSaving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: DndPalette.of(context).onGold,
                          ),
                        )
                      : Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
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

  Widget _buildSpellDetailForm(
    Spell spell,
    TextEditingController nameController,
    TextEditingController descriptionController,
    TextEditingController reach,
    TextEditingController duration, {
    String? nameError,
    bool isNew = false,
    VoidCallback? onNameChanged,
  }) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: TextField(
            controller: nameController,
            autofocus: isNew,
            textInputAction: TextInputAction.next,
            onChanged: (value) {
              spell.name = value;
              onNameChanged?.call();
            },
            decoration: InputDecoration(
              labelText: loc.spellname,
              errorText: nameError,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildDescriptionTextField(descriptionController, loc.description, 4),
        const SizedBox(height: 16),
        _buildDescriptionTextField(reach, loc.reach, 1),
        const SizedBox(height: 16),
        _buildDescriptionTextField(duration, loc.duration, 1),
        const SizedBox(height: 16),
        _buildLevelDropdown(spell),
        const SizedBox(height: 16),
        _buildStatusDropdown(spell),
      ],
    );
  }

  Widget _buildDescriptionTextField(
    TextEditingController controller,
    String label,
    int maxLines,
  ) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _buildLevelDropdown(Spell spell) {
    final loc = AppLocalizations.of(context)!;
    return DropdownButtonFormField<int>(
      // ignore: deprecated_member_use
      value: spell.level,
      decoration: InputDecoration(
        labelText: loc.level,
        border: const OutlineInputBorder(),
      ),
      items: List.generate(10, (index) => index).map((int level) {
        return DropdownMenuItem<int>(
          value: level,
          child: Text(level == 0 ? loc.cantrip : '${loc.level} $level'),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            spell.level = value;
          });
        }
      },
    );
  }

  Widget _buildStatusDropdown(Spell spell) {
    final loc = AppLocalizations.of(context)!;
    const List<String> statuses = [Defines.spellPrep, Defines.spellKnown];

    return DropdownButtonFormField<String>(
      // ignore: deprecated_member_use
      value: spell.status,
      decoration: InputDecoration(
        labelText: loc.status,
        border: OutlineInputBorder(),
      ),
      items: statuses.map((String status) {
        return DropdownMenuItem<String>(
          value: status,
          child: Text(_getStatus(status)),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            spell.status = value;
          });
        }
      },
    );
  }

  Future<void> _updateSpell(
    Spell spell,
    String description,
    String? reach,
    String? duration,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    final finalReach = reach ?? "";
    final finalDuration = duration ?? "";

    await widget.profileManager.updateSpell(
      spellName: spell.name,
      status: spell.status,
      level: spell.level,
      description: finalDescription,
      reach: finalReach,
      duration: finalDuration,
      uuid: spell.uuid,
    );
    await _fetchSpells();
  }

  Future<void> _addSpell(
    Spell spell,
    String description,
    String? reach,
    String? duration,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    final finalReach = spell.reach ?? "";
    final finalDuration = spell.duration ?? "";

    await widget.profileManager.addSpell(
      spellName: spell.name,
      status: spell.status,
      level: spell.level,
      description: finalDescription,
      reach: finalReach,
      duration: finalDuration,
    );
    await _fetchSpells();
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

  String _getStatus(String status) {
    return statusMapping[status] ?? status;
  }
}

class Spell {
  String name;
  String description;
  String status;
  int level;
  String? reach;
  String? duration;
  Object? uuid;

  Spell({
    required this.name,
    required this.description,
    required this.status,
    required this.level,
    this.reach = "",
    this.duration = "",
    this.uuid,
  });
}
