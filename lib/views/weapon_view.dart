import 'package:dnd/configs/defines.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/dice/character_roll_resolver.dart';
import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/dice/roll_storage.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_weapon.dart';
import 'package:dnd/configs/units.dart' hide formatDndWeight;
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_unsaved_guard.dart';

enum _WeaponMenuAction { edit, delete }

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
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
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

  @override
  void initState() {
    super.initState();
    appUnits.addListener(_handleUnitsChanged);
    _fetchWeapons();
    _fetchAttunementCount();
  }

  void _handleUnitsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    appUnits.removeListener(_handleUnitsChanged);
    _searchController.dispose();
    super.dispose();
  }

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
          'automation': weapon.automation,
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

  Future<void> _fetchAttunementCount() async {
    final stats = await widget.profileManager.getStats();
    if (!mounted || stats.isEmpty) return;
    setState(() {
      attunementCount = stats.first[Defines.statAttunmentCount] ?? 0;
    });
  }

  Future<void> _updateAttunementCount(int newCount) async {
    await widget.profileManager.updateStats(
      field: Defines.statAttunmentCount,
      value: newCount,
    );
    await _fetchAttunementCount();
  }

  Future<void> _fetchWeapons() async {
    final fetchedWeapons = await widget.profileManager.getWeapons();
    if (!mounted) return;
    setState(() {
      weapons.clear();
      for (final weapon in fetchedWeapons) {
        weapons.add(
          Weapon(
            name: weapon[Defines.weaponName] ?? '',
            attribute: weapon[Defines.weaponAttr],
            reach: weapon[Defines.weaponReach],
            bonus: weapon[Defines.weaponBonus],
            damage: weapon[Defines.weaponDamage],
            damageType: weapon[Defines.weaponDamageType],
            description: weapon[Defines.weaponDescription],
            attunement: weapon[Defines.weaponAttunement],
            weight: weapon[Defines.weaponWeight]?.toString(),
            value: weapon[Defines.weaponValue]?.toString(),
            properties: weapon[Defines.weaponProperties]?.toString(),
            automation: normalizeRollAutomationJson(weapon['automation']),
            uuid: weapon['ID'],
          ),
        );
      }
    });
  }

  Future<void> _persistWeapon(
    Weapon weapon,
    String rawDescription, {
    required bool isNew,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final trimmedDescription = rawDescription.trim();
    final finalDescription = trimmedDescription.isEmpty
        ? loc.nodescription
        : trimmedDescription;
    final weight = (weapon.weight ?? '').trim();
    final value = (weapon.value ?? '').trim();
    final properties = (weapon.properties ?? '').trim();

    if (isNew) {
      await widget.profileManager.addWeapon(
        weapon: weapon.name,
        attribute: weapon.attribute,
        reach: weapon.reach,
        bonus: weapon.bonus,
        damage: weapon.damage,
        damagetype: weapon.damageType,
        description: finalDescription,
        attunement: weapon.attunement,
        weight: weight,
        value: value,
        properties: properties,
      );
    } else {
      await widget.profileManager.updateWeapons(
        weapon: weapon.name,
        attribute: weapon.attribute,
        reach: weapon.reach,
        bonus: weapon.bonus,
        damage: weapon.damage,
        damagetype: weapon.damageType,
        description: finalDescription,
        attunement: weapon.attunement,
        weight: weight,
        value: value,
        properties: properties,
        uuid: weapon.uuid!,
      );
    }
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

  Future<void> _showAddOptions() async {
    final loc = AppLocalizations.of(context)!;
    await showDndAddOptionsSheet(
      context,
      title: loc.addweapon,
      newLabel: loc.wikiNewWeapon,
      importLabel: loc.wikiImportWeaponsFromWiki,
      onNew: _showAddWeaponEditor,
      onImport: _importWeaponsFromWiki,
      canImport: widget.wikiParser != null,
    );
  }

  Future<void> _showAddWeaponEditor() async {
    if (!mounted) return;
    await _openWeaponEditor(isNew: true);
  }

  Future<void> _openWeaponEditor({Weapon? weapon, bool isNew = false}) async {
    final loc = AppLocalizations.of(context)!;
    final initial =
        weapon ??
        Weapon(
          name: '',
          attribute: '',
          reach: '',
          bonus: '',
          damage: '',
          damageType: '',
          description: '',
          attunement: 0,
          weight: '',
          value: '',
          properties: '',
          automation: '',
        );
    final saved = await showDndSheet<bool>(
      context,
      dismissible: false,
      builder: (sheetContext, isWide) => _WeaponEditorSheet(
        isWide: isWide,
        weapon: initial,
        isNew: isNew,
        attunementCount: attunementCount,
        onUpdateAttunementCount: _updateAttunementCount,
        onSubmit: (updated, rawDescription) =>
            _persistWeapon(updated, rawDescription, isNew: isNew),
      ),
    );
    if (saved == true && mounted) {
      showDndSnackBar(context, loc.saved);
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
      await widget.profileManager.addWeaponWithAutomation(
        weapon: importData.name,
        attribute: '',
        reach: importData.reach,
        bonus: '',
        damage: importData.damage,
        damagetype: importData.damageType,
        description: importData.description,
        attunement: importData.attunement,
        weight: importData.weight,
        value: importData.value,
        properties: joinDndProperties(importData.properties),
        automation: normalizeRollAutomationJson(item.automation),
      );
    }
    await _fetchWeapons();
    if (!mounted) return;
    final noun = selected.length == 1 ? loc.weapon : loc.weapons;
    showDndSnackBar(context, loc.wikiImportedCount('${selected.length}', noun));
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

  void _handleWeaponMenu(Weapon weapon, _WeaponMenuAction action) {
    switch (action) {
      case _WeaponMenuAction.edit:
        _openWeaponEditor(weapon: weapon);
      case _WeaponMenuAction.delete:
        _showDeleteConfirmationDialog(weapon);
    }
  }

  Future<void> _showWeaponDetails(Weapon weapon) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    await showDndSheet<void>(
      context,
      builder: (sheetContext, isWide) {
        return DndSheetFrame(
          isWide: isWide,
          title: weapon.name,
          subtitle: loc.weaponDetails,
          iconAsset: DndIcons.weaponIcon(weapon.name),
          iconColor: p.accentOrange,
          body: _WeaponDetailBody(weapon: weapon),
          actions: [
            if (_editable)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: p.error),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _showDeleteConfirmationDialog(weapon);
                },
                child: Text(loc.delete),
              ),
            if (_editable)
              TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _openWeaponEditor(weapon: weapon);
                },
                child: Text(loc.edit),
              ),
            if (_editable)
              DndPrimaryButton(
                label: loc.rollButton,
                iconAsset: DndIcons.roll,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _rollWeapon(weapon);
                },
              )
            else ...[
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(loc.close),
              ),
              DndPrimaryButton(
                label: loc.rollButton,
                iconAsset: DndIcons.roll,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _rollWeapon(weapon);
                },
              ),
            ],
          ],
        );
      },
    );
  }

  List<Weapon> _filteredWeapons() {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return weapons;
    return weapons.where((weapon) {
      return [
        weapon.name,
        weapon.damageType ?? '',
        weapon.description ?? '',
        weapon.properties ?? '',
        weapon.attribute ?? '',
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final filtered = _filteredWeapons();

    return Scaffold(
      appBar: DndAppBar(
        title: loc.weapons,
        iconAsset: DndIcons.weaponIcon('sword'),
        leading: widget.leading,
      ),
      body: DndBackdrop(
        child: weapons.isEmpty
            ? SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: DndEmptyState(
                      iconAsset: DndIcons.weaponIcon('sword'),
                      title: loc.weapons,
                      message: loc.noWeaponsYet,
                      actionLabel: _editable ? loc.addweapon : null,
                      onAction: _editable ? _showAddOptions : null,
                    ),
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DndCollectionHeader(
                          summary:
                              '${weapons.length} ${weapons.length == 1 ? loc.weapon : loc.weapons} · ${loc.attunedCount('${weapons.where((w) => (w.attunement ?? 0) == 1).length}')}',
                          summaryIconAsset: DndIcons.weaponIcon('sword'),
                          addLabel: loc.addweapon,
                          onAdd: _editable ? _showAddOptions : null,
                        ),
                        if (weapons.length > 4) ...[
                          const SizedBox(height: 14),
                          DndCollectionSearchField(
                            controller: _searchController,
                            hintText: loc.searchWeapons,
                            clearTooltip: loc.clearSearch,
                            onChanged: (value) =>
                                setState(() => _searchQuery = value),
                            onClear: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (filtered.isEmpty)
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
                              ],
                            ),
                          )
                        else
                          LayoutBuilder(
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
                                    for (final weapon in filtered)
                                      DndEntrance(
                                        key: ValueKey(
                                          'weapon-card-${weapon.uuid ?? weapon.name}',
                                        ),
                                        travel: 6,
                                        child: SizedBox(
                                          width: cardWidth,
                                          child: _buildWeaponCard(weapon),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildWeaponCard(Weapon weapon) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final damage = (weapon.damage ?? '').trim();
    final bonus = (weapon.bonus ?? '').trim();
    final damageType = (weapon.damageType ?? '').trim();
    final reach = formatDndLength((weapon.reach ?? '').trim());
    final attribute = (weapon.attribute ?? '').trim();
    final weight = formatDndWeight(weapon.weight);
    final value = formatDndValue(weapon.value);
    final properties = parseDndProperties(weapon.properties);

    final stats = <Widget>[
      if (damage.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.damageIcon(damageType),
          label: damage,
          color: p.accentOrange,
          emphasized: true,
        ),
      if (damageType.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.damageIcon(damageType),
          label: damageType,
          color: p.accentOrange,
        ),
      if (bonus.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.d20,
          label: '${loc.attackBonus} $bonus',
        ),
      if (reach.isNotEmpty)
        DndStatChip(iconAsset: DndIcons.reach, label: reach),
      if (attribute.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.abilityIcon(attribute),
          label: attribute,
        ),
      if (weight != null)
        DndTagChip(label: '${loc.weight}: $weight', color: p.accentTeal),
      if (value != null)
        DndTagChip(label: '${loc.value}: $value', color: p.gold),
      for (final property in properties) DndTagChip(label: property),
    ];

    return DndCollectionCard(
      iconAsset: DndIcons.weaponIcon(weapon.name),
      accentColor: p.accentOrange,
      title: weapon.name,
      badges: [
        if ((weapon.attunement ?? 0) != 0)
          DndBadge(
            label: loc.attunement,
            iconAsset: DndIcons.attunement,
            color: p.accentPurple,
          ),
      ],
      stats: stats,
      onTap: () => _showWeaponDetails(weapon),
      quickAction: IconButton(
        tooltip: loc.rollQuickRoll(weapon.name),
        icon: DndIcon(DndIcons.roll, size: 19, color: p.gold),
        onPressed: () => _rollWeapon(weapon),
      ),
      menu: _editable
          ? DndOverflowMenu<_WeaponMenuAction>(
              tooltip: loc.moreActions,
              items: [
                DndMenuItem(
                  value: _WeaponMenuAction.edit,
                  label: loc.edit,
                  icon: Icons.edit_outlined,
                ),
                DndMenuItem(
                  value: _WeaponMenuAction.delete,
                  label: loc.delete,
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                ),
              ],
              onSelected: (action) => _handleWeaponMenu(weapon, action),
            )
          : null,
    );
  }
}

class _WeaponDetailBody extends StatelessWidget {
  final Weapon weapon;

  const _WeaponDetailBody({required this.weapon});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final damage = (weapon.damage ?? '').trim();
    final bonus = (weapon.bonus ?? '').trim();
    final damageType = (weapon.damageType ?? '').trim();
    final reach = formatDndLength((weapon.reach ?? '').trim());
    final attribute = (weapon.attribute ?? '').trim();
    final weight = formatDndWeight(weapon.weight);
    final value = formatDndValue(weapon.value);
    final properties = parseDndProperties(weapon.properties);
    final description = (weapon.description ?? '').trim();

    final stats = <Widget>[
      if (damage.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.damageIcon(damageType),
          label: '${loc.damage}: $damage',
          color: p.accentOrange,
          emphasized: true,
        ),
      if (damageType.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.damageIcon(damageType),
          label: '${loc.damagetype}: $damageType',
          color: p.accentOrange,
        ),
      if (bonus.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.d20,
          label: '${loc.attackBonus}: $bonus',
        ),
      if (reach.isNotEmpty)
        DndStatChip(iconAsset: DndIcons.reach, label: '${loc.reach}: $reach'),
      if (attribute.isNotEmpty)
        DndStatChip(
          iconAsset: DndIcons.abilityIcon(attribute),
          label: '${loc.attribute}: $attribute',
        ),
      if (weight != null)
        DndStatChip(
          iconAsset: DndIcons.backpack,
          label: '${loc.weight}: $weight',
          color: p.accentTeal,
        ),
      if (value != null)
        DndStatChip(iconAsset: DndIcons.loot, label: '${loc.value}: $value'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if ((weapon.attunement ?? 0) != 0) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              DndBadge(
                label: loc.attunement,
                iconAsset: DndIcons.attunement,
                color: p.accentPurple,
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (stats.isNotEmpty)
          DndSheetSection(
            title: loc.wikiDetails,
            iconAsset: DndIcons.weaponIcon(weapon.name),
            child: Wrap(spacing: 8, runSpacing: 8, children: stats),
          ),
        if (properties.isNotEmpty)
          DndSheetSection(
            title: loc.wikiProperties,
            iconAsset: DndIcons.star,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final property in properties) DndTagChip(label: property),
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
    );
  }
}

class _WeaponEditorSheet extends StatefulWidget {
  final bool isWide;
  final Weapon weapon;
  final bool isNew;
  final int attunementCount;
  final Future<void> Function(int count) onUpdateAttunementCount;
  final Future<void> Function(Weapon weapon, String rawDescription) onSubmit;

  const _WeaponEditorSheet({
    required this.isWide,
    required this.weapon,
    required this.isNew,
    required this.attunementCount,
    required this.onUpdateAttunementCount,
    required this.onSubmit,
  });

  @override
  State<_WeaponEditorSheet> createState() => _WeaponEditorSheetState();
}

class _WeaponEditorSheetState extends State<_WeaponEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _attributeController;
  late final TextEditingController _reachController;
  late final TextEditingController _bonusController;
  late final TextEditingController _damageController;
  late final TextEditingController _damageTypeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _weightController;
  late final TextEditingController _valueController;
  late List<String> _properties;
  late bool _attuned;
  late bool _originallyAttuned;
  bool _submitting = false;
  bool _initializedDescription = false;
  late final Map<TextEditingController, String> _initialTexts;
  late final List<String> _initialProperties;
  String? _nameError;
  String? _damageError;
  String? _bonusError;
  String? _weightError;
  String? _valueError;

  bool get _isDirty {
    for (final entry in _initialTexts.entries) {
      if (entry.key.text != entry.value) return true;
    }
    if (_properties.join('\u0000') != _initialProperties.join('\u0000')) {
      return true;
    }
    return _attuned != _originallyAttuned;
  }

  @override
  void initState() {
    super.initState();
    final weapon = widget.weapon;
    _nameController = TextEditingController(text: weapon.name);
    _attributeController = TextEditingController(text: weapon.attribute ?? '');
    _reachController = TextEditingController(
      text: formatDndLength(weapon.reach),
    );
    _bonusController = TextEditingController(text: weapon.bonus ?? '');
    _damageController = TextEditingController(text: weapon.damage ?? '');
    _damageTypeController = TextEditingController(
      text: weapon.damageType ?? '',
    );
    _descriptionController = TextEditingController(
      text: weapon.description ?? '',
    );
    _weightController = TextEditingController(
      text: weightInputValue(weapon.weight),
    );
    _valueController = TextEditingController(text: weapon.value ?? '');
    _properties = parseDndProperties(weapon.properties);
    _attuned = (weapon.attunement ?? 0) != 0;
    _originallyAttuned = _attuned;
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
      _attributeController: _attributeController.text,
      _reachController: _reachController.text,
      _bonusController: _bonusController.text,
      _damageController: _damageController.text,
      _damageTypeController: _damageTypeController.text,
      _descriptionController: _descriptionController.text,
      _weightController: _weightController.text,
      _valueController: _valueController.text,
    };
    _initialProperties = List.of(_properties);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _attributeController.dispose();
    _reachController.dispose();
    _bonusController.dispose();
    _damageController.dispose();
    _damageTypeController.dispose();
    _descriptionController.dispose();
    _weightController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  void _handleAttunementChanged(bool? value) {
    final isNowChecked = value == true;
    if (_attuned == isNowChecked) return;

    // Attunement is draft state until Save. Check the projected saved count
    // without persisting anything while the user is still editing.
    final delta = isNowChecked ? 1 : -1;
    final projectedCount = widget.attunementCount + delta;
    if (isNowChecked && !_originallyAttuned && projectedCount > 3) {
      final loc = AppLocalizations.of(context)!;
      final p = DndPalette.of(context);
      showDndDialog(
        context: context,
        builder: (dialogContext) => DndDialog(
          title: loc.attunementlimitReached,
          iconAsset: DndIcons.attunement,
          content: Text(
            loc.attunementLimit,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              height: 1.5,
              color: p.textSecondary,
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
      return;
    }
    setState(() => _attuned = isNowChecked);
  }

  Future<void> _save() async {
    final loc = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() => _nameError = loc.weaponNameRequired);
      return;
    }
    final damage = _damageController.text.trim();
    final bonus = _bonusController.text.trim();
    final weightText = _weightController.text.trim();
    final valueText = _valueController.text.trim();
    final damageRegex = RegExp(r'^[0-9dD+\- ]*[dD][0-9]+[0-9dD+\- ]*$');
    final bonusRegex = RegExp(r'^[+-]?[0-9]+$');
    final numeric = RegExp(r'^[0-9]+([.,][0-9]+)?$');
    final damageError = damage.isNotEmpty && !damageRegex.hasMatch(damage)
        ? loc.weaponDamageInvalid
        : null;
    final bonusError = bonus.isNotEmpty && !bonusRegex.hasMatch(bonus)
        ? loc.weaponBonusInvalid
        : null;
    final weightError = weightText.isNotEmpty && !numeric.hasMatch(weightText)
        ? loc.invalidWeight
        : null;
    final valueError = valueText.isNotEmpty && !numeric.hasMatch(valueText)
        ? loc.invalidValue
        : null;
    if (damageError != null ||
        bonusError != null ||
        weightError != null ||
        valueError != null) {
      setState(() {
        _damageError = damageError;
        _bonusError = bonusError;
        _weightError = weightError;
        _valueError = valueError;
      });
      return;
    }
    setState(() {
      _nameError = null;
      _damageError = null;
      _bonusError = null;
      _weightError = null;
      _valueError = null;
      _submitting = true;
    });
    final updated = Weapon(
      name: trimmedName,
      attribute: _attributeController.text.trim(),
      reach: canonicalLengthFromInput(_reachController.text),
      bonus: bonus,
      damage: damage,
      damageType: _damageTypeController.text.trim(),
      description: _descriptionController.text,
      attunement: _attuned ? 1 : 0,
      weight: canonicalWeightFromInput(weightText),
      value: valueText.replaceAll(',', '.'),
      properties: joinDndProperties(_properties),
      automation: widget.weapon.automation,
      uuid: widget.isNew ? null : widget.weapon.uuid,
    );
    try {
      await widget.onSubmit(updated, _descriptionController.text);
      if (_attuned != _originallyAttuned) {
        final newCount = (widget.attunementCount + (_attuned ? 1 : -1)).clamp(
          0,
          9999,
        );
        try {
          await widget.onUpdateAttunementCount(newCount);
        } catch (_) {
          if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
        }
      }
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
    final iconName = _nameController.text.trim().isEmpty
        ? widget.weapon.name
        : _nameController.text;

    return DndUnsavedGuard(
      isDirty: () => _isDirty,
      child: DndSheetFrame(
        isWide: widget.isWide,
        title: widget.isNew ? loc.addweapon : loc.editweapon,
        subtitle: widget.isNew ? null : widget.weapon.name,
        iconAsset: DndIcons.weaponIcon(iconName),
        iconColor: p.accentOrange,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DndSheetSection(
              title: loc.weapon,
              iconAsset: DndIcons.weaponIcon(iconName),
              child: DndLabeledTextField(
                key: const ValueKey('weapon-name-field'),
                label: loc.name,
                controller: _nameController,
                autofocus: widget.isNew,
                textInputAction: TextInputAction.next,
                errorText: _nameError,
              ),
            ),
            DndSheetSection(
              title: loc.attack,
              iconAsset: DndIcons.d20,
              child: DndResponsiveFieldWrap(
                minColumnWidth: 380,
                children: [
                  DndLabeledTextField(
                    key: const ValueKey('weapon-damage-field'),
                    label: loc.damage,
                    controller: _damageController,
                    hintText: loc.weaponDamageHint,
                    errorText: _damageError,
                    textInputAction: TextInputAction.next,
                  ),
                  DndLabeledTextField(
                    key: const ValueKey('weapon-damage-type-field'),
                    label: loc.damagetype,
                    controller: _damageTypeController,
                    hintText: loc.weaponDamageTypeHint,
                    textInputAction: TextInputAction.next,
                  ),
                  DndLabeledTextField(
                    key: const ValueKey('weapon-attack-bonus-field'),
                    label: loc.attackBonus,
                    controller: _bonusController,
                    hintText: '+3',
                    errorText: _bonusError,
                    textInputAction: TextInputAction.next,
                  ),
                  DndLabeledTextField(
                    key: const ValueKey('weapon-reach-field'),
                    label: loc.reach,
                    controller: _reachController,
                    hintText: loc.reachHint(
                      lengthUnitSymbol() == 'm' ? '1.5 m' : '5 ft',
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  DndLabeledTextField(
                    key: const ValueKey('weapon-attribute-field'),
                    label: loc.attribute,
                    controller: _attributeController,
                    hintText: loc.weaponAttributeHint,
                    textInputAction: TextInputAction.next,
                  ),
                ],
              ),
            ),
            DndSheetSection(
              title: loc.wikiDetails,
              iconAsset: DndIcons.star,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndResponsiveFieldWrap(
                    minColumnWidth: 380,
                    children: [
                      DndLabeledTextField(
                        key: const ValueKey('weapon-weight-field'),
                        label: '${loc.weight} (${weightUnitSymbol()})',
                        controller: _weightController,
                        hintText: weightUnitSymbol() == 'kg' ? '1.4' : '3',
                        errorText: _weightError,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                      DndLabeledTextField(
                        key: const ValueKey('weapon-value-field'),
                        label: '${loc.value} (gp)',
                        controller: _valueController,
                        hintText: '15',
                        errorText: _valueError,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    loc.wikiProperties.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DndPropertyEditor(
                    key: const ValueKey('weapon-properties-editor'),
                    value: _properties,
                    onChanged: (value) {
                      setState(() => _properties = value);
                    },
                    hintText: loc.propertiesInputHint,
                    suggestedLabel: loc.suggestedProperties,
                    removeTooltipBuilder: loc.removeProperty,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(DndRadius.sm),
                    onTap: () => _handleAttunementChanged(!_attuned),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Checkbox(
                            value: _attuned,
                            onChanged: _handleAttunementChanged,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              loc.attunement,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DndLabeledTextField(
                    key: const ValueKey('weapon-description-field'),
                    label: loc.description,
                    controller: _descriptionController,
                    maxLines: 4,
                    minLines: 3,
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

class Weapon {
  String name;
  String? attribute;
  String? reach;
  String? bonus;
  String? damage;
  String? damageType;
  String? description;
  int? attunement;
  String? weight;
  String? value;
  String? properties;
  String automation;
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
    this.weight,
    this.value,
    this.properties,
    this.automation = '',
    this.uuid,
  });
}
