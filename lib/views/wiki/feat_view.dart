import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class FeatDetailPage extends StatefulWidget {
  final FeatData featData;
  final bool importFeat;
  final bool characterCreator;
  final Function(FeatData)? onEdit;
  final Function(String)? onDelete;

  const FeatDetailPage({
    super.key,
    required this.featData,
    this.importFeat = false,
    this.characterCreator = false,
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

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final feat = widget.featData;

    return Scaffold(
      appBar: DndAppBar(
        title: feat.name,
        iconAsset: DndIcons.star,
        actions: widget.importFeat
            ? [
                IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: AppLocalizations.of(context)!.done,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop(_convertToFeatureData(loc));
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
                        Navigator.of(context).pop(feat);
                      },
                    ),
                  ]
                : [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      tooltip: AppLocalizations.of(context)!.edit,
                      onPressed: () {
                        if (widget.onEdit != null) {
                          Navigator.of(context).pop();
                          widget.onEdit!(feat);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      tooltip: AppLocalizations.of(context)!.delete,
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
                        if (confirmed == true && widget.onDelete != null) {
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          widget.onDelete!(feat.name);
                        }
                      },
                    ),
                  ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WikiDetailHeader(),
            Text(
              feat.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            if (feat.prerequisite != null && feat.prerequisite!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${loc.requirement}: ${feat.prerequisite}',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            Text(
              loc.description,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            WikiLinkedText(feat.text, style: const TextStyle(fontSize: 16)),
            if (feat.modifier != null && feat.modifier!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '${loc.modifier}: ${feat.modifier}',
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
