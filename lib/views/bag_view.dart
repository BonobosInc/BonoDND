import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/units.dart' hide formatDndWeight;
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_collection_components.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_unsaved_guard.dart';

const String _allItemTypesFilter = '\u0000all';

enum _ItemMenuAction { edit, delete }

class BagPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser? wikiParser;
  final Widget? leading;

  const BagPage({
    super.key,
    required this.profileManager,
    this.wikiParser,
    this.leading,
  });

  @override
  BagPageState createState() => BagPageState();
}

class BagPageState extends State<BagPage> {
  bool get _editable => !widget.profileManager.isReadOnly;

  final TextEditingController platinController = TextEditingController();
  final TextEditingController goldController = TextEditingController();
  final TextEditingController electrumController = TextEditingController();
  final TextEditingController silverController = TextEditingController();
  final TextEditingController copperController = TextEditingController();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _itemSearchController = TextEditingController();
  final DndSaveController _saveController = DndSaveController();
  String _itemQuery = '';
  String _typeFilter = _allItemTypesFilter;

  final List<Item> items = [];
  List<Map<String, dynamic>> itemTypes = [];

  int attunementCount = 0;

  @override
  void initState() {
    super.initState();
    _loadCharacterData();
    _fetchItems();
    _fetchAttunementCount();
    _fetchItemTypes();
    appUnits.addListener(_handleUnitsChanged);
  }

  void _handleUnitsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _fetchAttunementCount() async {
    final stats = await widget.profileManager.getStats();
    if (!mounted || stats.isEmpty) return;
    setState(() {
      attunementCount = stats.first[Defines.statAttunmentCount] ?? 0;
    });
  }

  Future<void> _fetchItemTypes() async {
    final types = await widget.profileManager.getItemTypes();
    if (!mounted) return;
    setState(() {
      itemTypes = types;
    });
  }

  Future<void> _updateAttunementCount(int newCount) async {
    await widget.profileManager.updateStats(
      field: Defines.statAttunmentCount,
      value: newCount,
    );
    await _fetchAttunementCount();
  }

  Future<void> _loadCharacterData() async {
    final result = await widget.profileManager.getBagItems();
    if (!mounted || result.isEmpty) return;
    final characterData = result.first;
    setState(() {
      platinController.text = (characterData[Defines.bagPlatin] ?? 0)
          .toString();
      goldController.text = (characterData[Defines.bagGold] ?? 0).toString();
      electrumController.text = (characterData[Defines.bagElectrum] ?? 0)
          .toString();
      silverController.text = (characterData[Defines.bagSilver] ?? 0)
          .toString();
      copperController.text = (characterData[Defines.bagCopper] ?? 0)
          .toString();
    });
  }

  void _onFieldChanged(String field, String value) {
    final trimmed = value.trim();
    // Treat an emptied currency field as 0 instead of silently dropping it.
    final int? intValue = trimmed.isEmpty ? 0 : int.tryParse(trimmed);
    if (intValue != null) {
      _saveController.save(
        () => widget.profileManager.updateBag(field: field, value: intValue),
      );
    }
  }

  @override
  void dispose() {
    appUnits.removeListener(_handleUnitsChanged);
    platinController.dispose();
    goldController.dispose();
    electrumController.dispose();
    silverController.dispose();
    copperController.dispose();
    _scrollController.dispose();
    _itemSearchController.dispose();
    _saveController.dispose();
    super.dispose();
  }

  Future<void> _fetchItems() async {
    final fetchedItems = await widget.profileManager.getItems();
    if (!mounted) return;
    setState(() {
      items.clear();
      for (final item in fetchedItems) {
        items.add(
          Item(
            name: (item['itemname'] ?? '').toString(),
            description: (item['description'] ?? '').toString(),
            uuid: item['ID'],
            type: (item['type'] ?? 'Sonstige').toString(),
            amount: item['amount'] ?? 1,
            attunement: item['attunement'] ?? 0,
            weight: (item[Defines.itemWeight] ?? '').toString(),
            value: (item[Defines.itemValue] ?? '').toString(),
          ),
        );
      }
      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    });
  }

