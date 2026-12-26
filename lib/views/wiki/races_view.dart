import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_data.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

String _raceSizeLabel(String raw, AppLocalizations loc) {
  switch (raw.trim().toUpperCase()) {
    case 'T':
      return loc.sizeTiny;
    case 'S':
      return loc.sizeSmall;
    case 'M':
      return loc.sizeMedium;
    case 'L':
      return loc.sizeLarge;
    case 'H':
      return loc.sizeHuge;
    case 'G':
      return loc.sizeGargantuan;
    default:
      return raw.trim();
  }
}

class RaceDetailPage extends StatefulWidget {
  final RaceData raceData;
  final bool importFeat;
  final Future<dynamic> Function(RaceData)? onEdit;
  final Future<bool> Function(String)? onDelete;

  const RaceDetailPage({
    super.key,
    required this.raceData,
    this.importFeat = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  RaceDetailPageState createState() => RaceDetailPageState();
}

class RaceDetailPageState extends State<RaceDetailPage> {
  final Set<FeatureData> selectedTraits = {};

  List<WikiFact> _facts(AppLocalizations loc) {
    final race = widget.raceData;
    final mechanics = CreatorMechanics.forRace(race);
    final facts = <WikiFact>[];
    if (race.size.trim().isNotEmpty) {
      facts.add(WikiFact(loc.size, _raceSizeLabel(race.size, loc)));
    }
    if (race.speed > 0) {
      facts.add(WikiFact(loc.movement, formatDndLength('${race.speed}')));
    }
    final ability = formatWikiAbilityRules(mechanics.ability);
    final abilityText = ability.isNotEmpty ? ability : race.ability.trim();
    if (abilityText.isNotEmpty) {
      facts.add(WikiFact(loc.abilityscoreincrease, abilityText));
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
    } else if (race.proficiency.trim().isNotEmpty) {
      facts.add(WikiFact(loc.skills, race.proficiency.trim()));
    }
    if (race.spellAbility.trim().isNotEmpty) {
      facts.add(
        WikiFact(
          loc.spellcastingability,
          formatWikiSpellcastingAbility(loc, race.spellAbility),
        ),
      );
    }
    return facts;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final race = widget.raceData;
    final meta = wikiEntryMeta(race);
    return WikiDetailScaffold(
      entry: race,
      category: WikiCategory.races,
      appBar: DndAppBar(
        title: race.name,
        iconAsset: DndIcons.person,
        actions: widget.importFeat
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: loc.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(selectedTraits.toList());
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
                    onPressed: () => runWikiEdit(context, widget.onEdit, race),
                  ),
                if (widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: loc.delete,
                    onPressed: () async {
                      final confirmed = await showDndConfirmDialog(
                        context,
                        title: loc.confirmdelete,
                        message: '${loc.delete} "${race.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true && context.mounted) {
                        await runWikiDelete(
                          context,
                          widget.onDelete,
                          race.name,
                        );
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      badges: [
        if (race.size.trim().isNotEmpty)
          WikiHeroBadge(_raceSizeLabel(race.size, loc)),
        if (race.speed > 0) WikiHeroBadge(formatDndLength('${race.speed}')),
      ],
      facts: _facts(loc),
      stripTrailingSource: meta != null,
      sections: [
        if (race.traits.isNotEmpty)
          WikiSectionData(
            id: 'traits',
            title: loc.traits,
            icon: Icons.auto_awesome_rounded,
            child: WikiListPanel(
              children: [
                for (final trait in race.traits)
                  WikiListRow(
                    title: trait.name,
                    subtitle: trait.description,
                    leading: widget.importFeat
                        ? Checkbox(
                            value: selectedTraits.contains(trait),
                            onChanged: (isSelected) {
                              onTraitSelected(trait, isSelected ?? false);
                            },
                          )
                        : null,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => wrapWithWikiDetailScope(
                            this.context,
                            TraitDetailPage(
                              traitData: trait,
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

  void onTraitSelected(FeatureData trait, bool isSelected) {
    final loc = AppLocalizations.of(context)!;
    setState(() {
      if (isSelected) {
        trait.type = loc.race;
        selectedTraits.add(trait);
      } else {
        selectedTraits.remove(trait);
      }
    });
  }
}

class TraitDetailPage extends StatelessWidget {
  final FeatureData traitData;
  final bool importFeat;

  const TraitDetailPage({
    super.key,
    required this.traitData,
    this.importFeat = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final scope = WikiDetailScope.maybeOf(context);
    final parentName = scope == null ? '' : wikiEntryName(scope.entry);
    final parentContext = parentName.trim().isEmpty
        ? null
        : '$parentName · ${loc.race} · ${loc.trait}';
    final stripSource = scope != null && wikiEntryMeta(scope.entry) != null;
    return WikiDetailScaffold(
      appBar: DndAppBar(title: traitData.name, iconAsset: DndIcons.star),
      categoryLabel: loc.trait,
      parentContext: parentContext,
      showRelated: false,
      stripTrailingSource: stripSource,
      sections: [
        WikiSectionData(
          id: 'description',
          title: loc.description,
          icon: Icons.notes_rounded,
          child: WikiFormattedDescription(
            traitData.description,
            stripTrailingSource: stripSource,
          ),
        ),
      ],
      floatingActionButton: importFeat
          ? FloatingActionButton(
              onPressed: () async {
                final newTrait = await _showAddTraitDialog(context, traitData);
                if (newTrait != null && context.mounted) {
                  newTrait.type = loc.race;
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  Navigator.of(context).pop(newTrait);
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Future<FeatureData?> _showAddTraitDialog(
    BuildContext context,
    FeatureData traitData,
  ) async {
    final loc = AppLocalizations.of(context)!;
    return showDndDialog<FeatureData?>(
      context: context,
      builder: (context) {
        return DndDialog(
          title: '${loc.addtraits}:',
          content: Text(loc.addTraitDialog(traitData.name)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(traitData);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}
