import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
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

    return Scaffold(
      appBar: DndAppBar(
        title: spellData.name,
        iconAsset: DndIcons.spell,
        actions: (onEdit == null && onDelete == null)
            ? null
            : [
                if (onEdit != null)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: AppLocalizations.of(context)!.edit,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit!(spellData);
                    },
                  ),
                if (onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: AppLocalizations.of(context)!.delete,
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WikiDetailHeader(),
            Text(
              spellData.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text('${loc.level}: ${spellData.level}'),
            Text('${loc.school}: ${spellSchoolLabel(loc, spellData.school)}'),
            Text('${loc.castingtime}: ${spellData.time}'),
            Text('${loc.range}: ${spellData.range}'),
            Text('${loc.duration}: ${spellData.duration}'),
            Text('${loc.ritual}: ${spellData.ritual}'),
            Text('${loc.components}: ${spellData.components}'),
            const SizedBox(height: 10),
            Text(
              '${loc.classesKey}: $classesString',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              '${loc.description}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            WikiLinkedText(spellData.text),
          ],
        ),
      ),
    );
  }
}