  Future<void> _persistItem(Item item, {required bool isNew}) async {
    final loc = AppLocalizations.of(context)!;
    final trimmedDescription = item.description.trim();
    final finalDescription = trimmedDescription.isEmpty
        ? loc.nodescription
        : trimmedDescription;
    final weight = (item.weight ?? '').trim();
    final value = (item.value ?? '').trim();
    if (isNew) {
      await widget.profileManager.addItem(
        itemname: item.name,
        description: finalDescription,
        type: item.type,
        amount: item.amount,
        attunement: item.attunement,
        weight: weight,
        value: value,
      );
    } else {
      await widget.profileManager.updateItem(
        itemname: item.name,
        description: finalDescription,
        type: item.type,
        amount: item.amount,
        attunement: item.attunement,
        weight: weight,
        value: value,
        uuid: item.uuid,
      );
    }
    await _fetchItems();
  }

  Future<void> _deleteItem(dynamic uuid) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await widget.profileManager.removeItem(uuid);
      await _fetchItems();
      if (mounted) showDndSnackBar(context, loc.deleted);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _showDeleteConfirmationDialog(Item item) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.confirmdelete,
      message: loc.confirmItemDelete(item.name),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: _itemIcon(item),
      destructive: true,
    );
    if (confirmed) {
      await _deleteItem(item.uuid!);
    }
  }

  Future<void> _showAddOptions() async {
    final loc = AppLocalizations.of(context)!;
    await showDndAddOptionsSheet(
      context,
      title: loc.additem,
      newLabel: loc.wikiNewItem,
      importLabel: loc.wikiImportItemsFromWiki,
      onNew: () => _openItemEditor(isNew: true),
      onImport: _importItemsFromWiki,
      canImport: widget.wikiParser != null,
    );
  }

  Future<void> _openItemEditor({Item? item, bool isNew = false}) async {
    final loc = AppLocalizations.of(context)!;
    final initial =
        item ??
        Item(
          name: '',
          description: '',
          type: 'Sonstige',
          amount: 1,
          attunement: 0,
          weight: '',
          value: '',
        );
    final saved = await showDndSheet<bool>(
      context,
      dismissible: false,
      builder: (sheetContext, isWide) => _ItemEditorSheet(
        isWide: isWide,
        item: initial,
        isNew: isNew,
        itemTypes: itemTypes,
        attunementCount: attunementCount,
        onUpdateAttunementCount: _updateAttunementCount,
        onSubmit: (updated) => _persistItem(updated, isNew: isNew),
      ),
    );
    if (saved == true && mounted) {
      showDndSnackBar(context, loc.saved);
    }
  }

  Future<void> _showItemDetails(Item item) async {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final accent = _itemAccent(item);
    final typeLabel = _displayCategoryName(_effectiveItemType(item, loc), loc);
    await showDndSheet<void>(
      context,
      builder: (sheetContext, isWide) {
        final description = item.description.trim();
        final weight = formatDndWeight(item.weight);
        final value = formatDndValue(item.value);
        return DndSheetFrame(
          isWide: isWide,
          title: item.name,
          subtitle: typeLabel,
          iconAsset: _itemIcon(item),
          iconColor: accent,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DndBadge(
                    label: typeLabel,
                    iconAsset: _itemIcon(item),
                    color: accent,
                  ),
                  if ((item.amount ?? 1) > 1)
                    DndBadge(
                      label: '${loc.amount}: ${item.amount}',
                      iconAsset: DndIcons.pack,
                      color: p.accentTeal,
                    ),
                  if ((item.attunement ?? 0) != 0)
                    DndBadge(
                      label: loc.attunement,
                      iconAsset: DndIcons.attunement,
                      color: p.accentPurple,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (weight != null || value != null) ...[
                DndSheetSection(
                  title: loc.wikiDetails,
                  iconAsset: DndIcons.loot,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (weight != null)
                        DndStatChip(
                          iconAsset: DndIcons.backpack,
                          label: '${loc.weight}: $weight',
                          color: p.accentTeal,
                        ),
                      if (value != null)
                        DndStatChip(
                          iconAsset: DndIcons.loot,
                          label: '${loc.value}: $value',
                        ),
                    ],
                  ),
                ),
              ],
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
                  _showDeleteConfirmationDialog(item);
                },
                child: Text(loc.delete),
              ),
            if (_editable)
              TextButton(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _openItemEditor(item: item);
                },
                child: Text(loc.edit),
              )
            else
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(loc.close),
              ),
          ],
        );
      },
    );
  }

  Future<void> _importItemsFromWiki() async {
    final loc = AppLocalizations.of(context)!;
    if (widget.wikiParser == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.wikiNotAvailable)));
      return;
    }
    final selectedItems = await pushWikiMultiPicker<ItemData>(
      context: context,
      parser: widget.wikiParser!,
      category: WikiCategory.items,
      title: loc.wikiImportItemsTitle,
      iconAsset: DndIcons.backpack,
      confirmLabel: (count, l) =>
          l.wikiImportCount('$count', count == 1 ? l.item : l.items),
    );
    if (selectedItems != null && selectedItems.isNotEmpty && mounted) {
      for (final wikiItem in selectedItems) {
        await widget.profileManager.addItem(
          itemname: wikiItem.name,
          description: wikiItem.text,
          type: 'Sonstige',
          amount: 1,
          attunement: 0,
          weight: wikiItem.weight.trim(),
          value: wikiItem.value.trim(),
        );
      }
      await _fetchItems();
      if (mounted) {
        final noun = selectedItems.length == 1 ? loc.item : loc.items;
        showDndSnackBar(
          context,
          loc.wikiImportedCount('${selectedItems.length}', noun),
        );
      }
    }
  }

  Future<void> _showManageTypesDialog() async {
    await showDndSheet<void>(
      context,
      builder: (sheetContext, isWide) => _ItemTypesManagerSheet(
        isWide: isWide,
        profileManager: widget.profileManager,
        initialTypes: itemTypes,
        onTypesChanged: (types) {
          if (mounted) setState(() => itemTypes = types);
        },
      ),
    );
    if (mounted) await _fetchItemTypes();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return Scaffold(
      appBar: DndAppBar(
        title: loc.equipments,
        iconAsset: DndIcons.backpack,
        leading: widget.leading,
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndSectionHeader(
                    title: loc.currency,
                    iconAsset: DndIcons.trade,
                    trailing: _editable
                        ? DndAutoSaveIndicator(controller: _saveController)
                        : null,
                  ),
                  const SizedBox(height: 10),
                  DndCard(
                    padding: const EdgeInsets.all(10),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final cols = c.maxWidth >= 300
                            ? 5
                            : (c.maxWidth >= 190 ? 3 : 2);
                        const spacing = 6.0;
                        final w = (c.maxWidth - spacing * (cols - 1)) / cols;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: 8,
                          children: [
                            SizedBox(
                              width: w,
                              child: _buildIntegerTextField(
                                loc.platinum,
                                platinController,
                                Defines.bagPlatin,
                              ),
                            ),
                            SizedBox(
                              width: w,
                              child: _buildIntegerTextField(
                                loc.gold,
                                goldController,
                                Defines.bagGold,
                              ),
                            ),
                            SizedBox(
                              width: w,
                              child: _buildIntegerTextField(
                                loc.electrum,
                                electrumController,
                                Defines.bagElectrum,
                              ),
                            ),
                            SizedBox(
                              width: w,
                              child: _buildIntegerTextField(
                                loc.silver,
                                silverController,
                                Defines.bagSilver,
                              ),
                            ),
                            SizedBox(
                              width: w,
                              child: _buildIntegerTextField(
                                loc.copper,
                                copperController,
                                Defines.bagCopper,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (items.isEmpty)
                    DndEmptyState(
                      iconAsset: DndIcons.backpack,
                      title: loc.items,
                      message: loc.noItemsYet,
                      actionLabel: _editable ? loc.additem : null,
                      onAction: _editable ? _showAddOptions : null,
                      secondaryActionLabel: _editable
                          ? loc.manageItemTypes
                          : null,
                      onSecondaryAction: _editable
                          ? _showManageTypesDialog
                          : null,
                    )
                  else
                    ..._buildItemsSection(loc, p),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildItemsSection(AppLocalizations loc, DndPalette p) {
    final availableTypes = <String>[];
    for (final type in itemTypes) {
      final name = type['type_name'].toString();
      if (items.any((item) => _effectiveItemType(item, loc) == name) &&
          !availableTypes.contains(name)) {
        availableTypes.add(name);
      }
    }
    final selectedType = availableTypes.contains(_typeFilter)
        ? _typeFilter
        : _allItemTypesFilter;
    final query = _itemQuery.trim().toLowerCase();
    final visible = items.where((item) {
      final type = _effectiveItemType(item, loc);
      if (selectedType != _allItemTypesFilter && type != selectedType) {
        return false;
      }
      if (query.isEmpty) return true;
      return [
        item.name,
        item.description,
        type,
        _displayCategoryName(type, loc),
      ].any((value) => value.toLowerCase().contains(query));
    }).toList();
    final attunedCount = items
        .where((item) => (item.attunement ?? 0) != 0)
        .length;

    return [
      DndCollectionHeader(
        summary:
            '${items.length} ${items.length == 1 ? loc.item : loc.items} · ${loc.attunedCount('$attunedCount')}',
        summaryIconAsset: DndIcons.backpack,
        addLabel: loc.additem,
        addIconAsset: DndIcons.inspiration,
        onAdd: _editable ? _showAddOptions : null,
        secondaryAction: _editable
            ? IconButton(
                tooltip: loc.manageItemTypes,
                icon: DndIcon(DndIcons.tool, size: 21, color: p.gold),
                onPressed: _showManageTypesDialog,
              )
            : null,
      ),
      if (items.length > 4) ...[
        const SizedBox(height: 14),
        DndCollectionSearchField(
          controller: _itemSearchController,
          hintText: loc.searchItems,
          clearTooltip: loc.clearSearch,
          onChanged: (value) => setState(() => _itemQuery = value),
          onClear: () {
            _itemSearchController.clear();
            setState(() => _itemQuery = '');
          },
        ),
      ],
      const SizedBox(height: 12),
      DndFilterChips<String>(
        options: [
          DndFilterOption(value: _allItemTypesFilter, label: loc.allitems),
          for (final type in availableTypes)
            DndFilterOption(
              value: type,
              label: _displayCategoryName(type, loc),
            ),
        ],
        selected: selectedType,
        onSelected: (value) => setState(() => _typeFilter = value),
      ),
      const SizedBox(height: 16),
      if (visible.isEmpty)
        DndCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              DndIcon(DndIcons.search, size: 28, color: p.textMuted),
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
                  _itemSearchController.clear();
                  setState(() {
                    _itemQuery = '';
                    _typeFilter = _allItemTypesFilter;
                  });
                },
                child: Text(loc.clearFilters),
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
                  for (final item in visible)
                    DndEntrance(
                      key: ValueKey('bag-item-${item.uuid ?? item.name}'),
                      travel: 6,
                      child: SizedBox(
                        width: cardWidth,
                        child: _buildItemCard(item, loc, p),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
    ];
  }

  Widget _buildItemCard(Item item, AppLocalizations loc, DndPalette p) {
    final accent = _itemAccent(item);
    final typeLabel = _displayCategoryName(_effectiveItemType(item, loc), loc);
    final weight = formatDndWeight(item.weight);
    final value = formatDndValue(item.value);
    final description = item.description.trim();
    final cardDescription = description == loc.nodescription ? '' : description;

    return DndCollectionCard(
      iconAsset: _itemIcon(item),
      accentColor: accent,
      title: item.name,
      badges: [
        DndBadge(label: typeLabel, iconAsset: _itemIcon(item), color: accent),
        if ((item.amount ?? 1) > 1)
          DndBadge(
            label: 'x${item.amount}',
            animatedValue: item.amount ?? 1,
            animatedFormatter: (value) => 'x$value',
            pulseValue: true,
            iconAsset: DndIcons.pack,
            color: p.accentTeal,
          ),
        if ((item.attunement ?? 0) != 0)
          DndBadge(
            label: loc.attunement,
            iconAsset: DndIcons.attunement,
            color: p.accentPurple,
          ),
      ],
      stats: [
        if (weight != null)
          DndTagChip(label: '${loc.weight}: $weight', color: p.accentTeal),
        if (value != null)
          DndTagChip(label: '${loc.value}: $value', color: p.gold),
      ],
      description: cardDescription,
      onTap: () => _showItemDetails(item),
      menu: _editable
          ? DndOverflowMenu<_ItemMenuAction>(
              tooltip: loc.moreActions,
              items: [
                DndMenuItem(
                  value: _ItemMenuAction.edit,
                  label: loc.edit,
                  icon: Icons.edit_outlined,
                ),
                DndMenuItem(
                  value: _ItemMenuAction.delete,
                  label: loc.delete,
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                ),
              ],
              onSelected: (action) {
                switch (action) {
                  case _ItemMenuAction.edit:
                    _openItemEditor(item: item);
                  case _ItemMenuAction.delete:
                    _showDeleteConfirmationDialog(item);
                }
              },
            )
          : null,
    );
  }

  Widget _buildIntegerTextField(
    String label,
    TextEditingController controller,
    String field,
  ) {
    final p = DndPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cinzel',
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 2, vertical: 7),
            isDense: true,
            hintText: '0',
          ),
          onChanged: (value) => _onFieldChanged(field, value),
        ),
      ],
    );
  }

  String _effectiveItemType(Item item, AppLocalizations loc) {
    final raw = item.type ?? '';
    if (itemTypes.any((type) => type['type_name'] == raw)) return raw;
    final names = itemTypes
        .map((type) => type['type_name'].toString())
        .toList();
    if (names.contains('Sonstige')) return 'Sonstige';
    if (names.isNotEmpty) return names.first;
    return raw.isEmpty ? 'Sonstige' : raw;
  }

  String _displayCategoryName(String category, AppLocalizations loc) {
    if (category == 'Gegenstände') {
      return loc.item;
    } else if (category == 'Ausrüstung') {
      return loc.equipment;
    } else if (category == 'Sonstige') {
      return loc.other;
    }
    return category;
  }

  String _itemIcon(Item item) {
    final t = (item.type ?? '').toLowerCase();
    if (t.contains('waffe') || t.contains('weapon')) return DndIcons.weapon;
    if (t.contains('rüst') ||
        t.contains('armor') ||
        t.contains('schild') ||
        t.contains('shield') ||
        t.contains('ausrüstung')) {
      return DndIcons.armor;
    }
    if (t.contains('trank') || t.contains('potion')) return DndIcons.potion;
    if (t.contains('zauber') ||
        t.contains('spell') ||
        t.contains('scroll') ||
        t.contains('schriftrolle')) {
      return DndIcons.scroll;
    }
    if (t.contains('magisch') || t.contains('magic') || t.contains('ring')) {
      return DndIcons.ring;
    }
    return DndIcons.trinket;
  }

  Color _itemAccent(Item item) {
    final p = DndPalette.of(context);
    final icon = _itemIcon(item);
    if (icon == DndIcons.weapon) return p.accentOrange;
    if (icon == DndIcons.armor) return p.accentTeal;
    if (icon == DndIcons.potion) return p.accentPink;
    if (icon == DndIcons.scroll) return p.accentPurple;
    if (icon == DndIcons.ring) return p.accentCyan;
    return p.gold;
  }
}

class _ItemTypesManagerSheet extends StatefulWidget {
  final bool isWide;
  final CharacterDataSource profileManager;
  final List<Map<String, dynamic>> initialTypes;
  final ValueChanged<List<Map<String, dynamic>>> onTypesChanged;

  const _ItemTypesManagerSheet({
    required this.isWide,
    required this.profileManager,
    required this.initialTypes,
    required this.onTypesChanged,
  });

  @override
  State<_ItemTypesManagerSheet> createState() => _ItemTypesManagerSheetState();
}

class _ItemTypesManagerSheetState extends State<_ItemTypesManagerSheet> {
  final TextEditingController _newTypeController = TextEditingController();
  late List<Map<String, dynamic>> _types;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _types = [for (final type in widget.initialTypes) Map.of(type)];
  }

  @override
  void dispose() {
    _newTypeController.dispose();
    super.dispose();
  }

  String _displayTypeName(String category, AppLocalizations loc) {
    if (category == 'Gegenstände') return loc.item;
    if (category == 'Ausrüstung') return loc.equipment;
    if (category == 'Sonstige') return loc.other;
    return category;
  }

  Future<void> _reloadTypes() async {
    final types = await widget.profileManager.getItemTypes();
    if (!mounted) return;
    setState(() => _types = types);
    widget.onTypesChanged(types);
  }

  Future<void> _addType() async {
    final raw = _newTypeController.text.trim();
    if (raw.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.profileManager.addItemType(typeName: raw);
      _newTypeController.clear();
      await _reloadTypes();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteType(Map<String, dynamic> type) async {
    final loc = AppLocalizations.of(context)!;
    final name = type['type_name'].toString();
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.confirmdelete,
      message: loc.confirmItemDelete(name),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.tool,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.profileManager.removeItemType(type['ID']);
      await _reloadTypes();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndSheetFrame(
      isWide: widget.isWide,
      title: loc.manageItemTypes,
      iconAsset: DndIcons.tool,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DndSheetSection(
            title: loc.addType,
            iconAsset: DndIcons.inspiration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DndLabeledTextField(
                  key: const ValueKey('new-type-name-field'),
                  label: loc.newTypeName,
                  controller: _newTypeController,
                  enabled: !_busy,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addType(),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _addType,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(loc.addType),
                  ),
                ),
              ],
            ),
          ),
          DndSheetSection(
            title: loc.type,
            iconAsset: DndIcons.pack,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < _types.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final type = _types[i];
                      final isDefault = type['is_default'] == 1;
                      final name = type['type_name'].toString();
                      return DndActionTile(
                        title: _displayTypeName(name, loc),
                        subtitle: isDefault ? loc.defaultType : loc.customType,
                        iconAsset: DndIcons.pack,
                        accentColor: isDefault ? p.gold : p.accentTeal,
                        trailing: isDefault
                            ? null
                            : IconButton(
                                tooltip: loc.deleteType,
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: p.error,
                                  size: 20,
                                ),
                                onPressed: _busy
                                    ? null
                                    : () => _deleteType(type),
                              ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.close),
        ),
      ],
    );
  }
}

