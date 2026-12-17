import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class BackgroundDetailPage extends StatefulWidget {
  final BackgroundData backgroundData;
  final bool importFeat;
  final bool characterCreator;
  final Function(BackgroundData)? onEdit;
  final Function(String)? onDelete;

  const BackgroundDetailPage({
    super.key,
    required this.backgroundData,
    this.importFeat = false,
    this.characterCreator = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  BackgroundDetailPageState createState() => BackgroundDetailPageState();
}

class BackgroundDetailPageState extends State<BackgroundDetailPage> {
  final Set<FeatureData> selectedFeatures = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DndAppBar(
        title: widget.backgroundData.name,
        iconAsset: DndIcons.book,
        actions: widget.importFeat
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: AppLocalizations.of(context)!.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(selectedFeatures.toList());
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
                    Navigator.of(context).pop(widget.backgroundData);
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
                      widget.onEdit!(widget.backgroundData);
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
                        message:
                            '${loc.delete} "${widget.backgroundData.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true) {
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        widget.onDelete!(widget.backgroundData.name);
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
          _buildBackgroundInfo(),
          _buildTraitsSection(context),
        ],
      ),
    );
  }

  Widget _buildBackgroundInfo() {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.backgroundData.name,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Text('${loc.abilities}: ${widget.backgroundData.proficiency}'),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildTraitsSection(BuildContext context) {
    return Column(
      children: [
        ...widget.backgroundData.traits.map((trait) {
          return ListTile(
            title: Text(
              trait.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            leading: widget.importFeat
                ? Checkbox(
                    value: selectedFeatures.contains(trait),
                    onChanged: (isSelected) {
                      onFeatureSelected(trait, isSelected ?? false);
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
                      featureData: trait,
                      importFeat: widget.importFeat,
                    ),
                  ),
                ),
              );
            },
          );
        }),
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
    return Scaffold(
      appBar: DndAppBar(title: featureData.name, iconAsset: DndIcons.star),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              featureData.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 10),
            Text(
              '${loc.description}:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            WikiLinkedText(featureData.description),
          ],
        ),
      ),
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
    return showDialog<FeatureData?>(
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
