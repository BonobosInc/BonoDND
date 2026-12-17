import 'package:dnd/configs/defines.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_weapon.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

class WeaponPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser? wikiParser;
  final Widget? leading;

  const WeaponPage({
    super.key,
    required this.profileManager,
    this.wikiParser,
    this.leading,
  });

  @override
  WeaponPageState createState() => WeaponPageState();
}

class WeaponPageState extends State<WeaponPage> {
  final List<Weapon> weapons = [];
  int attunementCount = 0;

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

  Future<void> _rollWeapon(Weapon weapon) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final snapshot = await CharacterRollResolver(widget.profileManager)
          .loadSnapshot();
      if (!mounted) return;
      await openWeaponDiceTray(
        context,
        storage: _rollStorage,
        snapshot: snapshot,
        weaponRow: {
          Defines.weaponName: weapon.name,
          Defines.weaponAttr: weapon.attribute,
          Defines.weaponReach: weapon.reach,
          Defines.weaponBonus: weapon.bonus,
          Defines.weaponDamage: weapon.damage,
          Defines.weaponDamageType: weapon.damageType,
          Defines.weaponDescription: weapon.description,
          Defines.weaponAttunement: weapon.attunement,
          'ID': weapon.uuid,
        },
        weaponName: weapon.name,
        characterId: _activeCharacterId,
        characterName: _activeCharacterName,
        canSaveSetup: _editable,
      );
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchWeapons();
    _fetchAttunementCount();
  }

  Future<void> _fetchAttunementCount() async {
    List<Map<String, dynamic>> stats = await widget.profileManager.getStats();

    setState(() {
      attunementCount = stats.first[Defines.statAttunmentCount] ?? 0;
    });
  }

  void _updateAttunementCount(int newCount) {
    widget.profileManager
        .updateStats(field: Defines.statAttunmentCount, value: newCount)
        .then((_) {
          _fetchAttunementCount();
        });
  }

  Future<void> _fetchWeapons() async {
    List<Map<String, dynamic>> fetchedWeapons = await widget.profileManager
        .getWeapons();

    setState(() {
      weapons.clear();
      for (var weapon in fetchedWeapons) {
        weapons.add(
          Weapon(
            name: weapon[Defines.weaponName],
            attribute: weapon[Defines.weaponAttr],
            reach: weapon[Defines.weaponReach],
            bonus: weapon[Defines.weaponBonus],
            damage: weapon[Defines.weaponDamage],
            damageType: weapon[Defines.weaponDamageType],
            description: weapon[Defines.weaponDescription],
            attunement: weapon[Defines.weaponAttunement],
            uuid: weapon['ID'],
          ),
        );
      }
    });
  }

  Future<void> _addWeapon(Weapon weapon, String description) async {
    final loc = AppLocalizations.of(context)!;
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    await widget.profileManager.addWeapon(
      weapon: weapon.name,
      attribute: weapon.attribute,
      reach: weapon.reach,
      bonus: weapon.bonus,
      damage: weapon.damage,
      damagetype: weapon.damageType,
      description: finalDescription,
      attunement: weapon.attunement,
    );
    await _fetchWeapons();
  }

  Future<void> _updateWeapon(Weapon weapon, String description) async {
    final loc = AppLocalizations.of(context)!;
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    await widget.profileManager.updateWeapons(
      weapon: weapon.name,
      attribute: weapon.attribute,
      reach: weapon.reach,
      bonus: weapon.bonus,
      damage: weapon.damage,
      damagetype: weapon.damageType,
      description: finalDescription,
      attunement: weapon.attunement,
      uuid: weapon.uuid!,
    );
    await _fetchWeapons();
  }

  Future<void> _deleteWeapon(dynamic uuid) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await widget.profileManager.removeweapon(uuid);
      await _fetchWeapons();
      if (mounted) showDndSnackBar(context, loc.deleted);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  void _showWeaponDialog(Weapon weapon, bool isNewWeapon) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController nameController = TextEditingController(
      text: weapon.name,
    );
    final TextEditingController attributeController = TextEditingController(
      text: weapon.attribute,
    );
    final TextEditingController reachController = TextEditingController(
      text: weapon.reach,
    );
    final TextEditingController bonusController = TextEditingController(
      text: weapon.bonus,
    );
    final TextEditingController damageController = TextEditingController(
      text: weapon.damage,
    );
    final TextEditingController damageTypeController = TextEditingController(
      text: weapon.damageType,
    );
    final TextEditingController descriptionController = TextEditingController(
      text: weapon.description,
    );
    final TextEditingController attunementController = TextEditingController(
      text: weapon.attunement?.toString(),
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
                setDialogState(() => nameError = loc.weaponNameRequired);
                return;
              }
              setDialogState(() {
                nameError = null;
                isSaving = true;
              });
              final newWeapon = Weapon(
                name: trimmedName,
                attribute: attributeController.text.trim(),
                reach: reachController.text.trim(),
                bonus: bonusController.text.trim(),
                damage: damageController.text.trim(),
                damageType: damageTypeController.text.trim(),
                description: descriptionController.text,
                attunement: int.tryParse(attunementController.text),
                uuid: isNewWeapon ? null : weapon.uuid,
              );
              try {
                if (isNewWeapon) {
                  await _addWeapon(newWeapon, descriptionController.text);
                } else {
                  await _updateWeapon(newWeapon, descriptionController.text);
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
              title: isNewWeapon ? loc.addweapon : loc.editweapon,
              iconAsset: DndIcons.weaponIcon(nameController.text),
              content: _buildWeaponDetailForm(
                nameController,
                attributeController,
                reachController,
                bonusController,
                damageController,
                damageTypeController,
                descriptionController,
                attunementController,
                weapon,
                setDialogState,
                nameError: nameError,
                isNew: isNewWeapon,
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
                      ? DndCircularProgressIndicator(
                          size: DndSpinnerSize.compact,
                          color: DndPalette.of(context).onGold,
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

  Widget _buildWeaponDetailForm(
    TextEditingController nameController,
    TextEditingController attributeController,
    TextEditingController reachController,
    TextEditingController bonusController,
    TextEditingController damageController,
    TextEditingController damageTypeController,
    TextEditingController descriptionController,
    TextEditingController attunementController,
    Weapon weapon,
    void Function(void Function()) setState, {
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
            onChanged: (_) => onNameChanged?.call(),
            decoration: InputDecoration(
              labelText: loc.weapon,
              errorText: nameError,
            ),
          ),
        ),
        _buildTextField(loc.reach, reachController),
        _buildTextField(loc.damagetype, damageTypeController),
        _buildTextField(loc.bonus, bonusController),
        _buildTextField(loc.damage, damageController),
        _buildTextField(loc.attribute, attributeController),
        _buildCheckbox(
          loc.attunement,
          attunementController.text.isNotEmpty &&
              attunementController.text != '0',
          (value) {
            setState(() {
              final wasChecked = attunementController.text == '1';
              final isNowChecked = value == true;

              if (!wasChecked && isNowChecked && attunementCount >= 3) {
                showDialog(
                  context: context,
                  builder: (context) => DndDialog(
                    title: loc.attunementlimitReached,
                    iconAsset: DndIcons.attunement,
                    content: Text(
                      loc.attunementLimit,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        height: 1.5,
                        color: DndPalette.of(context).textSecondary,
                      ),
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(loc.ok),
                      ),
                    ],
                  ),
                );
                return;
              }

              if (isNowChecked) {
                attunementController.text = '1';
                attunementCount++;
                _updateAttunementCount(attunementCount);
              } else {
                attunementController.text = '';
                attunementCount--;
                _updateAttunementCount(attunementCount);
              }
            });
          },
        ),
        _buildDescriptionTextField(descriptionController),
      ],
    );
  }

  Future<void> _showWeaponAddOptionsSheet(BuildContext context) async {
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
                  loc.addweapon,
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
                  label: loc.wikiNewWeapon,
                  value: 'new',
                ),
                if (widget.wikiParser != null) ...[
                  const SizedBox(height: 4),
                  option(
                    icon: Icons.menu_book_rounded,
                    label: loc.wikiImportWeaponsFromWiki,
                    value: 'wiki',
                  ),
                ],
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
      _showAddWeaponDialog();
    } else if (choice == 'wiki') {
      await _importWeaponsFromWiki();
    }
  }

  Future<void> _importWeaponsFromWiki() async {
    final parser = widget.wikiParser;
    if (parser == null) return;
    final loc = AppLocalizations.of(context)!;
    final selected = await pushWikiMultiPicker<ItemData>(
      context: context,
      parser: parser,
      category: WikiCategory.items,
      title: loc.wikiImportWeaponsTitle,
      iconAsset: DndIcons.weaponIcon('sword'),
      weaponPicker: true,
      entryFilter: (entry) => entry is ItemData && isWikiWeaponItem(entry),
      confirmLabel: (count, l) =>
          l.wikiImportCount('$count', count == 1 ? l.weapon : l.weapons),
    );
    if (selected == null || selected.isEmpty || !mounted) return;
    for (final item in selected) {
      final importData = mapWikiWeaponItemToCharacter(item, loc);
      await widget.profileManager.addWeapon(
        weapon: importData.name,
        attribute: '',
        reach: importData.reach,
        bonus: '',
        damage: importData.damage,
        damagetype: importData.damageType,
        description: importData.description,
        attunement: importData.attunement,
      );
    }
    await _fetchWeapons();
    if (!mounted) return;
    final noun = selected.length == 1 ? loc.weapon : loc.weapons;
    showDndSnackBar(context, loc.wikiImportedCount('${selected.length}', noun));
  }

  void _showAddWeaponDialog() {
    _showWeaponDialog(
      Weapon(
        name: '',
        attribute: '',
        reach: '',
        bonus: '',
        damage: '',
        damageType: '',
        description: '',
        attunement: 0,
      ),
      true,
    );
  }

  Future<void> _showDeleteConfirmationDialog(Weapon weapon) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.confirmdelete,
      message: loc.confirmItemDelete(weapon.name),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.weaponIcon(weapon.name),
      destructive: true,
    );
    if (confirmed) {
      await _deleteWeapon(weapon.uuid!);
    }
  }

  Widget _statChip(BuildContext context, String iconAsset, String label) {
    final p = DndPalette.of(context);
    if (label.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(DndRadius.sm),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DndIcon(iconAsset, size: 14, color: p.gold),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return Scaffold(
      appBar: DndAppBar(
        title: loc.weapons,
        iconAsset: DndIcons.weaponIcon('sword'),
        leading: widget.leading,
        actions: [
          if (_editable)
            PopupMenuButton<String>(
              tooltip: loc.add,
              icon: Icon(Icons.add_rounded, color: p.gold),
              onSelected: (value) {
                if (value == 'new') {
                  _showAddWeaponDialog();
                } else if (value == 'wiki') {
                  _importWeaponsFromWiki();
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
                          loc.wikiNewWeapon,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.wikiParser != null)
                  PopupMenuItem(
                    value: 'wiki',
                    child: Row(
                      children: [
                        DndIcon(
                          DndIcons.book,
                          size: 18,
                          color: p.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            loc.wikiImportWeaponsFromWiki,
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
        child: weapons.isEmpty
            ? SingleChildScrollView(
                child: Center(
                  child: DndEmptyState(
                    iconAsset: DndIcons.weaponIcon('sword'),
                    title: loc.weapons,
                    message: loc.noWeaponsYet,
                    actionLabel: _editable ? loc.addweapon : null,
                    onAction: _editable
                        ? () => _showWeaponAddOptionsSheet(context)
                        : null,
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                itemCount: weapons.length,
                itemBuilder: (context, index) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: _buildWeaponTile(weapons[index]),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildWeaponTile(Weapon weapon) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final damageLabel = '${weapon.bonus ?? ''} ${weapon.damage ?? ''}'.trim();
    final description = (weapon.description ?? '').trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DndCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
        accentColor: p.accentOrange,
        onTap: () {
          if (_editable) {
            _showWeaponDialog(weapon, false);
          } else {
            _showWeaponDetailsReadOnly(weapon);
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DndIconBadge(
              asset: DndIcons.weaponIcon(weapon.name),
              size: 46,
              iconSize: 25,
              color: p.accentOrange,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          weapon.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (weapon.attunement == 1)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: DndBadge(
                            label: loc.attunement,
                            iconAsset: DndIcons.attunement,
                            color: p.accentPurple,
                          ),
                        ),
                    ],
                  ),
                  if (damageLabel.isNotEmpty ||
                      (weapon.damageType ?? '').isNotEmpty ||
                      (weapon.reach ?? '').isNotEmpty ||
                      (weapon.attribute ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (damageLabel.isNotEmpty)
                          _statChip(
                            context,
                            DndIcons.damageIcon(weapon.damageType),
                            damageLabel,
                          ),
                        if ((weapon.damageType ?? '').isNotEmpty)
                          _statChip(
                            context,
                            DndIcons.damageIcon(weapon.damageType),
                            weapon.damageType!,
                          ),
                        if ((weapon.reach ?? '').isNotEmpty)
                          _statChip(context, DndIcons.reach, weapon.reach!),
                        if ((weapon.attribute ?? '').isNotEmpty)
                          _statChip(
                            context,
                            DndIcons.abilityIcon(weapon.attribute),
                            weapon.attribute!,
                          ),
                      ],
                    ),
                  ],
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.45,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              icon: DndIcon(DndIcons.roll, size: 19, color: p.gold),
              tooltip: loc.rollQuickRoll(weapon.name),
              onPressed: () => _rollWeapon(weapon),
            ),
            if (_editable)
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  color: p.textSecondary,
                  size: 19,
                ),
                tooltip: loc.delete,
                onPressed: () => _showDeleteConfirmationDialog(weapon),
              ),
          ],
        ),
      ),
    );
  }

  void _showWeaponDetailsReadOnly(Weapon weapon) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final description = (weapon.description ?? '').trim();
    showDialog(
      context: context,
      builder: (context) => DndDialog(
        title: weapon.name,
        iconAsset: DndIcons.weaponIcon(weapon.name),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if ((weapon.damage ?? '').isNotEmpty ||
                (weapon.damageType ?? '').isNotEmpty ||
                (weapon.bonus ?? '').isNotEmpty ||
                (weapon.reach ?? '').isNotEmpty ||
                (weapon.attribute ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if ((weapon.bonus ?? '').isNotEmpty ||
                        (weapon.damage ?? '').isNotEmpty)
                      _statChip(
                        context,
                        DndIcons.damageIcon(weapon.damageType),
                        '${weapon.bonus ?? ''} ${weapon.damage ?? ''}'.trim(),
                      ),
                    if ((weapon.damageType ?? '').isNotEmpty)
                      _statChip(
                        context,
                        DndIcons.damageIcon(weapon.damageType),
                        '${loc.damagetype}: ${weapon.damageType}',
                      ),
                    if ((weapon.reach ?? '').isNotEmpty)
                      _statChip(
                        context,
                        DndIcons.reach,
                        '${loc.reach}: ${weapon.reach}',
                      ),
                    if ((weapon.attribute ?? '').isNotEmpty)
                      _statChip(
                        context,
                        DndIcons.abilityIcon(weapon.attribute),
                        '${loc.attribute}: ${weapon.attribute}',
                      ),
                  ],
                ),
              ),
            Text(
              description.isNotEmpty ? description : loc.nodescription,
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
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Widget _buildCheckbox(
    String label,
    bool value,
    ValueChanged<bool?> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Checkbox(
            value: value,
            onChanged: (newValue) {
              onChanged(newValue);
            },
          ),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }

  Widget _buildDescriptionTextField(TextEditingController controller) {
    final loc = AppLocalizations.of(context)!;
    return TextField(
      controller: controller,
      maxLines: 4,
      decoration: InputDecoration(labelText: loc.description),
    );
  }
}

class Weapon {
  String name;
  String? attribute;
  String? reach;
  String? bonus;
  String? damage;
  String? damageType;
  String? description;
  int? attunement;
  Object? uuid;

  Weapon({
    required this.name,
    this.attribute,
    this.reach,
    this.bonus,
    this.damage,
    this.damageType,
    this.description,
    this.attunement,
    this.uuid,
  });
}
