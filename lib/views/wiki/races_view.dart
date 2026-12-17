import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class RaceDetailPage extends StatefulWidget {
  final RaceData raceData;
  final bool importFeat;
  final bool characterCreator;
  final Function(RaceData)? onEdit;
  final Function(String)? onDelete;

  const RaceDetailPage({
    super.key,
    required this.raceData,
    this.importFeat = false,
    this.characterCreator = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  RaceDetailPageState createState() => RaceDetailPageState();
}

class RaceDetailPageState extends State<RaceDetailPage> {
  final Set<FeatureData> selectedTraits = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DndAppBar(
        title: widget.raceData.name,
        iconAsset: DndIcons.person,
        actions: widget.importFeat
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: AppLocalizations.of(context)!.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(selectedTraits.toList());
                  },
                ),
              ]
            : widget.characterCreator
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: AppLocalizations.of(context)!.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(widget.raceData);
                  },
                ),
              ]
            : (widget.onEdit == null && widget.onDelete == null)
            ? const []
            : [
                if (widget.onEdit != null)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: AppLocalizations.of(context)!.edit,
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onEdit!(widget.raceData);
                    },
                  ),
                if (widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: AppLocalizations.of(context)!.delete,
                    onPressed: () async {
                      final loc = AppLocalizations.of(context)!;
                      final confirmed = await showDndConfirmDialog(
                        context,
                        title: loc.confirmdelete,
                        message: '${loc.delete} "${widget.raceData.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true) {
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        widget.onDelete!(widget.raceData.name);
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      body: ListView(
        padding: const EdgeInsets.all(8.0),
        children: [
          const WikiDetailHeader(),
          _buildRaceInfo(),
          _buildTraitsSection(context),
        ],
      ),
    );
  }

  Widget _buildRaceInfo() {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.raceData.name,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Text('${loc.size}: ${widget.raceData.size}'),
        Text('${loc.movement}: ${widget.raceData.speed} ft'),
        Text('${loc.abilityscoreincrease}: ${widget.raceData.ability}'),
        Text('${loc.skills}: ${widget.raceData.proficiency}'),
        Text('${loc.spellcastingability}: ${widget.raceData.spellAbility}'),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildTraitsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widget.raceData.traits.map((trait) {
        return ListTile(
          title: Text(
            trait.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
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
        );
      }).toList(),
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
    return Scaffold(
      appBar: DndAppBar(title: traitData.name, iconAsset: DndIcons.star),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              traitData.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(
              '${loc.description}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            WikiLinkedText(traitData.description),
          ],
        ),
      ),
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
    return showDialog<FeatureData?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('${loc.addtraits}:'),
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
