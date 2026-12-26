import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_provenance_ui.dart';
import 'package:dnd/views/wiki_view.dart';
import 'package:dnd/widgets/dnd_autocomplete_field.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_expandable.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class ProfileFeat {
  String name;
  String description;
  Object? uuid;
  String? type;

  ProfileFeat({
    required this.name,
    required this.description,
    this.uuid,
    required this.type,
  });
}

class CharacterProfilePage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser wikiParser;

  const CharacterProfilePage({
    super.key,
    required this.profileManager,
    required this.wikiParser,
  });

  @override
  CharacterProfilePageState createState() => CharacterProfilePageState();
}

class CharacterProfilePageState extends State<CharacterProfilePage> {
  final DndSaveController _saveController = DndSaveController();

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

  final TextEditingController armorProfController = TextEditingController();
  final TextEditingController weaponProfController = TextEditingController();
  final TextEditingController toolsProfController = TextEditingController();
  final TextEditingController languageProfController = TextEditingController();

  bool _loading = true;
  List<String> _raceOptions = [];
  List<String> _classOptions = [];
  List<String> _backgroundOptions = [];
  Map<String, String> _raceOptionValues = {};
  Map<String, String> _classOptionValues = {};
  Map<String, String> _backgroundOptionValues = {};
  List<FeatData> featsData = [];
  final List<ProfileFeat> feats = [];

  bool get _canEditExtras => !widget.profileManager.isReadOnly;

  List<String> _sizeOptions(String lang) {
    if (lang == 'de') {
      return const [
        '',
        'Winzig',
        'Klein',
        'Mittelgroß',
        'Groß',
        'Riesig',
        'Gigantisch',
      ];
    }
    return const ['', 'Tiny', 'Small', 'Medium', 'Large', 'Huge', 'Gargantuan'];
  }

  List<String> _alignmentOptions(String lang) {
    if (lang == 'de') {
      return const [
        'Rechtschaffen Gut',
        'Neutral Gut',
        'Chaotisch Gut',
        'Rechtschaffen Neutral',
        'Neutral',
        'Chaotisch Neutral',
        'Rechtschaffen Böse',
        'Neutral Böse',
        'Chaotisch Böse',
      ];
    }
    return const [
      'Lawful Good',
      'Neutral Good',
      'Chaotic Good',
      'Lawful Neutral',
      'Neutral',
      'Chaotic Neutral',
      'Lawful Evil',
      'Neutral Evil',
      'Chaotic Evil',
    ];
  }

  UnitSystem _lastUnits = appUnits.value;

  @override
  void initState() {
    super.initState();
    _lastUnits = appUnits.value;
    appUnits.addListener(_handleUnitsChanged);
    _loadData();
    _loadWikiSuggestions();
  }

  void _handleUnitsChanged() {
    if (!mounted) return;
    final next = appUnits.value;
    if (next != _lastUnits) {
      final old = _lastUnits;
      _lastUnits = next;
      final heightRaw = canonicalHeightFromInput(
        heightController.text,
        units: old,
      );
      heightController.text = formatProfileHeight(heightRaw, units: next);
      final weightRaw = canonicalWeightFromInput(
        weightController.text,
        units: old,
      );
      weightController.text = formatDndWeight(weightRaw, units: next) ?? '';
    }
    setState(() {});
  }

