import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_data.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class FeatDetailPage extends StatefulWidget {
  final FeatData featData;
  final bool importFeat;
  final Function(FeatData)? onEdit;
  final Function(String)? onDelete;

  const FeatDetailPage({
    super.key,
    required this.featData,
    this.importFeat = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  FeatDetailPageState createState() => FeatDetailPageState();
}

class FeatDetailPageState extends State<FeatDetailPage> {
  FeatureData _convertToFeatureData(AppLocalizations loc) {
    return FeatureData(
      name: widget.featData.name,
      description: widget.featData.text,
      type: loc.abilities,
    );
  }

  List<WikiFact> _benefitFacts(AppLocalizations loc) {
    final feat = widget.featData;
    final mechanics = CreatorMechanics.forFeat(feat);
    final facts = <WikiFact>[];
    final ability = formatWikiAbilityRules(mechanics.ability);
    if (ability.isNotEmpty) {
      facts.add(WikiFact(loc.abilityscoreincrease, ability));
    }
    final grouped = groupWikiProficiencyGrants(mechanics.proficiencyGrants);
    for (final entry in grouped.entries) {
      facts.add(
        WikiFact(
          wikiProficiencyLabel(loc, entry.key),
          entry.value.join(' · '),
        ),
      );
    }
    final groupedExpertise =
        groupWikiProficiencyGrants(mechanics.expertiseGrants);
    for (final entry in groupedExpertise.entries) {
      facts.add(
        WikiFact(loc.proficiency, entry.value.join(' · ')),
      );
    }
    for (final grant in mechanics.spellGrants) {
      final parts = <String>[];
      for (final rule in grant.rules) {
        final className = rule.className;
        final level = rule.level;
        final prefix = [
          if (rule.count > 1) '${rule.count}×',
          if (level != null) level == 0 ? loc.cantrip : '${loc.level} $level',
          if (className != null && className.isNotEmpty) className,
        ].where((part) => part.toString().isNotEmpty).join(' ');
        parts.add(
          prefix.isEmpty ? grant.name : '$prefix — ${grant.name}',
        );
      }
      if (parts.isNotEmpty) {
        facts.add(WikiFact(loc.spells, parts.join(' · ')));
      }
    }
    for (final modifier in feat.modifiers) {
      if (modifier.text.trim().isEmpty) continue;
      final label = modifier.category.trim().isEmpty
          ? loc.wikiBenefits
          : humanizeWikiToken(modifier.category);
      facts.add(WikiFact(label, modifier.text.trim()));
    }
    if (facts.isEmpty &&
        feat.proficiency.trim().isNotEmpty) {
      facts.add(WikiFact(loc.proficiency, feat.proficiency.trim()));
    }
    return facts;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final feat = widget.featData;
    final meta = wikiEntryMeta(feat);
    final hasPrereq =
        feat.prerequisite != null && feat.prerequisite!.trim().isNotEmpty;
    final facts = <WikiFact>[
      if (hasPrereq) WikiFact(loc.requirement, feat.prerequisite!.trim()),
      if (feat.modifier != null && feat.modifier!.trim().isNotEmpty)
        WikiFact(loc.modifier, feat.modifier!.trim()),
    ];
    final benefitFacts = _benefitFacts(loc);

    return WikiDetailScaffold(
      entry: feat,
      category: WikiCategory.feats,
      appBar: DndAppBar(
        title: feat.name,
        iconAsset: DndIcons.star,
        actions: widget.importFeat
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: loc.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(_convertToFeatureData(loc));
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
                      widget.onEdit!(feat);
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
                        message: '${loc.delete} "${feat.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true) {
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        widget.onDelete!(feat.name);
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      badges: [
        if (hasPrereq) WikiHeroBadge(loc.requirement),
        if (feat.modifier != null && feat.modifier!.trim().isNotEmpty)
          WikiHeroBadge(feat.modifier!.trim()),
      ],
      facts: facts,
      stripTrailingSource: meta != null,
      sections: [
        if (benefitFacts.isNotEmpty)
          WikiSectionData(
            id: 'benefits',
            title: loc.wikiBenefits,
            icon: Icons.auto_awesome_rounded,
            child: WikiInfoPanel(
              child: WikiFactGrid(facts: benefitFacts, minItemWidth: 220),
            ),
          ),
        WikiSectionData(
          id: 'description',
          title: loc.description,
          icon: Icons.notes_rounded,
          child: WikiFormattedDescription(
            feat.text,
            stripTrailingSource: meta != null,
          ),
        ),
      ],
    );
  }
}
