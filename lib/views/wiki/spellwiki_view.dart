import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';
import 'package:dnd/views/wiki/wiki_shared.dart';

class SpellDetailPage extends StatelessWidget {
  final SpellData spellData;
  final Function(SpellData)? onEdit;
  final Function(String)? onDelete;

  const SpellDetailPage({
    super.key,
    required this.spellData,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final uniqueClasses = spellData.classes.toSet().toList();
    final classesString = uniqueClasses.join(', ');
    final levelLabel = spellLevelLabel(loc, spellData.level);
    final schoolLabel = spellSchoolLabel(loc, spellData.school);
    final ritualYes = spellData.ritual.trim().toUpperCase() == 'YES' ||
        spellData.ritual.trim().toUpperCase() == 'TRUE';
    final facts = <WikiFact>[
      WikiFact(loc.level, levelLabel),
      if (schoolLabel.trim().isNotEmpty) WikiFact(loc.school, schoolLabel),
      if (spellData.time.trim().isNotEmpty)
        WikiFact(loc.castingtime, spellData.time.trim()),
      if (spellData.range.trim().isNotEmpty)
        WikiFact(loc.range, spellData.range.trim()),
      if (spellData.components.trim().isNotEmpty)
        WikiFact(loc.components, spellData.components.trim()),
      if (spellData.duration.trim().isNotEmpty)
        WikiFact(loc.duration, spellData.duration.trim()),
      if (spellData.ritual.trim().isNotEmpty)
        WikiFact(loc.ritual, ritualYes ? loc.yes : loc.no),
      if (classesString.trim().isNotEmpty)
        WikiFact(loc.classesKey, classesString),
    ];

    return WikiDetailScaffold(
      entry: spellData,
      category: WikiCategory.spells,
      appBar: DndAppBar(
        title: spellData.name,
        iconAsset: DndIcons.spell,
        actions: (onEdit == null && onDelete == null)
            ? null
            : [
                if (onEdit != null)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: loc.edit,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit!(spellData);
                    },
                  ),
                if (onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: loc.delete,
                    onPressed: () async {
                      final confirmed = await showDndConfirmDialog(
                        context,
                        title: loc.confirmdelete,
                        message: '${loc.delete} "${spellData.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true) {
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        onDelete!(spellData.name);
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      badges: [
        WikiHeroBadge(levelLabel),
        if (schoolLabel.trim().isNotEmpty) WikiHeroBadge(schoolLabel),
        if (ritualYes) WikiHeroBadge(loc.ritual),
      ],
      facts: facts,
      stripTrailingSource: wikiEntryMeta(spellData) != null,
      sections: [
        WikiSectionData(
          id: 'description',
          title: loc.description,
          icon: Icons.notes_rounded,
          child: WikiFormattedDescription(
            spellData.text,
            stripTrailingSource: wikiEntryMeta(spellData) != null,
          ),
        ),
      ],
    );
  }
}
