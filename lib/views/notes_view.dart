import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/wiki_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_expandable.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

class Feat {
  String name;
  String description;
  Object? uuid;
  String? type;

  Feat({
    required this.name,
    required this.description,
    this.uuid,
    required this.type,
  });
}

class NotesPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser wikiParser;

  const NotesPage({
    super.key,
    required this.profileManager,
    required this.wikiParser,
  });

  @override
  NotesPageState createState() => NotesPageState();
}

class NotesPageState extends State<NotesPage> {
  bool get _canEditExtras => !widget.profileManager.isReadOnly;

  final TextEditingController raceController = TextEditingController();
  final TextEditingController classController = TextEditingController();
  final TextEditingController originController = TextEditingController();
  final TextEditingController backgroundController = TextEditingController();
  final TextEditingController personalityTraitsController =
      TextEditingController();
  final TextEditingController idealsController = TextEditingController();
  final TextEditingController bondsController = TextEditingController();
  final TextEditingController flawsController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  final TextEditingController godController = TextEditingController();
  final TextEditingController heightController = TextEditingController();
  final TextEditingController weightController = TextEditingController();
  final TextEditingController sexController = TextEditingController();
  final TextEditingController alignmentController = TextEditingController();
  final TextEditingController sizeController = TextEditingController();
  final TextEditingController eyeColourController = TextEditingController();
  final TextEditingController hairColourController = TextEditingController();
  final TextEditingController skinColourController = TextEditingController();
  final TextEditingController appearanceController = TextEditingController();
  final TextEditingController backStoryController = TextEditingController();
  final TextEditingController otherNotesController = TextEditingController();

  final TextEditingController armorProfController = TextEditingController();
  final TextEditingController weaponProfController = TextEditingController();
  final TextEditingController toolsProfController = TextEditingController();
  final TextEditingController languageProfController = TextEditingController();

  String? selectedSize;

  List<FeatData> featsData = [];

  final List<String> sizeOptions = [
    '',
    'Winzig',
    'Klein',
    'Mittelgroß',
    'Groß',
    'Riesig',
    'Gigantisch',
  ];

  final ScrollController _scrollController = ScrollController();
  final DndSaveController _saveController = DndSaveController();

  final List<Feat> feats = [];

  @override
  void initState() {
    super.initState();
    _loadCharacterData();
    _fetchFeats();
  }

  Future<void> _fetchFeats() async {
    featsData = await widget.wikiParser.feats;
    List<Map<String, dynamic>> fetchedFeats = await widget.profileManager
        .getFeats();

    setState(() {
      feats.clear();
      for (var feat in fetchedFeats) {
        feats.add(
          Feat(
            name: feat['featname'],
            description: feat['description'] ?? '',
            uuid: feat['ID'],
            type: feat['type'],
          ),
        );
      }
      feats.sort((a, b) => a.uuid.toString().compareTo(b.uuid.toString()));
    });
  }

  Future<void> _loadCharacterData() async {
    List<Map<String, dynamic>> result = await widget.profileManager
        .getProfileInfo();

    List<Map<String, dynamic>> profs = await widget.profileManager
        .getProficiencies();

    if (result.isNotEmpty) {
      Map<String, dynamic> characterData = result.first;
      setState(() {
        raceController.text = characterData[Defines.infoRace] ?? '';
        classController.text = characterData[Defines.infoClass] ?? '';
        originController.text = characterData[Defines.infoOrigin] ?? '';
        backgroundController.text = characterData[Defines.infoBackground] ?? '';
        personalityTraitsController.text =
            characterData[Defines.infoPersonalityTraits] ?? '';
        idealsController.text = characterData[Defines.infoIdeals] ?? '';
        bondsController.text = characterData[Defines.infoBonds] ?? '';
        flawsController.text = characterData[Defines.infoFlaws] ?? '';
        ageController.text = characterData[Defines.infoAge] ?? '';
        godController.text = characterData[Defines.infoGod] ?? '';

        selectedSize = sizeOptions.contains(characterData[Defines.infoSize])
            ? characterData[Defines.infoSize]
            : sizeOptions[0];

        heightController.text = characterData[Defines.infoHeight] ?? '';
        weightController.text = characterData[Defines.infoWeight] ?? '';
        sexController.text = characterData[Defines.infoSex] ?? '';
        alignmentController.text = characterData[Defines.infoAlignment] ?? '';
        eyeColourController.text = characterData[Defines.infoEyeColour] ?? '';
        hairColourController.text = characterData[Defines.infoHairColour] ?? '';
        skinColourController.text = characterData[Defines.infoSkinColour] ?? '';
        appearanceController.text = characterData[Defines.infoAppearance] ?? '';
        backStoryController.text = characterData[Defines.infoBackstory] ?? '';
        otherNotesController.text = characterData[Defines.infoNotes] ?? '';
        sizeController.text = characterData[Defines.infoSize] ?? '';
      });
    } else {
      selectedSize = sizeOptions[0];
    }
    if (profs.isNotEmpty) {
      Map<String, dynamic> characterData = profs.first;
      setState(() {
        armorProfController.text = characterData[Defines.profArmor] ?? '';
        weaponProfController.text = characterData[Defines.profWeaponList] ?? '';
        toolsProfController.text = characterData[Defines.profTools] ?? '';
        languageProfController.text =
            characterData[Defines.profLanguages] ?? '';
      });
    }
  }