  @override
  void dispose() {
    appUnits.removeListener(_handleUnitsChanged);
    _saveController.dispose();
    for (final controller in [
      raceController,
      classController,
      originController,
      backgroundController,
      personalityTraitsController,
      idealsController,
      bondsController,
      flawsController,
      ageController,
      godController,
      heightController,
      weightController,
      sexController,
      alignmentController,
      sizeController,
      eyeColourController,
      hairColourController,
      skinColourController,
      appearanceController,
      backStoryController,
      armorProfController,
      weaponProfController,
      toolsProfController,
      languageProfController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadWikiSuggestions() async {
    try {
      final races = await widget.wikiParser.races;
      final classes = await widget.wikiParser.classes;
      final backgrounds = await widget.wikiParser.backgrounds;
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      List<String> optionsFor(List<dynamic> entries) => [
        for (final entry in entries) wikiPickerLabel(entry, entries, loc),
      ];
      Map<String, String> valuesFor(List<dynamic> entries) {
        final loc = AppLocalizations.of(context)!;
        return {
          for (final entry in entries)
            wikiPickerLabel(entry, entries, loc): wikiEntryName(entry),
        };
      }

      setState(() {
        _raceOptions = optionsFor(races);
        _classOptions = optionsFor(classes);
        _backgroundOptions = optionsFor(backgrounds);
        _raceOptionValues = valuesFor(races);
        _classOptionValues = valuesFor(classes);
        _backgroundOptionValues = valuesFor(backgrounds);
      });
    } catch (_) {
      // Suggestions are optional; fields remain editable without them.
    }
  }

  Future<void> _loadData() async {
    try {
      final result = await widget.profileManager.getProfileInfo();
      final profs = await widget.profileManager.getProficiencies();
      if (!mounted) return;
      if (result.isNotEmpty) {
        final data = result.first;
        raceController.text = data[Defines.infoRace] ?? '';
        classController.text = data[Defines.infoClass] ?? '';
        originController.text = data[Defines.infoOrigin] ?? '';
        backgroundController.text = data[Defines.infoBackground] ?? '';
        personalityTraitsController.text =
            data[Defines.infoPersonalityTraits] ?? '';
        idealsController.text = data[Defines.infoIdeals] ?? '';
        bondsController.text = data[Defines.infoBonds] ?? '';
        flawsController.text = data[Defines.infoFlaws] ?? '';
        ageController.text = data[Defines.infoAge] ?? '';
        godController.text = data[Defines.infoGod] ?? '';
        sizeController.text = data[Defines.infoSize] ?? '';
        heightController.text = formatProfileHeight(
          (data[Defines.infoHeight] ?? '').toString(),
        );
        weightController.text =
            formatDndWeight((data[Defines.infoWeight] ?? '').toString()) ?? '';
        sexController.text = data[Defines.infoSex] ?? '';
        alignmentController.text = data[Defines.infoAlignment] ?? '';
        eyeColourController.text = data[Defines.infoEyeColour] ?? '';
        hairColourController.text = data[Defines.infoHairColour] ?? '';
        skinColourController.text = data[Defines.infoSkinColour] ?? '';
        appearanceController.text = data[Defines.infoAppearance] ?? '';
        backStoryController.text = data[Defines.infoBackstory] ?? '';
      }
      if (profs.isNotEmpty) {
        final data = profs.first;
        armorProfController.text = data[Defines.profArmor] ?? '';
        weaponProfController.text = data[Defines.profWeaponList] ?? '';
        toolsProfController.text = data[Defines.profTools] ?? '';
        languageProfController.text = data[Defines.profLanguages] ?? '';
      }
      setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
    await _fetchFeats();
  }

  void _onFieldChanged(String field, String value) {
    var stored = value;
    if (field == Defines.infoHeight) {
      stored = canonicalHeightFromInput(value);
    } else if (field == Defines.infoWeight) {
      stored = canonicalWeightFromInput(value);
    }
    _saveController.save(
      () =>
          widget.profileManager.updateProfileInfo(field: field, value: stored),
    );
  }

  void _onProficiencyChanged(String field, String value) {
    if (!_canEditExtras) return;
    _saveController.save(
      () =>
          widget.profileManager.updateProficiencies(field: field, value: value),
    );
  }

  InputDecoration _fieldDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DndRadius.md),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required String field,
    String? hint,
    int maxLines = 1,
    int minLines = 1,
    ValueChanged<String>? onChanged,
    bool enabled = true,
    bool expandable = false,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      maxLines: expandable ? null : maxLines,
      minLines: expandable ? null : minLines,
      expands: expandable,
      keyboardType: maxLines > 1 || expandable
          ? TextInputType.multiline
          : TextInputType.text,
      textAlignVertical: maxLines > 1 || expandable
          ? TextAlignVertical.top
          : null,
      onChanged: onChanged ?? (value) => _onFieldChanged(field, value),
      decoration: _fieldDecoration(label, hint: hint),
    );
  }

  Widget _autocompleteField({
    required TextEditingController controller,
    required String label,
    required String field,
    required List<String> options,
    Map<String, String>? optionValues,
    bool enabled = true,
  }) {
    return DndAutocompleteField(
      controller: controller,
      label: label,
      options: options,
      enabled: enabled,
      valueSelector: optionValues == null
          ? null
          : (label) => optionValues[label] ?? label,
      onChanged: (value) => _onFieldChanged(field, value),
    );
  }

  Widget _buildResponsiveGrid(
    BuildContext context,
    List<Widget> fields, {
    double breakpoint = 640,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= breakpoint;
        const spacing = 12.0;
        final width = twoColumns
            ? (constraints.maxWidth - spacing) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final field in fields) SizedBox(width: width, child: field),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    if (_loading) {
      return Scaffold(
        appBar: DndAppBar(
          title: loc.characterProfile,
          iconAsset: DndIcons.character,
        ),
        body: const DndBackdrop(child: Center(child: DndLoadingState())),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: DndAppBar(
          title: loc.characterProfile,
          iconAsset: DndIcons.character,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: DndAutoSaveIndicator(controller: _saveController),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(54),
            child: TabBar(
              isScrollable: false,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              tabs: [
                _profileTab(loc.profileDetailsTab, DndIcons.person, p),
                _profileTab(loc.profileAppearanceTab, DndIcons.star, p),
                _profileTab(loc.profilePersonalityTab, DndIcons.inspiration, p),
                _profileTab(loc.profileBiographyTab, DndIcons.adventureBook, p),
              ],
            ),
          ),
        ),
        body: DndBackdrop(
          child: TabBarView(
            children: [
              _buildDetailsTab(context),
              _buildAppearanceTab(context),
              _buildPersonalityTab(context),
              _buildBiographyTab(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileTab(String label, String icon, DndPalette p) {
    return Tab(
      height: 50,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DndIcon(icon, size: 16, color: p.gold),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1),
            ),
          ),
        ],
      ),
    );
  }

  bool _supports(String field) =>
      widget.profileManager.supportedInfoFields.contains(field);

  Widget _tabScroll(BuildContext context, Widget child) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: child,
        ),
      ),
    );
  }

  Widget _buildDetailsTab(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode.toLowerCase();
    final enabled = _canEditExtras;

    final detailFields = <Widget>[
      if (_supports(Defines.infoRace))
        _autocompleteField(
          controller: raceController,
          label: loc.folk,
          field: Defines.infoRace,
          options: _raceOptions,
          optionValues: _raceOptionValues,
          enabled: enabled,
        ),
      if (_supports(Defines.infoClass))
        _autocompleteField(
          controller: classController,
          label: loc.classKey,
          field: Defines.infoClass,
          options: _classOptions,
          optionValues: _classOptionValues,
          enabled: enabled,
        ),
      if (_supports(Defines.infoBackground))
        _autocompleteField(
          controller: backgroundController,
          label: loc.background,
          field: Defines.infoBackground,
          options: _backgroundOptions,
          optionValues: _backgroundOptionValues,
          enabled: enabled,
        ),
      if (_supports(Defines.infoOrigin))
        _textField(
          controller: originController,
          label: loc.origin,
          field: Defines.infoOrigin,
          enabled: enabled,
        ),
      if (_supports(Defines.infoAge))
        _textField(
          controller: ageController,
          label: loc.age,
          field: Defines.infoAge,
          enabled: enabled,
        ),
      if (_supports(Defines.infoSex))
        _autocompleteField(
          controller: sexController,
          label: loc.sex,
          field: Defines.infoSex,
          options: lang == 'de'
              ? const ['Weiblich', 'Männlich', 'Divers']
              : const ['Female', 'Male', 'Non-binary'],
          enabled: enabled,
        ),
      if (_supports(Defines.infoAlignment))
        _autocompleteField(
          controller: alignmentController,
          label: loc.alignment,
          field: Defines.infoAlignment,
          options: _alignmentOptions(lang),
          enabled: enabled,
        ),
    ];

    return _tabScroll(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DndCard(
            padding: const EdgeInsets.all(14),
            child: detailFields.isEmpty
                ? Text(loc.nodescription, style: TextStyle(color: p.textMuted))
                : _buildResponsiveGrid(context, detailFields),
          ),
          const SizedBox(height: 22),
          DndSectionHeader(
            title: loc.profileProficiencies,
            iconAsset: DndIcons.proficiencyProficient,
          ),
          const SizedBox(height: 10),
          DndCard(
            padding: const EdgeInsets.all(14),
            child: _buildResponsiveGrid(context, [
              _textField(
                controller: armorProfController,
                label: loc.armors,
                field: Defines.profArmor,
                maxLines: 3,
                enabled: enabled,
                onChanged: (value) =>
                    _onProficiencyChanged(Defines.profArmor, value),
              ),
              _textField(
                controller: weaponProfController,
                label: loc.weapons,
                field: Defines.profWeaponList,
                maxLines: 3,
                enabled: enabled,
                onChanged: (value) =>
                    _onProficiencyChanged(Defines.profWeaponList, value),
              ),
              _textField(
                controller: toolsProfController,
                label: loc.tools,
                field: Defines.profTools,
                maxLines: 3,
                enabled: enabled,
                onChanged: (value) =>
                    _onProficiencyChanged(Defines.profTools, value),
              ),
              _textField(
                controller: languageProfController,
                label: loc.languages,
                field: Defines.profLanguages,
                maxLines: 3,
                enabled: enabled,
                onChanged: (value) =>
                    _onProficiencyChanged(Defines.profLanguages, value),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          _buildFeatsCard(context),
        ],
      ),
    );
  }

  Widget _buildAppearanceTab(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode.toLowerCase();
    final enabled = _canEditExtras;
    return _tabScroll(
      context,
      DndCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildResponsiveGrid(context, [
              if (_supports(Defines.infoHeight))
                _textField(
                  controller: heightController,
                  label: loc.height,
                  hint: lengthUnitSymbol() == 'm' ? 'cm' : 'ft/in',
                  field: Defines.infoHeight,
                  enabled: enabled,
                ),
              if (_supports(Defines.infoWeight))
                _textField(
                  controller: weightController,
                  label: loc.weight,
                  hint: weightUnitSymbol(),
                  field: Defines.infoWeight,
                  enabled: enabled,
                ),
              if (_supports(Defines.infoSize))
                _autocompleteField(
                  controller: sizeController,
                  label: loc.sizecat,
                  field: Defines.infoSize,
                  options: _sizeOptions(lang),
                  enabled: enabled,
                ),
              if (_supports(Defines.infoEyeColour))
                _textField(
                  controller: eyeColourController,
                  label: loc.eyecolor,
                  field: Defines.infoEyeColour,
                  enabled: enabled,
                ),
              if (_supports(Defines.infoHairColour))
                _textField(
                  controller: hairColourController,
                  label: loc.haircolor,
                  field: Defines.infoHairColour,
                  enabled: enabled,
                ),
              if (_supports(Defines.infoSkinColour))
                _textField(
                  controller: skinColourController,
                  label: loc.skincolor,
                  field: Defines.infoSkinColour,
                  enabled: enabled,
                ),
              if (_supports(Defines.infoGod))
                _textField(
                  controller: godController,
                  label: loc.faith,
                  field: Defines.infoGod,
                  enabled: enabled,
                ),
            ]),
            const SizedBox(height: 14),
            if (_supports(Defines.infoAppearance))
              TextField(
                controller: appearanceController,
                enabled: enabled,
                maxLines: 8,
                onChanged: (value) =>
                    _onFieldChanged(Defines.infoAppearance, value),
                decoration: _fieldDecoration(
                  loc.look,
                  hint: loc.profileAppearanceHint,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalityTab(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final enabled = _canEditExtras;
    return _tabScroll(
      context,
      DndCard(
        padding: const EdgeInsets.all(14),
        child: _buildResponsiveGrid(context, [
          if (_supports(Defines.infoPersonalityTraits))
            _textField(
              controller: personalityTraitsController,
              label: loc.personalitytraits,
              field: Defines.infoPersonalityTraits,
              hint: loc.profilePersonalityTraitsHint,
              maxLines: 6,
              enabled: enabled,
            ),
          if (_supports(Defines.infoIdeals))
            _textField(
              controller: idealsController,
              label: loc.ideals,
              field: Defines.infoIdeals,
              hint: loc.profileIdealsHint,
              maxLines: 6,
              enabled: enabled,
            ),
          if (_supports(Defines.infoBonds))
            _textField(
              controller: bondsController,
              label: loc.bonds,
              field: Defines.infoBonds,
              hint: loc.profileBondsHint,
              maxLines: 6,
              enabled: enabled,
            ),
          if (_supports(Defines.infoFlaws))
            _textField(
              controller: flawsController,
              label: loc.flaws,
              field: Defines.infoFlaws,
              hint: loc.profileFlawsHint,
              maxLines: 6,
              enabled: enabled,
            ),
        ]),
      ),
    );
  }

  Widget _buildBiographyTab(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final enabled = _canEditExtras;
    if (!_supports(Defines.infoBackstory)) {
      return DndEmptyState(
        iconAsset: DndIcons.adventureBook,
        title: loc.profileBiographyTab,
        message: loc.nodescription,
      );
    }
    return _tabScroll(
      context,
      DndCard(
        padding: const EdgeInsets.all(14),
        child: TextField(
          controller: backStoryController,
          enabled: enabled,
          minLines: 14,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          textAlignVertical: TextAlignVertical.top,
          onChanged: (value) => _onFieldChanged(Defines.infoBackstory, value),
          decoration: _fieldDecoration(
            loc.profileBiographyTab,
            hint: loc.profileBiographyHint,
          ),
        ),
      ),
    );
  }

  // ---- Feats (preserved from the previous Notes page) ----

  Future<void> _fetchFeats() async {
    try {
      featsData = await widget.wikiParser.feats;
      final fetchedFeats = await widget.profileManager.getFeats();
      if (!mounted) return;
      setState(() {
        feats.clear();
        for (final feat in fetchedFeats) {
          feats.add(
            ProfileFeat(
              name: feat['featname'] ?? '',
              description: feat['description'] ?? '',
              uuid: feat['ID'],
              type: feat['type'],
            ),
          );
        }
        feats.sort((a, b) => a.uuid.toString().compareTo(b.uuid.toString()));
      });
    } catch (_) {
      // Feats remain editable through the add action even if loading fails.
    }
  }

  Future<void> _navigateToWiki() async {
    final result = await DndNavigator.push<dynamic>(
      context,
      (context) => WikiPage(wikiParser: widget.wikiParser, importFeat: true),
    );
    if (result == null || !mounted) return;
    if (result is List<FeatureData>) {
      for (final featData in result) {
        final feat = _convertFeatDataToFeat(featData);
        await _addFeat(feat, feat.description);
      }
    } else if (result is FeatureData) {
      final feat = _convertFeatDataToFeat(result);
      await _addFeat(feat, feat.description);
    } else if (result is ProfileFeat) {
      await _addFeat(result, result.description);
    }
  }

  ProfileFeat _convertFeatDataToFeat(FeatureData featData) {
    return ProfileFeat(
      name: featData.name,
      description: featData.description,
      type: featData.type ?? 'Sonstige',
    );
  }

  void _showAddFeatDialog() {
    _showFeatDialog(
      ProfileFeat(name: '', description: '', type: 'Sonstige'),
      true,
    );
  }

  void _showFeatDetails(ProfileFeat feat) {
    _showFeatDialog(feat, false);
  }

  void _showFeatDialog(ProfileFeat feat, bool newFeat) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final nameController = TextEditingController(text: feat.name);
    final descriptionController = TextEditingController(text: feat.description);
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
                    dropdownColor: p.cardElevated,
                    initialValue: selectedType,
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
                        value: 'Fähigkeiten',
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
                          color: p.onGold,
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

  Future<void> _updateFeat(ProfileFeat feat, String description) async {
    final loc = AppLocalizations.of(context)!;
    await widget.profileManager.updateFeat(
      featName: feat.name,
      description: description.isEmpty ? loc.nodescription : description,
      uuid: feat.uuid,
      type: feat.type,
    );
    await _fetchFeats();
  }

  Future<void> _addFeat(ProfileFeat feat, String description) async {
    final loc = AppLocalizations.of(context)!;
    await widget.profileManager.addFeat(
      featName: feat.name,
      description: description.isEmpty ? loc.nodescription : description,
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

  Widget _buildFeatsCard(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    feats.sort((a, b) => a.uuid.toString().compareTo(b.uuid.toString()));

    final className = classController.text.isEmpty
        ? loc.classKey
        : classController.text;
    final raceName = raceController.text.isEmpty
        ? loc.folk
        : raceController.text;
    final backgroundName = backgroundController.text.isEmpty
        ? loc.background
        : backgroundController.text;

    final groupedFeats = <String, List<ProfileFeat>>{
      className: [],
      raceName: [],
      backgroundName: [],
      loc.abilities: [],
      loc.other: [],
    };
    for (final feat in feats) {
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
      }
      groupedFeats[groupKey]!.add(feat);
    }

    return DndCard(
      padding: EdgeInsets.zero,
      accentColor: p.accentYellow,
      child: DndExpansionSection(
        initiallyExpanded: false,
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
        trailing: _canEditExtras
            ? PopupMenuButton<String>(
                popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                tooltip: loc.moreActions,
                icon: Icon(Icons.add_rounded, color: p.gold),
                onSelected: (value) {
                  if (value == 'add') {
                    _showAddFeatDialog();
                  } else if (value == 'wiki') {
                    _navigateToWiki();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'add',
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
                  if (featsData.isNotEmpty)
                    PopupMenuItem(
                      value: 'wiki',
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
                ],
              )
            : null,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          if (feats.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  loc.noFeatsYet,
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
                            onPressed: () => _showDeleteFeatDialog(feat),
                          )
                        : null,
                    onTap: _canEditExtras
                        ? () => _showFeatDetails(feat)
                        : () => _showFeatDetailsReadOnly(feat),
                  ),
              ],
        ],
      ),
    );
  }

  void _showFeatDetailsReadOnly(ProfileFeat feat) {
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

  Future<void> _showDeleteFeatDialog(ProfileFeat feat) async {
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
    if (confirmed == true) {
      await _deleteFeat(feat.uuid!);
    }
  }
}
