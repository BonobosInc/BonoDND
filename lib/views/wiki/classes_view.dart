import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_expandable.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_data.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class ClassDetailPage extends StatefulWidget {
  final ClassData classData;
  final bool importFeat;
  final Future<dynamic> Function(ClassData)? onEdit;
  final Future<bool> Function(String)? onDelete;

  const ClassDetailPage({
    super.key,
    required this.classData,
    this.importFeat = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  ClassDetailPageState createState() => ClassDetailPageState();
}

class ClassDetailPageState extends State<ClassDetailPage> {
  final Set<FeatureData> selectedFeatures = {};
  Map<String, List<FeatureData>> featuresByLevel = {};

  @override
  void initState() {
    super.initState();
    _fetchFeatures();
  }

  @override
  void didUpdateWidget(covariant ClassDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.classData, widget.classData)) {
      selectedFeatures.clear();
      _fetchFeatures();
    }
  }

  void _fetchFeatures() {
    featuresByLevel.clear();
    _groupFeaturesByLevel();
  }

  void _groupFeaturesByLevel() {
    featuresByLevel = {};
    for (final autolevel in widget.classData.autolevels) {
      final level = autolevel.level;
      final features = autolevel.features;
      featuresByLevel.putIfAbsent(level, () => []);
      if (features == null) continue;
      final existing = featuresByLevel[level]!.toSet();
      for (final feature in features) {
        if (existing.add(feature)) {
          featuresByLevel[level]!.add(feature);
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

  List<WikiFact> _facts(AppLocalizations loc) {
    final cls = widget.classData;
    final mechanics = CreatorMechanics.forClass(cls);
    final rawProficiency = splitClassProficiency(cls.proficiency);
    final skillChoices = formatClassSkillChoices(cls, loc);
    final wealth = cls.wealth.trim();
    final hitDie = cls.hd.trim().isEmpty
        ? (mechanics.hitDie == null ? '' : 'd${mechanics.hitDie}')
        : (cls.hd.trim().toLowerCase().startsWith('d')
              ? cls.hd.trim()
              : 'd${cls.hd.trim()}');
    return <WikiFact>[
      if (hitDie.isNotEmpty) WikiFact(loc.hitdice, hitDie),
      if (cls.spellAbility.trim().isNotEmpty)
        WikiFact(
          loc.spellcastingability,
          formatWikiSpellcastingAbility(loc, cls.spellAbility),
        ),
      if (rawProficiency.savingThrows.isNotEmpty)
        WikiFact(loc.savingThrows, rawProficiency.savingThrows),
      if (skillChoices.isNotEmpty) WikiFact(loc.skills, skillChoices),
      if (cls.armor.trim().isNotEmpty) WikiFact(loc.armors, cls.armor.trim()),
      if (cls.weapons.trim().isNotEmpty)
        WikiFact(loc.weapons, cls.weapons.trim()),
      if (cls.tools.trim().isNotEmpty) WikiFact(loc.tools, cls.tools.trim()),
      if (wealth.isNotEmpty)
        WikiFact(loc.wikiStartingWealth, '${wealth.replaceAll('x', '×')} GP'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final cls = widget.classData;
    final meta = wikiEntryMeta(cls);
    final mechanics = CreatorMechanics.forClass(cls);
    final equipment = formatWikiEquipmentGroups(mechanics.equipmentGroups);
    final hasSlots = _hasNonZeroSlots();
    final sortedLevels =
        featuresByLevel.keys
            .map((level) => int.tryParse(level.trim()))
            .whereType<int>()
            .where(
              (level) => (featuresByLevel['$level'] ?? const []).isNotEmpty,
            )
            .toList()
          ..sort();
    final hitDie = cls.hd.trim().isEmpty
        ? (mechanics.hitDie == null ? '' : 'd${mechanics.hitDie}')
        : (cls.hd.trim().toLowerCase().startsWith('d')
              ? cls.hd.trim()
              : 'd${cls.hd.trim()}');

    return WikiDetailScaffold(
      entry: cls,
      category: WikiCategory.classes,
      appBar: DndAppBar(
        title: cls.name,
        iconAsset: DndIcons.classIcon(cls.name),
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
                    onPressed: () => runWikiEdit(context, widget.onEdit, cls),
                  ),
                if (widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: loc.delete,
                    onPressed: () async {
                      final confirmed = await showDndConfirmDialog(
                        context,
                        title: loc.confirmdelete,
                        message: '${loc.delete} "${cls.name}"?',
                        confirmLabel: loc.delete,
                        cancelLabel: loc.abort,
                        iconAsset: DndIcons.close,
                        destructive: true,
                      );
                      if (confirmed == true && context.mounted) {
                        await runWikiDelete(context, widget.onDelete, cls.name);
                      }
                    },
                  ),
              ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      badges: [
        if (hitDie.isNotEmpty) WikiHeroBadge(hitDie),
        if (cls.spellAbility.trim().isNotEmpty)
          WikiHeroBadge(formatWikiSpellcastingAbility(loc, cls.spellAbility)),
      ],
      facts: _facts(loc),
      stripTrailingSource: meta != null,
      sections: [
        if (sortedLevels.isNotEmpty)
          WikiSectionData(
            id: 'features',
            title: loc.wikiClassFeatures,
            icon: Icons.auto_awesome_rounded,
            child: _buildFeatureProgression(context, sortedLevels),
          ),
        if (hasSlots)
          WikiSectionData(
            id: 'spell-slots',
            title: loc.spellslots,
            icon: Icons.auto_fix_high_rounded,
            child: _buildSpellSlotsTable(context),
          ),
        if (equipment.isNotEmpty)
          WikiSectionData(
            id: 'equipment',
            title: loc.wikiStartingEquipment,
            icon: Icons.backpack_outlined,
            child: WikiInfoPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < equipment.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i < equipment.length - 1 ? 8 : 0,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: DndPalette.of(context).gold
                                    .withValues(alpha: 0.85),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              equipment[i],
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.5,
                                height: 1.5,
                                color: DndPalette.of(context).textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFeatureProgression(
    BuildContext context,
    List<int> sortedLevels,
  ) {
    final p = DndPalette.of(context);
    return WikiInfoPanel(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          for (var i = 0; i < sortedLevels.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.divider),
            _buildLevelGroup(context, sortedLevels[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildLevelGroup(BuildContext context, int level) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final levelString = level.toString();
    final features = featuresByLevel[levelString] ?? const <FeatureData>[];
    final previewParts = features
        .take(3)
        .map((feature) => feature.name)
        .toList();
    final preview = features.length > previewParts.length
        ? '${previewParts.join(' · ')} · +${features.length - previewParts.length} more'
        : previewParts.join(' · ');
    return DndExpansionSection(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
      childrenPadding: const EdgeInsets.only(bottom: 4),
      leading: DndIconBadge(
        asset: DndIcons.star,
        size: 32,
        iconSize: 16,
        color: p.accentYellow,
      ),
      title: Text(
        '${loc.level} $levelString',
        style: TextStyle(
          fontFamily: 'Cinzel',
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
      subtitle: preview.isEmpty
          ? null
          : Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.3,
                color: p.textSecondary,
              ),
            ),
      children: [
        for (final feature in features)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            child: WikiListRow(
              title: feature.name,
              leading: widget.importFeat
                  ? Checkbox(
                      value: selectedFeatures.contains(feature),
                      onChanged: (isSelected) {
                        onFeatureSelected(feature, isSelected ?? false);
                      },
                    )
                  : Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: p.gold.withValues(alpha: 0.85),
                    ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => wrapWithWikiDetailScope(
                      this.context,
                      FeatureDetailPage(
                        featureData: feature,
                        importFeat: widget.importFeat,
                        contextLabel:
                            '${loc.level} $levelString · ${loc.classKey} · ${loc.feature}',
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildSpellSlotsTable(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final rawRows = <(int, List<int>)>[];
    var maxSpellLevel = 0;
    for (var level = 1; level <= 20; level++) {
      Autolevel? autolevel;
      for (final candidate in widget.classData.autolevels) {
        if (int.tryParse(candidate.level.trim()) == level) {
          autolevel = candidate;
          break;
        }
      }
      final slots = autolevel?.slots?.slots ?? const <int>[];
      var hasAny = false;
      for (var i = 0; i < slots.length; i++) {
        if (slots[i] > 0) {
          hasAny = true;
          if (i > maxSpellLevel) maxSpellLevel = i;
        }
      }
      if (hasAny) rawRows.add((level, slots));
    }
    if (rawRows.isEmpty || maxSpellLevel < 1) {
      return const SizedBox.shrink();
    }
    final rows = <(int, List<String>)>[
      for (final row in rawRows)
        (
          row.$1,
          [
            for (var i = 1; i <= maxSpellLevel; i++)
              i < row.$2.length ? '${row.$2[i]}' : '—',
          ],
        ),
    ];
    final borderColor = p.border.withValues(alpha: 0.75);
    return WikiInfoPanel(
      padding: const EdgeInsets.all(10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: borderColor, width: 1),
          children: [
            TableRow(
              decoration: BoxDecoration(color: p.surface),
              children: [
                _tableCell(loc.level, header: true, align: TextAlign.left),
                for (var i = 1; i <= maxSpellLevel; i++)
                  _tableCell('$i', header: true),
              ],
            ),
            for (var r = 0; r < rows.length; r++)
              TableRow(
                decoration: r.isEven && p.isDark
                    ? BoxDecoration(color: p.surface.withValues(alpha: 0.35))
                    : null,
                children: [
                  _tableCell('${rows[r].$1}', align: TextAlign.left),
                  for (final value in rows[r].$2) _tableCell(value),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _tableCell(
    String text, {
    bool header = false,
    TextAlign align = TextAlign.center,
  }) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontFamily: header ? 'Inter' : 'Inter',
          fontSize: 12,
          fontWeight: header ? FontWeight.w700 : FontWeight.w500,
          color: header ? p.gold : p.textPrimary,
        ),
      ),
    );
  }

  void onFeatureSelected(FeatureData feat, bool isSelected) {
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
  final String? contextLabel;

  const FeatureDetailPage({
    super.key,
    required this.featureData,
    this.importFeat = false,
    this.contextLabel,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final scope = WikiDetailScope.maybeOf(context);
    final parentName = scope == null ? '' : wikiEntryName(scope.entry);
    final parentContext =
        contextLabel ??
        (parentName.trim().isEmpty
            ? null
            : '$parentName · ${loc.classKey} · ${loc.feature}');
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
    return showDndDialog<FeatureData?>(
      context: context,
      builder: (context) {
        final loc = AppLocalizations.of(context)!;
        return AlertDialog(
          title: Text(loc.addFeature),
          content: Text(loc.featureAdded(featureData.name)),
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