  void _onFieldChanged(String field, String value) {
    _saveController.save(
      () => widget.profileManager.updateProfileInfo(field: field, value: value),
    );
  }

  void _onFieldChangedProfs(String field, String value) {
    if (!_canEditExtras) return;
    _saveController.save(
      () =>
          widget.profileManager.updateProficiencies(field: field, value: value),
    );
  }

  @override
  void dispose() {
    raceController.dispose();
    classController.dispose();
    originController.dispose();
    backgroundController.dispose();
    personalityTraitsController.dispose();
    idealsController.dispose();
    bondsController.dispose();
    flawsController.dispose();
    ageController.dispose();
    godController.dispose();
    heightController.dispose();
    weightController.dispose();
    sexController.dispose();
    alignmentController.dispose();
    eyeColourController.dispose();
    hairColourController.dispose();
    skinColourController.dispose();
    appearanceController.dispose();
    armorProfController.dispose();
    weaponProfController.dispose();
    toolsProfController.dispose();
    languageProfController.dispose();
    _saveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return Scaffold(
      appBar: DndAppBar(
        title: loc.featsAndDetails,
        iconAsset: DndIcons.note,
        actions: [
          if (_canEditExtras)
            PopupMenuButton<String>(
              popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
              icon: Icon(Icons.add_rounded, color: p.gold),
              tooltip: loc.add,
              onSelected: (String value) {
                if (value == 'addFeat') {
                  _showAddFeatDialog();
                } else if (value == 'navigateToWiki') {
                  _navigateToWiki();
                }
              },
              itemBuilder: (BuildContext context) {
                final items = <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'addFeat',
                    child: Row(
                      children: [
                        DndIcon(
                          DndIcons.star,
                          size: 17,
                          color: p.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Text(loc.newFeat),
                      ],
                    ),
                  ),
                ];
                if (featsData.isNotEmpty) {
                  items.add(
                    PopupMenuItem<String>(
                      value: 'navigateToWiki',
                      child: Row(
                        children: [
                          DndIcon(
                            DndIcons.book,
                            size: 17,
                            color: p.textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Text(loc.importfeatfromwiki),
                        ],
                      ),
                    ),
                  );
                }
                return items;
              },
            ),
        ],
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndCard(
                    padding: EdgeInsets.zero,
                    accentColor: p.gold,
                    child: DndExpansionSection(
                      initiallyExpanded: true,
                      tilePadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      leading: DndIconBadge(
                        asset: DndIcons.person,
                        size: 36,
                        iconSize: 19,
                        color: p.accentCyan,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              loc.featsAndDetails,
                              style: const TextStyle(
                                fontFamily: 'Cinzel',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          DndAutoSaveIndicator(controller: _saveController),
                        ],
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                      children: _buildNotesFields(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildFeatsExpansionTiles(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToWiki() async {
    final result = await DndNavigator.push<dynamic>(
      context,
      (context) => WikiPage(wikiParser: widget.wikiParser, importFeat: true),
    );

    if (result != null) {
      if (result is List<FeatureData>) {
        for (var featData in result) {
          final feat = _convertFeatDataToFeat(featData);
          _addFeat(feat, feat.description);
        }
      } else if (result is FeatureData) {
        final feat = _convertFeatDataToFeat(result);
        _addFeat(feat, feat.description);
      } else if (result is Feat) {
        _addFeat(result, result.description);
      }
    }
  }

  Feat _convertFeatDataToFeat(FeatureData featData) {
    String name = featData.name;
    String description = featData.description;

    return Feat(
      name: name,
      description: description,
      type: featData.type ?? "Sonstige",
    );
  }

  void _showAddFeatDialog() {
    var newFeat = true;
    _showFeatDialog(Feat(name: '', description: '', type: 'Sonstige'), newFeat);
  }

  void _showFeatDetails(Feat feat) {
    var newFeat = false;
    _showFeatDialog(feat, newFeat);
  }

  void _showFeatDialog(Feat feat, bool newFeat) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController nameController = TextEditingController(
      text: feat.name,
    );
    final TextEditingController descriptionController = TextEditingController(
      text: feat.description,
    );
    String? selectedType = feat.type;

    showDndDialog(
      context: context,
      builder: (dialogContext) {
        String? nameError;
        bool isSaving = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> save() async {
              final trimmedName = nameController.text.trim();
              if (trimmedName.isEmpty) {
                setDialogState(() => nameError = loc.featNameRequired);
                return;
              }
              setDialogState(() {
                nameError = null;
                isSaving = true;
              });
              feat.name = trimmedName;
              feat.type = selectedType;
              try {
                if (newFeat) {
                  await _addFeat(feat, descriptionController.text);
                } else {
                  await _updateFeat(feat, descriptionController.text);
                }
                if (!mounted) return;
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(true);
                }
                showDndSnackBar(this.context, loc.saved);
              } catch (_) {
                if (!mounted) return;
                setDialogState(() => isSaving = false);
                if (dialogContext.mounted) {
                  showDndErrorSnackBar(dialogContext, loc.operationFailed);
                }
              }
            }

            return DndDialog(
              title: loc.editFeat,
              subtitle: newFeat ? null : feat.name,
              iconAsset: DndIcons.star,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    autofocus: newFeat,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (nameError != null) {
                        setDialogState(() => nameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: loc.name,
                      errorText: nameError,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: descriptionController,
                    maxLines: 6,
                    decoration: InputDecoration(labelText: loc.description),
                  ),
                  const SizedBox(height: 14),
                  DndDropdownButtonFormField<String>(
                    dropdownColor: DndPalette.of(context).cardElevated,
                    // ignore: deprecated_member_use
                    value: selectedType,
                    items: [
                      DropdownMenuItem(
                        value: 'Klasse',
                        child: Text(loc.classKey),
                      ),
                      DropdownMenuItem(value: 'Rasse', child: Text(loc.race)),
                      DropdownMenuItem(
                        value: 'Hintergrund',
                        child: Text(loc.background),
                      ),
                      DropdownMenuItem(
                        value: 'F\u00e4higkeiten',
                        child: Text(loc.abilities),
                      ),
                      DropdownMenuItem(
                        value: 'Sonstige',
                        child: Text(loc.other),
                      ),
                    ],
                    decoration: InputDecoration(labelText: loc.type),
                    onChanged: (value) {
                      setDialogState(() => selectedType = value);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: isSaving ? null : save,
                  child: isSaving
                      ? DndCircularProgressIndicator(
                          size: DndSpinnerSize.compact,
                          color: DndPalette.of(context).onGold,
                        )
                      : Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _updateFeat(Feat feat, String description) async {
    final loc = AppLocalizations.of(context)!;
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    await widget.profileManager.updateFeat(
      featName: feat.name,
      description: finalDescription,
      uuid: feat.uuid,
      type: feat.type,
    );
    await _fetchFeats();
  }

  Future<void> _addFeat(Feat feat, String description) async {
    final loc = AppLocalizations.of(context)!;
    final finalDescription = description.isEmpty
        ? loc.nodescription
        : description;

    await widget.profileManager.addFeat(
      featName: feat.name,
      description: finalDescription,
      type: feat.type,
    );
    await _fetchFeats();
  }

  Future<void> _deleteFeat(dynamic uuid) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await widget.profileManager.removeFeat(uuid);
      await _fetchFeats();
      if (mounted) showDndSnackBar(context, loc.deleted);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  List<Widget> _buildNotesFields() {
    final loc = AppLocalizations.of(context)!;
    final supported = widget.profileManager.supportedInfoFields;
    bool sup(String f) => supported.contains(f);

    List<Widget> row2(String fa, Widget a, String fb, Widget b) {
      final items = <Widget>[];
      if (sup(fa)) items.add(Expanded(child: a));
      if (sup(fa) && sup(fb)) items.add(const SizedBox(width: 16));
      if (sup(fb)) items.add(Expanded(child: b));
      if (items.isEmpty) return [];
      return [Row(children: items), const SizedBox(height: 16)];
    }

    List<Widget> big(String f, Widget w) =>
        sup(f) ? [w, const SizedBox(height: 16)] : [];

    List<Widget> always(Widget w) => [w, const SizedBox(height: 16)];

    return <Widget>[
      ...row2(
        Defines.infoRace,
        _buildTextField(loc.folk, raceController, Defines.infoRace),
        Defines.infoOrigin,
        _buildTextField(loc.origin, originController, Defines.infoOrigin),
      ),
      ...row2(
        Defines.infoClass,
        _buildTextField(loc.classKey, classController, Defines.infoClass),
        Defines.infoBackground,
        _buildTextField(
          loc.background,
          backgroundController,
          Defines.infoBackground,
        ),
      ),
      ...row2(
        Defines.infoAge,
        _buildTextField(loc.age, ageController, Defines.infoAge),
        Defines.infoSex,
        _buildTextField(loc.sex, sexController, Defines.infoSex),
      ),
      ...row2(
        Defines.infoHeight,
        _buildTextField(loc.height, heightController, Defines.infoHeight),
        Defines.infoWeight,
        _buildTextField(loc.weight, weightController, Defines.infoWeight),
      ),
      ...row2(
        Defines.infoEyeColour,
        _buildTextField(
          loc.eyecolor,
          eyeColourController,
          Defines.infoEyeColour,
        ),
        Defines.infoHairColour,
        _buildTextField(
          loc.haircolor,
          hairColourController,
          Defines.infoHairColour,
        ),
      ),
      ...row2(
        Defines.infoSkinColour,
        _buildTextField(
          loc.skincolor,
          skinColourController,
          Defines.infoSkinColour,
        ),
        Defines.infoGod,
        _buildTextField(loc.faith, godController, Defines.infoGod),
      ),
      ...row2(
        Defines.infoSize,
        _buildTextField(loc.sizecat, sizeController, Defines.infoSize),
        Defines.infoAlignment,
        _buildTextField(
          loc.alignment,
          alignmentController,
          Defines.infoAlignment,
        ),
      ),
      ...big(
        Defines.infoAppearance,
        _buildLargeTextField(
          loc.look,
          appearanceController,
          Defines.infoAppearance,
          3,
        ),
      ),
      ...big(
        Defines.infoPersonalityTraits,
        _buildLargeTextField(
          loc.personalitytraits,
          personalityTraitsController,
          Defines.infoPersonalityTraits,
          3,
        ),
      ),
      ...big(
        Defines.infoIdeals,
        _buildLargeTextField(
          loc.ideals,
          idealsController,
          Defines.infoIdeals,
          3,
        ),
      ),
      ...big(
        Defines.infoBonds,
        _buildLargeTextField(loc.bonds, bondsController, Defines.infoBonds, 3),
      ),
      ...big(
        Defines.infoFlaws,
        _buildLargeTextField(loc.flaws, flawsController, Defines.infoFlaws, 3),
      ),
      ...big(
        Defines.infoBackstory,
        _buildLargeTextField(
          loc.backstory,
          backStoryController,
          Defines.infoBackstory,
          15,
        ),
      ),
      ...big(
        Defines.infoNotes,
        _buildLargeTextField(
          loc.otherNotes,
          otherNotesController,
          Defines.infoNotes,
          15,
        ),
      ),
      ...always(
        _buildLargeTextFieldProfs(
          loc.armors,
          armorProfController,
          Defines.profArmor,
          3,
        ),
      ),
      ...always(
        _buildLargeTextFieldProfs(
          loc.weapons,
          weaponProfController,
          Defines.profWeaponList,
          3,
        ),
      ),
      ...always(
        _buildLargeTextFieldProfs(
          loc.tools,
          toolsProfController,
          Defines.profTools,
          3,
        ),
      ),
      ...always(
        _buildLargeTextFieldProfs(
          loc.languages,
          languageProfController,
          Defines.profLanguages,
          3,
        ),
      ),
    ];
  }

  Widget _buildFeatsExpansionTiles() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    feats.sort((a, b) => a.uuid.toString().compareTo(b.uuid.toString()));

    String className = classController.text.isEmpty
        ? loc.classKey
        : classController.text;
    String raceName = raceController.text.isEmpty
        ? loc.folk
        : raceController.text;
    String backgroundName = backgroundController.text.isEmpty
        ? loc.background
        : backgroundController.text;

    Map<String, List<Feat>> groupedFeats = {
      className: [],
      raceName: [],
      backgroundName: [],
      loc.abilities: [],
      loc.other: [],
    };

    for (var feat in feats) {
      String groupKey;
      switch (feat.type) {
        case 'Klasse':
          groupKey = className;
          break;
        case 'Rasse':
          groupKey = raceName;
          break;
        case 'Hintergrund':
          groupKey = backgroundName;
          break;
        case 'Fähigkeiten':
          groupKey = loc.abilities;
          break;
        default:
          groupKey = loc.other;
          break;
      }

      groupedFeats[groupKey]!.add(feat);
    }

    return DndCard(
      padding: EdgeInsets.zero,
      accentColor: p.accentYellow,
      child: DndExpansionSection(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: DndIconBadge(
          asset: DndIcons.star,
          size: 36,
          iconSize: 19,
          color: p.accentYellow,
        ),
        title: Text(
          loc.feats,
          style: const TextStyle(
            fontFamily: 'Cinzel',
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          if (feats.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '—',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: p.textMuted,
                  ),
                ),
              ),
            )
          else
            for (final entry in groupedFeats.entries)
              if (entry.value.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                      DndBadge(
                        label: '${entry.value.length}',
                        color: p.accentYellow,
                      ),
                    ],
                  ),
                ),
                for (final feat in entry.value)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: DndIcon(DndIcons.star, size: 18, color: p.gold),
                    title: Text(
                      feat.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: _canEditExtras
                        ? IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              color: p.textSecondary,
                              size: 19,
                            ),
                            tooltip: loc.delete,
                            onPressed: () =>
                                _showDeleteConfirmationDialog(feat),
                          )
                        : null,
                    onTap: () => _canEditExtras
                        ? _showFeatDetails(feat)
                        : _showFeatDetailsReadOnly(feat),
                  ),
              ],
        ],
      ),
    );
  }

  void _showFeatDetailsReadOnly(Feat feat) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    showDndDialog(
      context: context,
      builder: (context) => DndDialog(
        title: feat.name,
        subtitle: feat.type,
        iconAsset: DndIcons.star,
        content: Text(
          feat.description.isNotEmpty ? feat.description : loc.nodescription,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            height: 1.5,
            color: p.textSecondary,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(loc.close),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog(Feat feat) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.confirmdelete,
      message: loc.confirmItemDelete(feat.name),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.star,
      destructive: true,
    );
    if (confirmed) {
      _deleteFeat(feat.uuid!);
    }
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    String field,
  ) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) => _onFieldChanged(field, value),
    );
  }

  Widget _buildLargeTextField(
    String label,
    TextEditingController controller,
    String field,
    int maxLines,
  ) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      maxLines: maxLines,
      onChanged: (value) => _onFieldChanged(field, value),
    );
  }

  Widget _buildLargeTextFieldProfs(
    String label,
    TextEditingController controller,
    String field,
    int maxLines,
  ) {
    return TextField(
      controller: controller,
      enabled: _canEditExtras,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      maxLines: maxLines,
      onChanged: (value) => _onFieldChangedProfs(field, value),
    );
  }
}
