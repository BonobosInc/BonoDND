import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_data.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class BackgroundDetailPage extends StatefulWidget {
  final BackgroundData backgroundData;
  final bool importFeat;
  final Function(BackgroundData)? onEdit;
  final Function(String)? onDelete;

  const BackgroundDetailPage({
    super.key,
    required this.backgroundData,
    this.importFeat = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  BackgroundDetailPageState createState() => BackgroundDetailPageState();
}

class BackgroundDetailPageState extends State<BackgroundDetailPage> {
  final Set<FeatureData> selectedFeatures = {};

  List<WikiFact> _facts(AppLocalizations loc) {
    final bg = widget.backgroundData;
    final mechanics = CreatorMechanics.forBackground(bg);
    final facts = <WikiFact>[];
    final ability = formatWikiAbilityRules(mechanics.ability);
    if (ability.isNotEmpty) {
      facts.add(WikiFact(loc.abilityscoreincrease, ability));
    }
    final grouped = groupWikiProficiencyGrants(mechanics.proficiencyGrants);
    if (grouped.isNotEmpty) {
      for (final entry in grouped.entries) {
        facts.add(
          WikiFact(
            wikiProficiencyLabel(loc, entry.key),
            entry.value.join(' · '),
          ),
        );
      }
    } else if (bg.proficiency.trim().isNotEmpty) {
      facts.add(WikiFact(loc.skills, bg.proficiency.trim()));
    }
    final originFeats = mechanics.originFeats
        .map((feat) => feat.displayName.trim())
        .where((name) => name.isNotEmpty)
        .toList();
    if (originFeats.isNotEmpty) {
      facts.add(WikiFact(loc.feats, originFeats.join(', ')));
    }
    final equipment = formatWikiEquipmentGroups(mechanics.equipmentGroups);
    if (equipment.isNotEmpty) {
      facts.add(WikiFact(loc.equipment, equipment.join('\n')));
    }
    return facts;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final bg = widget.backgroundData;
    final meta = wikiEntryMeta(bg);
    final descriptionTraits = bg.traits
        .where((trait) => trait.name.trim().toLowerCase() == 'description')
        .toList();
    final featureTraits = bg.traits
        .where((trait) => trait.name.trim().toLowerCase() != 'description')
        .toList();

    return WikiDetailScaffold(
      entry: bg,
      category: WikiCategory.backgrounds,
      appBar: DndAppBar(
        title: bg.name,
        iconAsset: DndIcons.book,
        actions: widget.importFeat
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: loc.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(selectedFeatures.toList());
                  },
                ),
              ]
            : (widget.onEdit == null && widget.onDelete == null)
            ? const []
            : [
                if (widget.onEdit != null)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: loc.edit,
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onEdit!(bg);
                    },
                  ),
                if (widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: loc.delete,
                    onPressed: () async {
                      final confirmed = await showDndConfirmDialog(
                        context,
                        title: loc.confirmdelete,
                        message: '${loc.delete} "${bg.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true) {
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        widget.onDelete!(bg.name);
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      facts: _facts(loc),
      stripTrailingSource: meta != null,
      sections: [
        if (descriptionTraits.isNotEmpty)
          WikiSectionData(
            id: 'description',
            title: loc.description,
            icon: Icons.notes_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < descriptionTraits.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  WikiFormattedDescription(
                    descriptionTraits[i].description,
                    stripTrailingSource: meta != null,
                  ),
                ],
              ],
            ),
          ),
        if (featureTraits.isNotEmpty)
          WikiSectionData(
            id: 'features',
            title: loc.wikiFeatures,
            icon: Icons.auto_awesome_rounded,
            child: WikiListPanel(
              children: [
                for (final feature in featureTraits)
                  WikiListRow(
                    title: feature.name,
                    subtitle: feature.description,
                    leading: widget.importFeat
                        ? Checkbox(
                            value: selectedFeatures.contains(feature),
                            onChanged: (isSelected) {
                              onFeatureSelected(feature, isSelected ?? false);
                            },
                          )
                        : null,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => wrapWithWikiDetailScope(
                            this.context,
                            FeatureDetailPage(
                              featureData: feature,
                              importFeat: widget.importFeat,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }

  void onFeatureSelected(FeatureData feat, bool isSelected) {
    final loc = AppLocalizations.of(context)!;
    setState(() {
      if (isSelected) {
        feat.type = loc.background;
        selectedFeatures.add(feat);
      } else {
        selectedFeatures.remove(feat);
      }
    });
  }
}

class FeatureDetailPage extends StatelessWidget {
  final FeatureData featureData;
  final bool importFeat;

  const FeatureDetailPage({
    super.key,
    required this.featureData,
    this.importFeat = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final scope = WikiDetailScope.maybeOf(context);
    final parentName = scope == null ? '' : wikiEntryName(scope.entry);
    final parentContext = parentName.trim().isEmpty
        ? null
        : '$parentName · ${loc.background} · ${loc.feature}';
    final stripSource = scope != null && wikiEntryMeta(scope.entry) != null;
    return WikiDetailScaffold(
      appBar: DndAppBar(title: featureData.name, iconAsset: DndIcons.star),
      categoryLabel: loc.feature,
      parentContext: parentContext,
      showRelated: false,
      stripTrailingSource: stripSource,
      sections: [
        WikiSectionData(
          id: 'description',
          title: loc.description,
          icon: Icons.notes_rounded,
          child: WikiFormattedDescription(
            featureData.description,
            stripTrailingSource: stripSource,
          ),
        ),
      ],
      floatingActionButton: importFeat
          ? FloatingActionButton(
              onPressed: () async {
                final newFeature = await _showAddFeatureDialog(
                  context,
                  featureData,
                );
                if (newFeature != null && context.mounted) {
                  newFeature.type = loc.background;
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  Navigator.of(context).pop(newFeature);
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Future<FeatureData?> _showAddFeatureDialog(
    BuildContext context,
    FeatureData featureData,
  ) async {
    return showDndDialog<FeatureData?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Feature hinzufügen'),
          content: Text('Feature ${featureData.name} erfolgreich hinzugefügt!'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(featureData);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}
