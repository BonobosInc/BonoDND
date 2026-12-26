import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_weapon.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';

class ItemDetailPage extends StatelessWidget {
  final ItemData item;
  final Future<dynamic> Function(ItemData)? onEdit;
  final Future<bool> Function(String)? onDelete;

  const ItemDetailPage({
    super.key,
    required this.item,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final meta = wikiEntryMeta(item);
    final isWeapon = isWikiWeaponItem(item);
    final damageType = wikiWeaponDamageTypeName(item.dmgType);
    final weaponProperties = wikiWeaponPropertyLabels(item);
    final typeLabel = itemTypeLabel(loc, item.type).trim();

    final facts = <WikiFact>[
      if (typeLabel.isNotEmpty) WikiFact(loc.type, typeLabel),
      if (item.weight.trim().isNotEmpty)
        WikiFact(
          loc.weight,
          formatDndWeight(item.weight) ?? item.weight.trim(),
        ),
      if (item.value.trim().isNotEmpty)
        WikiFact(loc.value, '${item.value.trim()} gp'),
      if (item.magic.trim().isNotEmpty || item.detail.trim().isNotEmpty)
        WikiFact(
          loc.wikiMagicItem,
          [
            if (item.magic.trim().isNotEmpty) item.magic.trim(),
            if (item.detail.trim().isNotEmpty) item.detail.trim(),
          ].join(' · '),
        ),
      if (item.ac.trim().isNotEmpty) WikiFact(loc.ac, item.ac.trim()),
      if (item.strength.trim().isNotEmpty)
        WikiFact(loc.strength, item.strength.trim()),
      if (item.stealth.trim().isNotEmpty)
        WikiFact(loc.wikiStealth, item.stealth.trim()),
    ];

    final propertyFacts = <WikiFact>[
      if (isWeapon) ...[
        if (item.dmg1.trim().isNotEmpty) WikiFact(loc.damage, item.dmg1.trim()),
        if (item.dmg2.trim().isNotEmpty)
          WikiFact(loc.wikiVersatile, item.dmg2.trim()),
        if (damageType.isNotEmpty) WikiFact(loc.damagetype, damageType),
        if (weaponProperties.isNotEmpty)
          WikiFact(loc.wikiProperties, weaponProperties.join(', ')),
        if (item.range.trim().isNotEmpty)
          WikiFact(loc.range, item.range.trim()),
      ],
      if (item.isArmorLike) ...[
        if (item.ac.trim().isNotEmpty) WikiFact(loc.ac, item.ac.trim()),
        if (item.strength.trim().isNotEmpty)
          WikiFact(loc.strength, item.strength.trim()),
        if (item.stealth.trim().isNotEmpty)
          WikiFact(loc.wikiStealth, item.stealth.trim()),
      ],
    ];

    return WikiDetailScaffold(
      entry: item,
      category: WikiCategory.items,
      appBar: DndAppBar(
        title: item.name,
        iconAsset: isWeapon ? DndIcons.weaponIcon(item.name) : DndIcons.loot,
        actions: [
          if (onEdit != null)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: loc.edit,
              onPressed: () => runWikiEdit(context, onEdit, item),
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
                  await runWikiDelete(context, onDelete, item.name);
                }
              },
            ),
        ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      badges: [
        if (typeLabel.isNotEmpty) WikiHeroBadge(typeLabel),
        if (item.isArmorLike && item.ac.trim().isNotEmpty)
          WikiHeroBadge('${loc.ac} ${item.ac.trim()}'),
        if (isWeapon && item.dmg1.trim().isNotEmpty)
          WikiHeroBadge(item.dmg1.trim()),
      ],
      facts: facts,
      stripTrailingSource: meta != null,
      sections: [
        if (propertyFacts.isNotEmpty)
          WikiSectionData(
            id: 'properties',
            title: loc.wikiProperties,
            icon: Icons.tune_rounded,
            child: WikiInfoPanel(
              child: WikiFactGrid(facts: propertyFacts, minItemWidth: 180),
            ),
          ),
        WikiSectionData(
          id: 'description',
          title: loc.description,
          icon: Icons.notes_rounded,
          child: WikiFormattedDescription(
            item.text.trim(),
            stripTrailingSource: meta != null,
          ),
        ),
      ],
    );
  }
}
