import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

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
  }

  Future<void> _fetchAttunementCount() async {
    List<Map<String, dynamic>> stats = await widget.profileManager.getStats();

    setState(() {
      attunementCount = stats.first[Defines.statAttunmentCount] ?? 0;
    });
  }

  Future<void> _fetchItemTypes() async {
    List<Map<String, dynamic>> types = await widget.profileManager
        .getItemTypes();
    setState(() {
      itemTypes = types;
    });
  }

  void _updateAttunementCount(int newCount) {
    widget.profileManager
        .updateStats(field: Defines.statAttunmentCount, value: newCount)
        .then((_) {
          _fetchAttunementCount();
        });
  }

  Future<void> _loadCharacterData() async {
    List<Map<String, dynamic>> result = await widget.profileManager
        .getBagItems();

    if (result.isNotEmpty) {
      Map<String, dynamic> characterData = result.first;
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
  }

  void _onFieldChanged(String field, String value) {
    final int? intValue = int.tryParse(value);
    if (intValue != null) {
      _saveController.save(
        () => widget.profileManager.updateBag(field: field, value: intValue),
      );
    }
  }

  @override
  void dispose() {
    platinController.dispose();
    goldController.dispose();
    electrumController.dispose();
    silverController.dispose();
    copperController.dispose();
    _itemSearchController.dispose();
    _saveController.dispose();
    super.dispose();
  }

  Future<void> _fetchItems() async {
    List<Map<String, dynamic>> fetchedItems = await widget.profileManager
        .getItems();

    setState(() {
      items.clear();
      for (var item in fetchedItems) {
        items.add(
          Item(
            name: item['itemname'],
            description: item['description'] ?? '',
            uuid: item['ID'],
            type: item['type'] ?? 'Sonstige',
            amount: item['amount'] ?? 1,
            attunement: item['attunement'] ?? 0,
          ),
        );
      }
      items.sort((a, b) => a.uuid.toString().compareTo(b.uuid.toString()));
    });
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
        actions: [
          if (_editable) ...[
            IconButton(
              icon: DndIcon(DndIcons.tool, size: 21, color: p.gold),
              onPressed: _showManageTypesDialog,
              tooltip: loc.manageItemTypes,
            ),
            PopupMenuButton<String>(
              tooltip: loc.additem,
              icon: Icon(Icons.add_rounded, color: p.gold),
              onSelected: (value) {
                if (value == 'new') {
                  _showAddItemDialog();
                } else if (value == 'wiki') {
                  _importItemsFromWiki();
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
                          loc.wikiNewItem,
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
                            loc.wikiImportItemsFromWiki,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DndSectionHeader(
                    title: loc.currency,
                    iconAsset: DndIcons.trade,
                  ),
                  const SizedBox(height: 12),
                  DndCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_editable)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: DndAutoSaveIndicator(
                                controller: _saveController,
                              ),
                            ),
                          ),
                        LayoutBuilder(
                          builder: (context, c) {
                            final cols = c.maxWidth >= 640
                                ? 5
                                : (c.maxWidth >= 330 ? 3 : 2);
                            const spacing = 10.0;
                            final w =
                                (c.maxWidth - spacing * (cols - 1)) / cols;
                            return Wrap(
                              spacing: spacing,
                              runSpacing: 12,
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
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  DndSectionHeader(
                    title: loc.itemsList,
                    iconAsset: DndIcons.loot,
                  ),
                  const SizedBox(height: 12),
                  if (items.isNotEmpty) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: TextField(
                        controller: _itemSearchController,
                        onChanged: (value) =>
                            setState(() => _itemQuery = value),
                        decoration: InputDecoration(
                          hintText: loc.searchItems,
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(13),
                            child: DndIcon(
                              DndIcons.search,
                              size: 18,
                              color: p.textMuted,
                            ),
                          ),
                          suffixIcon: _itemQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: loc.clearSearch,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: p.textSecondary,
                                  ),
                                  onPressed: () {
                                    _itemSearchController.clear();
                                    setState(() => _itemQuery = '');
                                  },
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (items.isEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: DndCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            DndIconBadge(
                              asset: DndIcons.backpack,
                              size: 54,
                              iconSize: 28,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              loc.noItemsYet,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.5,
                                height: 1.45,
                                color: p.textSecondary,
                              ),
                            ),
                            if (_editable) ...[
                              const SizedBox(height: 14),
                              DndPrimaryButton(
                                label: loc.additem,
                                iconAsset: DndIcons.pack,
                                onPressed: () =>
                                    _showItemAddOptionsSheet(context),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  else
                    _buildItemsTiles(loc),
                ],
              ),
            ),
          ),
        ),
      ),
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
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cinzel',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            isDense: true,
            hintText: '0',
          ),
          onChanged: (value) => _onFieldChanged(field, value),
        ),
      ],
    );
  }

  void _showManageTypesDialog() {
    final loc = AppLocalizations.of(context)!;
    TextEditingController newTypeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              title: Text(loc.manageItemTypes),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: newTypeController,
                            decoration: InputDecoration(
                              labelText: loc.newTypeName,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        IconButton(
                          icon: Icon(Icons.add, color: AppColors.accentYellow),
                          onPressed: () {
                            if (newTypeController.text.isNotEmpty) {
                              widget.profileManager
                                  .addItemType(typeName: newTypeController.text)
                                  .then((_) {
                                    _fetchItemTypes().then((_) {
                                      setState(() {
                                        newTypeController.clear();
                                      });
                                    });
                                  });
                            }
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: itemTypes.length,
                        itemBuilder: (context, index) {
                          final type = itemTypes[index];
                          final isDefault = type['is_default'] == 1;
                          return ListTile(
                            title: Text(
                              type['type_name'],
                              style: TextStyle(
                                color: isDefault
                                    ? AppColors.textColorLight
                                    : AppColors.textColorDark,
                              ),
                            ),
                            trailing: isDefault
                                ? Text(
                                    loc.defaultType,
                                    style: TextStyle(
                                      color: AppColors.textColorLight,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  )
                                : IconButton(
                                    icon: Icon(
                                      Icons.delete,
                                      color: AppColors.textColorDark,
                                    ),
                                    onPressed: () {
                                      widget.profileManager
                                          .removeItemType(type['ID'])
                                          .then((_) {
                                            _fetchItemTypes().then((_) {
                                              setState(() {});
                                            });
                                          });
                                    },
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _fetchItemTypes();
                  },
                  child: Text(loc.ok),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showItemAddOptionsSheet(BuildContext context) async {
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
                  loc.additem,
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
                  label: loc.wikiNewItem,
                  value: 'new',
                ),
                if (widget.wikiParser != null) ...[
                  const SizedBox(height: 4),
                  option(
                    icon: Icons.menu_book_rounded,
                    label: loc.wikiImportItemsFromWiki,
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
      _showAddItemDialog();
    } else if (choice == 'wiki') {
      await _importItemsFromWiki();
    }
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
      confirmLabel: (count, l) =>
          l.wikiImportCount('$count', count == 1 ? l.item : l.items),
    );

    if (selectedItems != null && selectedItems.isNotEmpty && mounted) {
      for (var wikiItem in selectedItems) {
        await widget.profileManager.addItem(
          itemname: wikiItem.name,
          description: wikiItem.text,
          type: 'Sonstige',
          amount: 1,
          attunement: 0,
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

  void _showAddItemDialog() {
    var newItem = true;
    _showItemDialog(
      Item(
        name: '',
        description: '',
        type: 'Sonstige',
        amount: 1,
        attunement: 0,
      ),
      newItem,
    );
  }

  void _showItemDetails(Item item) {
    var newItem = false;
    _showItemDialog(item, newItem);
  }

  void _showItemDialog(Item item, bool newItem) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController nameController = TextEditingController(
      text: item.name,
    );
    final TextEditingController descriptionController = TextEditingController(
      text: item.description,
    );
    final TextEditingController attunementController = TextEditingController(
      text: item.attunement?.toString(),
    );

    String? selectedType = item.type;
    int editedAmount = item.amount ?? 1;

    showDialog(
      context: context,
      builder: (dialogContext) {
        String? nameError;
        bool isSaving = false;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            Future<void> save() async {
              final trimmedName = nameController.text.trim();
              if (trimmedName.isEmpty) {
                setDialogState(() => nameError = loc.itemNameRequired);
                return;
              }
              setDialogState(() {
                nameError = null;
                isSaving = true;
              });

              final updated = Item(
                name: trimmedName,
                description: descriptionController.text,
                type: selectedType,
                amount: editedAmount,
                attunement:
                    attunementController.text.isNotEmpty &&
                        attunementController.text != '0'
                    ? int.tryParse(attunementController.text) ?? 0
                    : 0,
                uuid: newItem ? null : item.uuid,
              );
              try {
                if (newItem) {
                  await _addItem(updated, descriptionController.text, loc);
                } else {
                  await _updateItem(updated, descriptionController.text, loc);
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
              title: newItem ? loc.additem : loc.edititem,
              subtitle: newItem ? null : item.name,
              iconAsset: _itemIcon(item),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    autofocus: newItem,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (nameError != null) {
                        setDialogState(() => nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: loc.name,
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildDescriptionTextField(descriptionController, loc),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    dropdownColor: DndPalette.of(context).cardElevated,
                    // ignore: deprecated_member_use
                    value: selectedType,
                    items: itemTypes.map((type) {
                      final typeName = type['type_name'] as String;
                      return DropdownMenuItem(
                        value: typeName,
                        child: Text(_displayCategoryName(typeName, loc)),
                      );
                    }).toList(),
                    decoration: InputDecoration(labelText: loc.type),
                    onChanged: (value) {
                      setDialogState(() {
                        selectedType = value;
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildCheckbox(
                    loc.attunement,
                    attunementController.text.isNotEmpty &&
                        attunementController.text != '0',
                    (value) {
                      setDialogState(() {
                        final wasChecked = attunementController.text == '1';
                        final isNowChecked = value == true;

                        if (!wasChecked &&
                            isNowChecked &&
                            attunementCount >= 3) {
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
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${loc.amount}:',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: DndPalette.of(context).textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_rounded),
                            onPressed: () {
                              setDialogState(() {
                                if (editedAmount > 1) editedAmount--;
                              });
                            },
                          ),
                          SizedBox(
                            width: 32,
                            child: Text(
                              '$editedAmount',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Cinzel',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: DndPalette.of(context).textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_rounded),
                            onPressed: () {
                              setDialogState(() {
                                editedAmount++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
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

  Future<void> _updateItem(
    Item item,
    String description,
    AppLocalizations loc,
  ) async {
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    await widget.profileManager.updateItem(
      itemname: item.name,
      description: finalDescription,
      type: item.type,
      uuid: item.uuid,
      amount: item.amount,
      attunement: item.attunement,
    );
    await _fetchItems();
  }

  Future<void> _addItem(
    Item item,
    String description,
    AppLocalizations loc,
  ) async {
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    await widget.profileManager.addItem(
      itemname: item.name,
      description: finalDescription,
      type: item.type,
      amount: item.amount,
      attunement: item.attunement,
    );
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

  Widget _buildDescriptionTextField(
    TextEditingController controller,
    AppLocalizations loc,
  ) {
    return TextField(
      controller: controller,
      maxLines: 8,
      decoration: InputDecoration(
        labelText: loc.description,
        border: OutlineInputBorder(),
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

  String _categoryIcon(String category) {
    final key = category.toLowerCase();
    if (key.contains('waffe') || key.contains('weapon')) return DndIcons.weapon;
    if (key.contains('rüst') ||
        key.contains('armor') ||
        key.contains('ausrüstung') ||
        key.contains('schild') ||
        key.contains('shield')) {
      return DndIcons.armor;
    }
    if (key.contains('trank') || key.contains('potion')) return DndIcons.potion;
    if (key.contains('zauber') || key.contains('spell')) {
      return DndIcons.spellbook;
    }
    return DndIcons.loot;
  }

  String _itemIcon(Item item) {
    final t = (item.type ?? '').toLowerCase();
    if (t.contains('waffe') || t.contains('weapon')) return DndIcons.weapon;
    if (t.contains('rüst') ||
        t.contains('armor') ||
        t.contains('schild') ||
        t.contains('shield')) {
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

  Widget _buildItemsTiles(AppLocalizations loc) {
    items.sort((a, b) => a.uuid.toString().compareTo(b.uuid.toString()));
    final query = _itemQuery.trim().toLowerCase();
    final filteredItems = query.isEmpty
        ? items
        : items
              .where((item) => item.name.toLowerCase().contains(query))
              .toList();

    Map<String, List<Item>> groupedItems = {};
    for (var type in itemTypes) {
      final typeName = type['type_name'] as String;
      groupedItems[typeName] = [];
    }
    for (var item in filteredItems) {
      final itemType = item.type ?? 'Sonstige';
      if (groupedItems.containsKey(itemType)) {
        groupedItems[itemType]!.add(item);
      } else if (groupedItems.containsKey('Sonstige')) {
        groupedItems['Sonstige']!.add(item);
      }
    }

    var nonEmptyCategories = groupedItems.entries
        .where((entry) => entry.value.isNotEmpty)
        .toList();
    final p = DndPalette.of(context);
    if (nonEmptyCategories.isEmpty) {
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

    return Column(
      children: [
        for (final entry in nonEmptyCategories)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DndCard(
              padding: EdgeInsets.zero,
              accentColor: p.gold,
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: true,
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  childrenPadding: const EdgeInsets.only(bottom: 6),
                  leading: DndIconBadge(
                    asset: _categoryIcon(entry.key),
                    size: 34,
                    iconSize: 18,
                  ),
                  title: Text(
                    _displayCategoryName(entry.key, loc),
                    style: TextStyle(
                      fontFamily: 'Cinzel',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${entry.value.length}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      color: p.textSecondary,
                    ),
                  ),
                  children: [
                    for (int i = 0; i < entry.value.length; i++) ...[
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                        leading: DndIcon(
                          _itemIcon(entry.value[i]),
                          size: 20,
                          color: p.gold,
                        ),
                        title: Text(
                          entry.value[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: (entry.value[i].amount ?? 1) > 1
                            ? Text('x${entry.value[i].amount}')
                            : null,
                        trailing: _editable
                            ? IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: p.textSecondary,
                                  size: 19,
                                ),
                                tooltip: loc.delete,
                                onPressed: () => _showDeleteConfirmationDialog(
                                  entry.value[i],
                                ),
                              )
                            : null,
                        onTap: () => _editable
                            ? _showItemDetails(entry.value[i])
                            : _showItemDetailsReadOnly(entry.value[i]),
                      ),
                      if (i != entry.value.length - 1)
                        Divider(height: 1, indent: 48, color: p.divider),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _showItemDetailsReadOnly(Item item) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    showDialog(
      context: context,
      builder: (context) => DndDialog(
        title: item.name,
        subtitle: item.type,
        iconAsset: _itemIcon(item),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if ((item.amount ?? 1) != 1 || (item.attunement ?? 0) != 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if ((item.amount ?? 1) != 1)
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
              ),
            Text(
              item.description.isNotEmpty
                  ? item.description
                  : loc.nodescription,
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
      _deleteItem(item.uuid!);
    }
  }
}

class Item {
  String name;
  String description;
  Object? uuid;
  String? type;
  int? amount;
  int? attunement;

  Item({
    required this.name,
    required this.description,
    this.uuid,
    required this.type,
    required this.amount,
    this.attunement,
  });
}
