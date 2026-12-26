import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/configs/units.dart';

import 'package:dnd/widgets/dnd_unsaved_guard.dart';

class AddItemPage extends StatefulWidget {
  final Future<void> Function(ItemData) onSave;
  final ItemData? existingItem;

  const AddItemPage({super.key, required this.onSave, this.existingItem});

  @override
  AddItemPageState createState() => AddItemPageState();
}

class AddItemPageState extends State<AddItemPage> {
  // Type code to full name mapping
  static const Map<String, String> typeNames = {
    r'$': 'Currency',
    'A': 'Ammunition',
    'LA': 'Light Armor',
    'MA': 'Medium Armor',
    'HA': 'Heavy Armor',
    'M': 'Melee Weapon',
    'P': 'Potion',
    'R': 'Ranged Weapon',
    'RD': 'Rod',
    'RG': 'Ring',
    'SC': 'Scroll',
    'S': 'Shield',
    'W': 'Wondrous Item',
    'G': 'Adventuring Gear',
    'T': 'Tools',
    'AF': 'Artisan Focus',
    'TG': 'Trade Goods',
  };

  final _nameController = TextEditingController();
  String? _selectedTypeCode;
  final _weightController = TextEditingController();
  final _valueController = TextEditingController();
  final _textController = TextEditingController();

  String _initialWeightText = '';

  @override
  void initState() {
    super.initState();
    if (widget.existingItem != null) {
      _loadExistingItem();
    }
    _initialWeightText = _weightController.text;
  }

  void _loadExistingItem() {
    final item = widget.existingItem!;
    _nameController.text = item.name;
    _selectedTypeCode = item.type.isNotEmpty ? item.type : null;
    _weightController.text = weightInputValue(item.weight);
    _valueController.text = item.value;
    _textController.text = item.text;
  }

  bool get _isDirty {
    final e = widget.existingItem;
    return _nameController.text != (e?.name ?? '') ||
        _weightController.text != _initialWeightText ||
        _valueController.text != (e?.value ?? '') ||
        _textController.text != (e?.text ?? '') ||
        _selectedTypeCode !=
            (e == null ? null : (e.type.isNotEmpty ? e.type : null));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _valueController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _saveItem() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.itemNameRequired)),
      );
      return;
    }

    final existing = widget.existingItem;
    final item = ItemData(
      name: _nameController.text.trim(),
      type: _selectedTypeCode ?? '',
      weight: canonicalWeightFromInput(_weightController.text),
      value: _valueController.text.trim(),
      text: _textController.text.trim(),
      magic: existing?.magic ?? '',
      detail: existing?.detail ?? '',
      dmg1: existing?.dmg1 ?? '',
      dmg2: existing?.dmg2 ?? '',
      dmgType: existing?.dmgType ?? '',
      property: existing?.property ?? '',
      range: existing?.range ?? '',
      ac: existing?.ac ?? '',
      strength: existing?.strength ?? '',
      stealth: existing?.stealth ?? '',
      automation: existing?.automation ?? '',
    );

    await widget.onSave(item);

    if (mounted) {
      Navigator.pop(context, item);
    }
  }

  String _getLocalizedTypeName(AppLocalizations loc, String typeCode) {
    switch (typeCode) {
      case r'$':
        return loc.itemTypeCurrency;
      case 'A':
        return loc.itemTypeAmmunition;
      case 'LA':
        return loc.itemTypeLightArmor;
      case 'MA':
        return loc.itemTypeMediumArmor;
      case 'HA':
        return loc.itemTypeHeavyArmor;
      case 'M':
        return loc.itemTypeMeleeWeapon;
      case 'P':
        return loc.itemTypePotion;
      case 'R':
        return loc.itemTypeRangedWeapon;
      case 'RD':
        return loc.itemTypeRod;
      case 'RG':
        return loc.itemTypeRing;
      case 'SC':
        return loc.itemTypeScroll;
      case 'S':
        return loc.itemTypeShield;
      case 'W':
        return loc.itemTypeWondrousItem;
      case 'G':
        return loc.itemTypeAdventuringGear;
      case 'T':
        return loc.itemTypeTools;
      case 'AF':
        return loc.itemTypeArtisanFocus;
      case 'TG':
        return loc.itemTypeTradeGoods;
      default:
        return typeCode;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isEditing = widget.existingItem != null;

    return DndUnsavedGuard(
      isDirty: () => _isDirty,
      child: Scaffold(
        appBar: DndAppBar(
          title: isEditing ? loc.edititem : loc.additem,
          iconAsset: DndIcons.loot,
          actions: [
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveItem,
              tooltip: loc.save,
            ),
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
                        loc.itemdetails,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textColorLight,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: '${loc.name} *',
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DndDropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        value: _selectedTypeCode,
                        decoration: InputDecoration(
                          labelText: loc.type,
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                        ),
                        items: typeNames.entries.map((entry) {
                          return DropdownMenuItem<String>(
                            value: entry.key,
                            child: Text(_getLocalizedTypeName(loc, entry.key)),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedTypeCode = value;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _weightController,
                              decoration: InputDecoration(
                                labelText:
                                    '${loc.weight} (${weightUnitSymbol()})',
                                border: const OutlineInputBorder(),
                                filled: true,
                                fillColor: AppColors.primaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _valueController,
                              decoration: InputDecoration(
                                labelText: '${loc.value} (gp)',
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
                        controller: _textController,
                        decoration: InputDecoration(
                          labelText: loc.description,
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: AppColors.primaryColor,
                          alignLabelWithHint: true,
                        ),
                        maxLines: 10,
                        minLines: 5,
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
