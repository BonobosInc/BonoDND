import 'package:material_ui/material_ui.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class ClassDetailPage extends StatefulWidget {
  final ClassData classData;
  final bool importFeat;
  final bool characterCreator;
  final Function(ClassData)? onEdit;
  final Function(String)? onDelete;

  const ClassDetailPage({
    super.key,
    required this.classData,
    this.importFeat = false,
    this.characterCreator = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  ClassDetailPageState createState() => ClassDetailPageState();
}

class ClassDetailPageState extends State<ClassDetailPage> {
  final Map<String, GlobalKey> _tileKeys = {};
  final GlobalKey _firstExpansionTileKey = GlobalKey();
  final Set<FeatureData> selectedFeatures = {};
  Map<String, List<FeatureData>> featuresByLevel = {};

  @override
  void initState() {
    super.initState();
    _fetchFeatures();
  }

  void _fetchFeatures() {
    featuresByLevel.clear();
    _groupFeaturesByLevel();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    bool hasNonZeroSlots = _hasNonZeroSlots();

    return Scaffold(
      appBar: DndAppBar(
        title: widget.classData.name,
        iconAsset: DndIcons.classIcon(widget.classData.name),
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
                    Navigator.of(context).pop(widget.classData);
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
                      widget.onEdit!(widget.classData);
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
                        message: '${loc.delete} "${widget.classData.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true) {
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        widget.onDelete!(widget.classData.name);
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          const WikiDetailHeader(),
          _buildClassInfo(),
          if (hasNonZeroSlots) _buildSpellSlotsTable(),
          buildFeatureCollapsibleSections(
            context,
            widget.importFeat,
            selectedFeatures,
            onFeatureSelected,
          ),
        ],
      ),
    );
  }

  void _groupFeaturesByLevel() {
    featuresByLevel = {};

    for (var autolevel in widget.classData.autolevels) {
      final level = autolevel.level;
      final features = autolevel.features;

      featuresByLevel.putIfAbsent(level, () => []);
      _tileKeys.putIfAbsent(level, () => GlobalKey());

      if (features != null) {
        final existingFeatures = featuresByLevel[level]!.toSet();

        for (var feature in features) {
          if (!existingFeatures.contains(feature)) {
            featuresByLevel[level]!.add(feature);
            existingFeatures.add(feature);
          }
        }
      }
    }
  }

  bool _hasNonZeroSlots() {
    return widget.classData.autolevels.any(
      (autolevel) =>
          autolevel.slots?.slots != null &&
          autolevel.slots!.slots.any((slot) => slot > 0),
    );
  }

  Widget _infoRow(String label, String value) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                height: 1.5,
                color: p.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                height: 1.35,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassInfo() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DndCard(
        accentColor: p.gold,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DndIconBadge(
                  asset: DndIcons.classIcon(widget.classData.name),
                  size: 46,
                  iconSize: 25,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.classData.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _infoRow(loc.hitdice, widget.classData.hd.toString()),
            _infoRow(loc.abilities, widget.classData.proficiency),
            _infoRow(loc.numskills, widget.classData.numSkills.toString()),
            if (widget.classData.armor.trim().isNotEmpty)
              _infoRow(loc.armors, widget.classData.armor),
            if (widget.classData.weapons.trim().isNotEmpty)
              _infoRow(loc.weapons, widget.classData.weapons),
            if (widget.classData.tools.trim().isNotEmpty)
              _infoRow(loc.tools, widget.classData.tools),
          ],
        ),
      ),
    );
  }

  Widget _buildSpellSlotsTable() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DndCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: _firstExpansionTileKey,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 2,
            ),
            leading: DndIconBadge(
              asset: DndIcons.spellbook,
              size: 36,
              iconSize: 19,
              color: p.accentPurple,
            ),
            title: Text(
              loc.spellslots,
              style: TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Table(
                    defaultColumnWidth: const IntrinsicColumnWidth(),
                    border: TableBorder.all(color: p.border),
                    children: [
                      TableRow(
                        children: [
                          TableCell(
                            child: Padding(
                              padding: const EdgeInsets.all(6.0),
                              child: Text(
                                'Lvl',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ),
                          ...List.generate(10, (index) {
                            return TableCell(
                              child: Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(
                                  '${index.toString()}  ',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: p.gold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      ...List.generate(20, (level) {
                        String levelString = (level + 1).toString();
                        Autolevel? autolevel = widget.classData.autolevels
                            .firstWhere(
                              (auto) => auto.level == levelString,
                              orElse: () => Autolevel(
                                level: levelString,
                                features: [],
                                slots: Slots(slots: List.filled(10, 0)),
                              ),
                            );

                        List<String> slots =
                            autolevel.slots?.slots
                                .map((slot) => slot.toString())
                                .toList() ??
                            List.filled(10, '-');

                        while (slots.length < 10) {
                          slots.add('-');
                        }

                        return TableRow(
                          children: [
                            TableCell(
                              child: Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: Text(
                                  'Lvl ${level + 1}',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            ...List.generate(10, (slotIndex) {
                              return TableCell(
                                child: Padding(
                                  padding: const EdgeInsets.all(6.0),
                                  child: Text(
                                    slots[slotIndex],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildFeatureCollapsibleSections(
    BuildContext context,
    bool importFeat,
    Set<FeatureData> selectedFeatures,
    void Function(FeatureData feature, bool isSelected) onFeatureSelected,
  ) {
    final sortedLevels =
        featuresByLevel.keys.map((level) => int.parse(level)).toList()..sort();

    final sortedLevelStrings = sortedLevels
        .map((level) => level.toString())
        .toList();

    return Column(
      children: sortedLevelStrings.map((level) {
        return buildCollapsibleSectionForFeatures(
          level,
          featuresByLevel[level]!,
          context,
          importFeat,
          selectedFeatures,
          onFeatureSelected,
        );
      }).toList(),
    );
  }

  Widget buildCollapsibleSectionForFeatures(
    String level,
    List<FeatureData> features,
    BuildContext context,
    bool importFeat,
    Set<FeatureData> selectedFeatures,
    void Function(FeatureData feature, bool isSelected) onFeatureSelected,
  ) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DndCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 2,
            ),
            leading: DndIconBadge(
              asset: DndIcons.star,
              size: 34,
              iconSize: 18,
              color: p.accentYellow,
            ),
            title: Text(
              '${loc.level} $level',
              style: TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            children: [
              for (int index = 0; index < features.length; index++) ...[
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: importFeat
                      ? Checkbox(
                          value: selectedFeatures.contains(features[index]),
                          onChanged: (isSelected) {
                            onFeatureSelected(
                              features[index],
                              isSelected ?? false,
                            );
                          },
                        )
                      : DndIcon(DndIcons.star, size: 18, color: p.gold),
                  title: Text(features[index].name),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: p.textMuted,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => wrapWithWikiDetailScope(
                          this.context,
                          FeatureDetailPage(
                            featureData: features[index],
                            importFeat: importFeat,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                if (index < features.length - 1)
                  Divider(height: 1, indent: 52, color: p.divider),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> onFeatureSelected(FeatureData feat, bool isSelected) async {
    final loc = AppLocalizations.of(context)!;
    setState(() {
      if (isSelected) {
        feat.type = loc.classKey;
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: DndCard(
              padding: const EdgeInsets.all(18),
              accentColor: DndPalette.of(context).gold,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    featureData.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    loc.description.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                      color: DndPalette.of(context).textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  WikiLinkedText(
                    featureData.description,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      height: 1.5,
                      color: DndPalette.of(context).textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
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
                  newFeature.type = loc.classKey;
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