class _ItemEditorSheet extends StatefulWidget {
  final bool isWide;
  final Item item;
  final bool isNew;
  final List<Map<String, dynamic>> itemTypes;
  final int attunementCount;
  final Future<void> Function(int count) onUpdateAttunementCount;
  final Future<void> Function(Item item) onSubmit;

  const _ItemEditorSheet({
    required this.isWide,
    required this.item,
    required this.isNew,
    required this.itemTypes,
    required this.attunementCount,
    required this.onUpdateAttunementCount,
    required this.onSubmit,
  });

  @override
  State<_ItemEditorSheet> createState() => _ItemEditorSheetState();
}

class _ItemEditorSheetState extends State<_ItemEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _weightController;
  late final TextEditingController _valueController;
  String? _selectedType;
  late int _amount;
  late bool _attuned;
  late bool _originallyAttuned;
  bool _submitting = false;
  bool _initializedDescription = false;
  late final Map<TextEditingController, String> _initialTexts;
  late final String? _initialType;
  late final int _initialAmount;
  String? _nameError;
  String? _weightError;
  String? _valueError;

  bool get _isDirty {
    for (final entry in _initialTexts.entries) {
      if (entry.key.text != entry.value) return true;
    }
    return _selectedType != _initialType ||
        _amount != _initialAmount ||
        _attuned != _originallyAttuned;
  }

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _nameController = TextEditingController(text: item.name);
    _descriptionController = TextEditingController(text: item.description);
    _weightController = TextEditingController(
      text: weightInputValue(item.weight),
    );
    _valueController = TextEditingController(text: item.value ?? '');
    final typeNames = widget.itemTypes
        .map((type) => type['type_name'].toString())
        .toList();
    final initialType = item.type ?? '';
    if (typeNames.contains(initialType)) {
      _selectedType = initialType;
    } else if (typeNames.contains('Sonstige')) {
      _selectedType = 'Sonstige';
    } else if (typeNames.isNotEmpty) {
      _selectedType = typeNames.first;
    } else {
      _selectedType = initialType;
    }
    _amount = item.amount ?? 1;
    if (_amount < 1) _amount = 1;
    _attuned = (item.attunement ?? 0) != 0;
    _originallyAttuned = _attuned;
    _nameController.addListener(() {
      if (mounted && _nameError != null) setState(() => _nameError = null);
    });
    _weightController.addListener(() {
      if (mounted && _weightError != null) setState(() => _weightError = null);
    });
    _valueController.addListener(() {
      if (mounted && _valueError != null) setState(() => _valueError = null);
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
    // Snapshot after placeholder cleanup so focus/selection changes alone
    // never count as edits.
    _initialTexts = {
      _nameController: _nameController.text,
      _descriptionController: _descriptionController.text,
      _weightController: _weightController.text,
      _valueController: _valueController.text,
    };
    _initialType = _selectedType;
    _initialAmount = _amount;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _weightController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  String _displayCategoryName(String category, AppLocalizations loc) {
    if (category == 'Gegenstände') return loc.item;
    if (category == 'Ausrüstung') return loc.equipment;
    if (category == 'Sonstige') return loc.other;
    return category;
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
      setState(() => _nameError = loc.itemNameRequired);
      return;
    }
    final weightText = _weightController.text.trim();
    final valueText = _valueController.text.trim();
    final numeric = RegExp(r'^[0-9]+([.,][0-9]+)?$');
    final weightError = weightText.isNotEmpty && !numeric.hasMatch(weightText)
        ? loc.invalidWeight
        : null;
    final valueError = valueText.isNotEmpty && !numeric.hasMatch(valueText)
        ? loc.invalidValue
        : null;
    if (weightError != null || valueError != null) {
      setState(() {
        _weightError = weightError;
        _valueError = valueError;
      });
      return;
    }
    setState(() {
      _nameError = null;
      _weightError = null;
      _valueError = null;
      _submitting = true;
    });
    final updated = Item(
      name: trimmedName,
      description: _descriptionController.text,
      type: _selectedType ?? 'Sonstige',
      amount: _amount,
      attunement: _attuned ? 1 : 0,
      weight: canonicalWeightFromInput(weightText),
      value: valueText.replaceAll(',', '.'),
      uuid: widget.isNew ? null : widget.item.uuid,
    );
    try {
      await widget.onSubmit(updated);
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
    final typeNames = widget.itemTypes
        .map((type) => type['type_name'].toString())
        .where((name) => name.isNotEmpty)
        .toList();
    if (typeNames.isEmpty) typeNames.add('Sonstige');
    final selected = typeNames.contains(_selectedType)
        ? _selectedType!
        : typeNames.first;

    return DndUnsavedGuard(
      isDirty: () => _isDirty,
      child: DndSheetFrame(
        isWide: widget.isWide,
        title: widget.isNew ? loc.additem : loc.edititem,
        subtitle: widget.isNew ? null : widget.item.name,
        iconAsset: _itemIconForType(selected),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DndSheetSection(
              title: loc.item,
              iconAsset: _itemIconForType(selected),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndLabeledTextField(
                    key: const ValueKey('item-name-field'),
                    label: loc.name,
                    controller: _nameController,
                    autofocus: widget.isNew,
                    textInputAction: TextInputAction.next,
                    errorText: _nameError,
                  ),
                  const SizedBox(height: 12),
                  DndResponsiveFieldWrap(
                    minColumnWidth: 380,
                    children: [
                      DndLabeledDropdown<String>(
                        key: const ValueKey('item-type-field'),
                        label: loc.type,
                        value: selected,
                        items: [
                          for (final name in typeNames)
                            DropdownMenuItem<String>(
                              value: name,
                              child: Text(_displayCategoryName(name, loc)),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedType = value);
                          }
                        },
                      ),
                      _buildAmountField(loc, p),
                    ],
                  ),
                ],
              ),
            ),
            DndSheetSection(
              title: loc.wikiDetails,
              iconAsset: DndIcons.pack,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndResponsiveFieldWrap(
                    minColumnWidth: 380,
                    children: [
                      DndLabeledTextField(
                        key: const ValueKey('item-weight-field'),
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
                        key: const ValueKey('item-value-field'),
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
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(DndRadius.sm),
                    onTap: () => _handleAttunementChanged(!_attuned),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Checkbox(
                            key: const ValueKey('item-attunement-field'),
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
                  const SizedBox(height: 10),
                  DndLabeledTextField(
                    key: const ValueKey('item-description-field'),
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

  Widget _buildAmountField(AppLocalizations loc, DndPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          loc.amount.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: p.surfaceAlt.withValues(alpha: p.isDark ? 0.55 : 0.7),
            borderRadius: BorderRadius.circular(DndRadius.md),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              IconButton(
                key: const ValueKey('item-amount-decrement'),
                tooltip: loc.amount,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.remove_rounded,
                  color: _amount > 1 ? p.damage : p.textMuted,
                  size: 19,
                ),
                onPressed: _amount > 1 ? () => setState(() => _amount--) : null,
              ),
              Expanded(
                child: Text(
                  '$_amount',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('item-amount-increment'),
                tooltip: loc.amount,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.add_rounded, color: p.health, size: 19),
                onPressed: () => setState(() => _amount++),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _itemIconForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('waffe') || t.contains('weapon')) return DndIcons.weapon;
    if (t.contains('rüst') ||
        t.contains('armor') ||
        t.contains('schild') ||
        t.contains('shield') ||
        t.contains('ausrüstung')) {
      return DndIcons.armor;
    }
    if (t.contains('trank') || t.contains('potion')) {
      return DndIcons.potion;
    }
    if (t.contains('zauber') ||
        t.contains('spell') ||
        t.contains('scroll') ||
        t.contains('schriftrolle')) {
      return DndIcons.scroll;
    }
    if (t.contains('magisch') || t.contains('magic') || t.contains('ring')) {
      return DndIcons.ring;
    }
    return DndIcons.trinket;
  }
}

class Item {
  String name;
  String description;
  Object? uuid;
  String? type;
  int? amount;
  int? attunement;
  String? weight;
  String? value;

  Item({
    required this.name,
    required this.description,
    this.uuid,
    required this.type,
    required this.amount,
    this.attunement,
    this.weight = '',
    this.value = '',
  });
}
