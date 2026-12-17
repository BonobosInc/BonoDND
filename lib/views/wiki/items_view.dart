import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_weapon.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class ItemDetailPage extends StatelessWidget {
  final ItemData item;
  final Function(ItemData)? onEdit;
  final Function(String)? onDelete;

  const ItemDetailPage({
    super.key,
    required this.item,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    // Helper to get localized type name
    String getTypeName(String typeCode) {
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

    final isWeapon = isWikiWeaponItem(item);
    final damageType = wikiWeaponDamageTypeName(item.dmgType);
    final weaponProperties = wikiWeaponPropertyLabels(item);

    return Scaffold(
      appBar: DndAppBar(
        title: item.name,
        iconAsset: isWeapon ? DndIcons.weaponIcon(item.name) : DndIcons.loot,
        actions: [
          if (onEdit != null)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: loc.edit,
              onPressed: () async {
                onEdit!(item);
                // Don't pop - let the navigation happen naturally
                // The edit page will be pushed on top of this detail page
              },
            ),
          if (onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: loc.delete,
              onPressed: () async {
                final confirm = await showDndConfirmDialog(
                  context,
                  title: loc.delete,
                  message: '${loc.delete} ${item.name}?',
                  confirmLabel: loc.delete,
                  cancelLabel: loc.cancel,
                  iconAsset: DndIcons.close,
                  destructive: true,
                );
                if (confirm == true && context.mounted) {
                  onDelete!(item.name);
                  Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WikiDetailHeader(),
            _buildInfoRow(loc, '${loc.type}:', getTypeName(item.type)),
            _buildInfoRow(loc, '${loc.weight}:', item.weight),
            _buildInfoRow(loc, '${loc.value}:', '${item.value} gp'),
            if (isWeapon) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (item.dmg1.trim().isNotEmpty)
                    _weaponStatChip(
                      context,
                      '${loc.damage}: ${item.dmg1.trim()}',
                    ),
                  if (item.dmg2.trim().isNotEmpty)
                    _weaponStatChip(
                      context,
                      '${loc.wikiVersatile}: ${item.dmg2.trim()}',
                    ),
                  if (damageType.isNotEmpty)
                    _weaponStatChip(context, '${loc.damagetype}: $damageType'),
                  if (weaponProperties.isNotEmpty)
                    _weaponStatChip(
                      context,
                      '${loc.wikiProperties}: ${weaponProperties.join(', ')}',
                    ),
                  if (item.range.trim().isNotEmpty)
                    _weaponStatChip(
                      context,
                      '${loc.range}: ${item.range.trim()}',
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            Text(
              '${loc.description}:',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            WikiLinkedText(
              item.text.trim().isEmpty ? loc.nodescription : item.text,
            ),
          ],
        ),
      ),
    );
  }

  Widget _weaponStatChip(BuildContext context, String label) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: p.textPrimary,
        ),
      ),
    );
  }

  Widget _buildInfoRow(AppLocalizations loc, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
