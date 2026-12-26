import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/creator/character_draft.dart';
import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';

String _localizedCreatorSourceTitle(AppLocalizations loc, String title) {
  if (title == 'Race') return loc.race;
  if (title == 'Background') return loc.background;
  if (title == 'Origin') return loc.creatorStepOrigin;
  final match = RegExp(r'^(.*) Spells$').firstMatch(title);
  if (match != null) return loc.creatorClassSpellsTitle(match.group(1)!);
  return title;
}

class CharacterCreatorPage extends StatefulWidget {
  final WikiParser wikiParser;
  final ProfileManager profileManager;

  const CharacterCreatorPage({
    super.key,
    required this.wikiParser,
    required this.profileManager,
  });

  @override
  State<CharacterCreatorPage> createState() => _CharacterCreatorPageState();
}

class _CharacterCreatorPageState extends State<CharacterCreatorPage> {
  CharacterDraft? _draft;
  bool _loading = true;
  Object? _loadError;
  bool _isSaving = false;
  bool _identityAttempted = false;
  bool _stepAttempted = false;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _nameController = TextEditingController();
  final Map<String, TextEditingController> _customScoreControllers = {};
  CreatorStepId? _lastStep;
  int? _lastStepIndex;
  bool _stepForward = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _draft?.removeListener(_onDraftChanged);
    _draft?.disposeDraft();
    _scrollController.dispose();
    _nameController.dispose();
    for (final c in _customScoreControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        widget.wikiParser.feats,
        widget.wikiParser.spells,
        widget.wikiParser.items,
      ]);
      final old = _draft;
      if (old != null) old.removeListener(_onDraftChanged);
      final draft = CharacterDraft(
        allFeats: results[0] as List<FeatData>,
        allSpells: results[1] as List<SpellData>,
        allItems: results[2] as List<ItemData>,
        existingProfileNames: widget.profileManager.profiles.map((p) => p.name),
      );
      draft.addListener(_onDraftChanged);
      if (!mounted) return;
      setState(() {
        _draft = draft;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e;
      });
    }
  }

  void _onDraftChanged() {
    if (!mounted) return;
    final nextStep = _draft?.currentStep;
    if (_lastStep != nextStep) {
      final nextIndex = _draft?.currentStepIndex;
      if (_lastStepIndex != null && nextIndex != null) {
        _stepForward = nextIndex >= _lastStepIndex!;
      } else {
        _stepForward = true;
      }
      _lastStep = nextStep;
      _lastStepIndex = nextIndex;
      _stepAttempted = false;
      _identityAttempted = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
    }
    setState(() {});
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: DndMotion.durationFor(context, DndMotion.short),
        curve: DndMotion.standardCurve,
      );
    }
  }

  // -------------------------------------------------------------------------
  // Dialogs and navigation
  // -------------------------------------------------------------------------

  String _stepTitle(AppLocalizations loc, CreatorStepId step) {
    switch (step) {
      case CreatorStepId.identity:
        return loc.creatorStepIdentity;
      case CreatorStepId.origin:
        return loc.creatorStepOrigin;
      case CreatorStepId.feat:
        return loc.creatorStepFeat;
      case CreatorStepId.abilities:
        return loc.creatorStepAbilities;
      case CreatorStepId.skills:
        return loc.creatorStepSkills;
      case CreatorStepId.spells:
        return loc.creatorStepSpells;
      case CreatorStepId.equipment:
        return loc.creatorStepEquipment;
      case CreatorStepId.hitPoints:
        return loc.creatorStepHitPoints;
      case CreatorStepId.review:
        return loc.creatorStepReview;
    }
  }

  Future<bool> _confirmExit() async {
    final draft = _draft;
    if (draft == null || !draft.isDirty) return true;
    final loc = AppLocalizations.of(context)!;
    final result = await showDndDialog<bool>(
      context: context,
      builder: (context) => DndDialog(
        title: loc.exitCharacterCreator,
        content: Text(loc.exitConfirmationMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.no),
          ),
          FilledButton(
            key: const ValueKey('creator-exit-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.yes),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _exitCreator() async {
    if (_isSaving) return;
    if (await _confirmExit() && mounted) Navigator.of(context).pop();
  }

  Future<void> _handleBack() async {
    if (_isSaving) return;
    final draft = _draft;
    if (draft == null) return;
    if (draft.isFirstStep) {
      await _exitCreator();
    } else {
      draft.goBack();
    }
  }

  Future<void> _handleInvalidationRequest(
    Future<List<CreatorStepId>> Function() request,
  ) async {
    final draft = _draft!;
    final affected = await request();
    if (!mounted || affected.isEmpty || !draft.hasPendingChange) return;
    final loc = AppLocalizations.of(context)!;
    final labels = affected.map((s) => '• ${_stepTitle(loc, s)}').join('\n');
    final confirmed = await showDndDialog<bool>(
      context: context,
      builder: (context) => DndDialog(
        key: const ValueKey('creator-invalidation-dialog'),
        title: loc.creatorInvalidationTitle,
        content: Text(loc.creatorInvalidationMessage(labels)),
        actions: [
          TextButton(
            key: const ValueKey('creator-invalidation-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            key: const ValueKey('creator-invalidation-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(loc.creatorReplace),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      draft.confirmPendingChange();
    } else {
      draft.cancelPendingChange();
    }
  }

  void _showValidationMessage(String message) {
    if (!mounted) return;
    showDndErrorSnackBar(context, message);
  }

  Future<void> _onContinue() async {
    final draft = _draft;
    if (draft == null) return;
    if (!draft.canContinueCurrent) {
      final loc = AppLocalizations.of(context)!;
      setState(() {
        _stepAttempted = true;
        if (draft.currentStep == CreatorStepId.identity) {
          _identityAttempted = true;
        }
      });
      final msg = _validationMessage(loc, draft);
      _showValidationMessage(msg ?? loc.completeallsteps);
      return;
    }
    if (draft.currentStep == CreatorStepId.abilities) {
      final affected = draft.previewAbilityInvalidation();
      if (affected.isNotEmpty) {
        final loc = AppLocalizations.of(context)!;
        final labels = affected
            .map((s) => '• ${_stepTitle(loc, s)}')
            .join('\n');
        final confirmed = await showDndDialog<bool>(
          context: context,
          builder: (context) => DndDialog(
            key: const ValueKey('creator-invalidation-dialog'),
            title: loc.creatorInvalidationTitle,
            content: Text(loc.creatorInvalidationMessage(labels)),
            actions: [
              TextButton(
                key: const ValueKey('creator-invalidation-cancel'),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(loc.cancel),
              ),
              FilledButton(
                key: const ValueKey('creator-invalidation-confirm'),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(loc.creatorReplace),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        draft.clearDownstreamSteps(affected);
      }
    }
    draft.goNext();
  }

  String? _validationMessage(AppLocalizations loc, CharacterDraft draft) {
    switch (draft.currentStep) {
      case CreatorStepId.identity:
        final err = draft.nameError;
        if (err == 'nameRequired') return loc.nameRequired;
        if (err == 'nameTooLong') return loc.creatorNameTooLong;
        if (err == 'nameExists') return loc.creatorCharacterExists;
        return null;
      case CreatorStepId.origin:
        return _originErrorMessage(loc, draft);
      case CreatorStepId.abilities:
        return _abilityErrorText(loc, draft.abilityError);
      case CreatorStepId.skills:
        return loc.creatorSkillsRequiredHint;
      case CreatorStepId.spells:
        return loc.creatorSpellRequiredHint;
      case CreatorStepId.equipment:
        final issues = draft.equipmentIssues;
        if (issues.isNotEmpty) {
          final p = draft.flexiblePrompts.firstWhere(
            (p) => p.selected.length != p.flexible.count,
            orElse: () => draft.flexiblePrompts.first,
          );
          return loc.creatorFlexibleIncomplete(
            p.flexible.count,
            p.flexible.label,
          );
        }
        return null;
      case CreatorStepId.hitPoints:
        return _hpErrorText(loc, draft.hpError);
      default:
        return null;
    }
  }

  String? _originErrorMessage(AppLocalizations loc, CharacterDraft draft) {
    if (draft.race == null) return loc.creatorOriginNeedsSpecies;
    if (draft.classData == null) return loc.creatorOriginNeedsClass;
    if (draft.background == null) return loc.creatorOriginNeedsBackground;
    return null;
  }

  String _reviewErrorMessage(AppLocalizations loc, CharacterDraft draft) {
    if (draft.nameError != null) {
      switch (draft.nameError) {
        case 'nameTooLong':
          return loc.creatorNameTooLong;
        case 'nameExists':
          return loc.creatorCharacterExists;
        default:
          return loc.nameRequired;
      }
    }
    final originError = _originErrorMessage(loc, draft);
    if (originError != null) return originError;
    if (!draft.abilitiesValid) {
      return _abilityErrorText(loc, draft.abilityError) ?? loc.completeallsteps;
    }
    if (!draft.skillsValid) return loc.creatorSkillsRequiredHint;
    if (!draft.spellsValid) return loc.creatorSpellRequiredHint;
    if (!draft.equipmentValid) {
      final issues = draft.equipmentIssues;
      if (issues.isNotEmpty) {
        final prompt = draft.flexiblePrompts.firstWhere(
          (p) => p.selected.length != p.flexible.count,
          orElse: () => draft.flexiblePrompts.first,
        );
        return loc.creatorFlexibleIncomplete(
          prompt.flexible.count,
          prompt.flexible.label,
        );
      }
    }
    if (!draft.hpValid) {
      return _hpErrorText(loc, draft.hpError) ?? loc.creatorHpInvalid;
    }
    return loc.completeallsteps;
  }

  String? _abilityErrorText(AppLocalizations loc, String? key) {
    switch (key) {
      case 'abilityStandardInvalid':
        return loc.creatorAbilityStandardInvalid;
      case 'abilityPointBuyInvalid':
        return loc.creatorAbilityPointBuyInvalid;
      case 'abilityRolledInvalid':
        return loc.creatorAbilityRolledInvalid;
      case 'abilityCustomInvalid':
        return loc.creatorAbilityCustomInvalid;
      case 'abilityBonusAssignmentsRequired':
        return loc.creatorAbilityBonusAssignmentsRequired;
      case 'abilityFeatBonusesRequired':
        return loc.creatorAbilityFeatBonusesRequired;
      default:
        return null;
    }
  }

  String? _hpErrorText(AppLocalizations loc, String? key) {
    switch (key) {
      case 'hpCustomInvalid':
        return loc.creatorHpCustomInvalid;
      case 'hpRollInvalid':
        return loc.creatorHpRollInvalid;
      case 'hpInvalid':
        return loc.creatorHpInvalid;
      default:
        return null;
    }
  }

  Future<void> _onCreate() async {
    if (_isSaving) return;
    final draft = _draft!;
    final loc = AppLocalizations.of(context)!;
    if (!draft.canCreate) {
      _showValidationMessage(_reviewErrorMessage(loc, draft));
      return;
    }
    final request = draft.buildRequest();
    if (request == null) return;
    setState(() => _isSaving = true);
    try {
      final createdId = await widget.profileManager.createCharacterFromRequest(
        request,
      );
      if (!mounted) return;
      Navigator.of(context).pop(createdId);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final duplicate = e.toString().contains('duplicate_name');
      _showValidationMessage(
        duplicate ? loc.creatorCharacterExists : loc.creatorSaveFailed,
      );
    }
  }

  Future<void> _showStepOverview() async {
    final draft = _draft!;
    final loc = AppLocalizations.of(context)!;
    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final p = DndPalette.of(sheetContext);
        final steps = draft.visibleSteps;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.75,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              children: [
                Text(
                  loc.creatorStepOverviewTitle,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final step in steps)
                  Builder(
                    builder: (context) {
                      final done = draft.completedSteps.contains(step);
                      final current = draft.currentStep == step;
                      final reachable = draft.isStepReachable(step);
                      return ListTile(
                        key: ValueKey('creator-overview-${step.name}'),
                        enabled: reachable && !current,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          done
                              ? Icons.check_circle_rounded
                              : current
                              ? Icons.radio_button_checked_rounded
                              : reachable
                              ? Icons.radio_button_unchecked_rounded
                              : Icons.lock_outline_rounded,
                          color: done
                              ? p.success
                              : current
                              ? p.gold
                              : p.textMuted,
                        ),
                        title: Text(_stepTitle(loc, step)),
                        subtitle: Text(
                          done
                              ? (draft.skippedOptional.contains(step)
                                    ? loc.creatorStepSkipped
                                    : loc.creatorStepCompleted)
                              : current
                              ? loc.creatorStepCurrent
                              : reachable
                              ? loc.creatorChoose
                              : loc.creatorStepLocked,
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        trailing: draft.isOptionalStep(step)
                            ? DndBadge(label: loc.creatorOptional)
                            : null,
                        onTap: reachable && !current
                            ? () {
                                Navigator.of(sheetContext).pop();
                                draft.goToStep(step);
                              }
                            : null,
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final draft = _draft;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) await _handleBack();
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: loc.characterCreator,
          iconAsset: DndIcons.character,
          leading: IconButton(
            key: const ValueKey('creator-back'),
            tooltip: loc.creatorBack,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _isSaving ? null : _handleBack,
          ),
          actions: [
            Tooltip(
              message: loc.exitCharacterCreator,
              child: TextButton(
                key: const ValueKey('creator-exit'),
                onPressed: _isSaving ? null : _exitCreator,
                child: Text(loc.close),
              ),
            ),
          ],
        ),
        body: DndBackdrop(
          child: DndStateSwitcher(
            child: _loading
                ? const DndLoadingState(key: ValueKey('creator-loading'))
                : _loadError != null
                ? Center(
                    key: const ValueKey('creator-load-error'),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(loc.operationFailed),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _load,
                            child: Text(loc.retry),
                          ),
                        ],
                      ),
                    ),
                  )
                : draft == null
                ? const SizedBox.shrink()
                : KeyedSubtree(
                    key: const ValueKey('creator-content'),
                    child: _buildScrollBody(context, loc, draft),
                  ),
          ),
        ),
        bottomNavigationBar: _loading || _loadError != null || draft == null
            ? null
            : _buildFooter(context, loc, draft),
      ),
    );
  }

  Widget _buildScrollBody(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
  ) {
    final p = DndPalette.of(context);
    final step = draft.currentStep;
    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProgressHeader(context, loc, draft, p),
              const SizedBox(height: 16),
              DndSharedAxisSwitcher(
                reverse: !_stepForward,
                child: KeyedSubtree(
                  key: ValueKey('creator-step-${step.name}'),
                  child: _buildStepContent(context, loc, draft, p, step),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressHeader(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final step = draft.currentStep;
    return DndCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _stepTitle(loc, step),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: p.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      loc.creatorStepOf(draft.stepNumber, draft.stepCount),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                key: const ValueKey('creator-steps-button'),
                onPressed: _isSaving ? null : _showStepOverview,
                icon: const Icon(Icons.format_list_numbered_rounded, size: 18),
                label: Text(loc.creatorSteps),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: draft.stepCount == 0
                  ? 0
                  : draft.stepNumber / draft.stepCount,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
  ) {
    final p = DndPalette.of(context);
    final step = draft.currentStep;
    final isReview = step == CreatorStepId.review;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (!draft.isFirstStep)
                          Flexible(
                            child: OutlinedButton(
                              key: const ValueKey('creator-footer-back'),
                              onPressed: _isSaving ? null : draft.goBack,
                              child: Text(
                                loc.creatorBack,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        if (!isReview &&
                            draft.allStepsComplete &&
                            draft.canContinueCurrent) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: TextButton(
                              key: const ValueKey('creator-back-to-review'),
                              onPressed: _isSaving
                                  ? null
                                  : () => draft.goToStep(CreatorStepId.review),
                              child: Text(
                                loc.creatorBackToReview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      heightFactor: 1.0,
                      child: isReview
                          ? FilledButton.icon(
                              key: const ValueKey('creator-create'),
                              onPressed: _isSaving || !draft.canCreate
                                  ? null
                                  : _onCreate,
                              icon: _isSaving
                                  ? DndCircularProgressIndicator(
                                      size: DndSpinnerSize.compact,
                                      color: p.onGold,
                                    )
                                  : const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                _isSaving
                                    ? loc.creatorSaving
                                    : loc.creatorCreateCharacter,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            )
                          : FilledButton.icon(
                              key: const ValueKey('creator-continue'),
                              onPressed: _isSaving ? null : _onContinue,
                              icon: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                              label: Text(
                                loc.creatorContinue,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
    CreatorStepId step,
  ) {
    switch (step) {
      case CreatorStepId.identity:
        return _buildIdentityStep(context, loc, draft, p);
      case CreatorStepId.origin:
        return _buildOriginStep(context, loc, draft, p);
      case CreatorStepId.feat:
        return _buildFeatStep(context, loc, draft, p);
      case CreatorStepId.abilities:
        return _buildAbilitiesStep(context, loc, draft, p);
      case CreatorStepId.skills:
        return _buildSkillsStep(context, loc, draft, p);
      case CreatorStepId.spells:
        return _buildSpellsStep(context, loc, draft, p);
      case CreatorStepId.equipment:
        return _buildEquipmentStep(context, loc, draft, p);
      case CreatorStepId.hitPoints:
        return _buildHitPointsStep(context, loc, draft, p);
      case CreatorStepId.review:
        return _buildReviewStep(context, loc, draft, p);
    }
  }

  // -------------------------------------------------------------------------
  // Identity
  // -------------------------------------------------------------------------

  Widget _buildIdentityStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final nameErrorKey = draft.nameError;
    final showNameError =
        nameErrorKey != null &&
        (nameErrorKey != 'nameRequired' ||
            _identityAttempted ||
            draft.name.isNotEmpty);
    final nameError = !showNameError
        ? null
        : nameErrorKey == 'nameRequired'
        ? loc.nameRequired
        : nameErrorKey == 'nameTooLong'
        ? loc.creatorNameTooLong
        : loc.creatorCharacterExists;
    if (_nameController.text != draft.name && _nameController.text.isEmpty) {
      _nameController.text = draft.name;
    }
    return DndCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('creator-name-field'),
            controller: _nameController,
            textInputAction: TextInputAction.next,
            onChanged: draft.setName,
            decoration: InputDecoration(
              labelText: loc.name,
              hintText: loc.entercharactername,
              errorText: nameError,
              prefixIcon: Padding(
                padding: const EdgeInsets.all(14),
                child: DndIcon(DndIcons.person, size: 18, color: p.gold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Origin / Feat
  // -------------------------------------------------------------------------

  Widget _buildOriginStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          loc.creatorOriginIntro,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            height: 1.4,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          loc.creatorSpeciesLegacyHint,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            height: 1.35,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        _buildOriginCard<RaceData>(
          context: context,
          key: const ValueKey('creator-race-card'),
          title: loc.chooserace,
          iconAsset: DndIcons.person,
          selectedTitle: draft.race?.name,
          selectedSubtitle: draft.race == null
              ? null
              : '${_titleCase(draft.race!.ability.isEmpty ? loc.creatorNone : draft.race!.ability)} · ${_sourceLabel(draft.race!.meta)}',
          onPick: () async {
            final race = await pushWikiSinglePicker<RaceData>(
              context: context,
              parser: widget.wikiParser,
              category: WikiCategory.races,
              title: loc.chooserace,
            );
            if (race == null) return;
            await _handleInvalidationRequest(
              () async => draft.requestRaceChange(race),
            );
          },
        ),
        const SizedBox(height: 10),
        _buildOriginCard<ClassData>(
          context: context,
          key: const ValueKey('creator-class-card'),
          title: loc.chooseclass,
          iconAsset: DndIcons.classIcon(draft.classData?.name),
          selectedTitle: draft.classData?.name,
          selectedSubtitle: draft.classData == null
              ? null
              : 'd${draft.hitDieFaces} · ${draft.classData!.spellAbility.isEmpty ? loc.creatorNone : draft.classData!.spellAbility} · ${_sourceLabel(draft.classData!.meta)}',
          onPick: () async {
            final cls = await pushWikiSinglePicker<ClassData>(
              context: context,
              parser: widget.wikiParser,
              category: WikiCategory.classes,
              title: loc.chooseclass,
            );
            if (cls == null || !context.mounted) return;
            if (draft.wouldClampLevelForClass(cls)) {
              final newMax = draft.maxLevelForClass(cls);
              final confirmed = await showDndDialog<bool>(
                context: context,
                builder: (dialogContext) => DndDialog(
                  title: loc.level,
                  iconAsset: DndIcons.star,
                  content: Text(
                    loc.creatorLevelClampWarning(newMax, draft.level),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: Text(loc.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(loc.ok),
                    ),
                  ],
                ),
              );
              if (confirmed != true || !mounted) return;
            }
            await _handleInvalidationRequest(
              () async => draft.requestClassChange(cls),
            );
          },
        ),
        const SizedBox(height: 10),
        _buildOriginCard<BackgroundData>(
          context: context,
          key: const ValueKey('creator-background-card'),
          title: loc.choosebackground,
          iconAsset: DndIcons.book,
          selectedTitle: draft.background?.name,
          selectedSubtitle: draft.background == null
              ? null
              : '${draft.background!.proficiency} · ${_sourceLabel(draft.background!.meta)}',
          onPick: () async {
            final bg = await pushWikiSinglePicker<BackgroundData>(
              context: context,
              parser: widget.wikiParser,
              category: WikiCategory.backgrounds,
              title: loc.choosebackground,
            );
            if (bg == null) return;
            await _handleInvalidationRequest(
              () async => draft.requestBackgroundChange(bg),
            );
          },
        ),
        if (draft.backgroundMechanics.ability?.choices.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          _InfoBanner(
            text: loc.creatorOriginRuleNote,
            icon: Icons.info_outline_rounded,
          ),
        ],
        const SizedBox(height: 12),
        _buildLevelSelector(context, loc, draft, p),
        if (_stepAttempted) ...[
          Builder(
            builder: (_) {
              final originError = _originErrorMessage(loc, draft);
              if (originError == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _InlineError(text: originError),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildLevelSelector(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    if (draft.classData == null) {
      return DndCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            DndIconBadge(
              asset: DndIcons.star,
              size: 38,
              iconSize: 20,
              color: p.gold,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.creatorLevelNeedsClass,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.35,
                  color: p.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return DndDropdownButtonFormField<int>(
      key: ValueKey('creator-level-dropdown-${draft.level}'),
      initialValue: draft.level,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: loc.level,
        prefixIcon: Padding(
          padding: const EdgeInsets.all(14),
          child: DndIcon(DndIcons.star, size: 18, color: p.gold),
        ),
      ),
      items: [
        for (var i = 1; i <= draft.maxLevel; i++)
          DropdownMenuItem(
            value: i,
            child: Text(
              loc.creatorLevelOption(i),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (value) async {
        if (value == null || value == draft.level) return;
        await _handleInvalidationRequest(
          () async => draft.requestLevelChange(value),
        );
      },
    );
  }

  Widget _buildOriginCard<T>({
    required BuildContext context,
    required Key key,
    required String title,
    required String iconAsset,
    required String? selectedTitle,
    required String? selectedSubtitle,
    required Future<void> Function() onPick,
  }) {
    final p = DndPalette.of(context);
    final loc = AppLocalizations.of(context)!;
    return DndCard(
      key: key,
      onTap: onPick,
      accentColor: selectedTitle != null ? p.accentTeal : p.gold,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          DndIconBadge(
            asset: iconAsset,
            size: 42,
            iconSize: 22,
            color: selectedTitle != null ? p.accentTeal : p.gold,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  selectedTitle ?? loc.creatorChoose,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: selectedTitle != null ? p.textPrimary : p.gold,
                  ),
                ),
                if (selectedSubtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    selectedSubtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            selectedTitle == null ? loc.creatorChoose : loc.creatorChange,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.gold,
            ),
          ),
          const SizedBox(width: 2),
          Icon(Icons.chevron_right_rounded, color: p.textSecondary),
        ],
      ),
    );
  }

  Widget _buildFeatStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final manual = draft.allManualItems();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionalStepHeader(
          text: loc.creatorFeatOptionalHint,
          optionalLabel: loc.creatorOptional,
        ),
        const SizedBox(height: 12),
        if (draft.feat == null)
          DndCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.star_outline_rounded, size: 34, color: p.gold),
                const SizedBox(height: 8),
                Text(
                  loc.creatorNoSelection,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.5,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('creator-pick-feat'),
                  onPressed: () => _pickFeat(draft),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(loc.creatorFeatPicker),
                ),
              ],
            ),
          )
        else
          DndCard(
            padding: const EdgeInsets.all(14),
            accentColor: p.gold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DndIconBadge(
                      asset: DndIcons.star,
                      size: 40,
                      iconSize: 20,
                      color: p.gold,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            draft.feat!.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (draft.feat!.prerequisite?.isNotEmpty == true)
                            Text(
                              draft.feat!.prerequisite!,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('creator-change-feat'),
                      onPressed: () => _pickFeat(draft),
                      child: Text(loc.creatorChange),
                    ),
                    IconButton(
                      key: const ValueKey('creator-remove-feat'),
                      tooltip: loc.creatorRemoveFeat,
                      onPressed: () => _handleInvalidationRequest(
                        () async => draft.requestFeatChange(null),
                      ),
                      icon: Icon(Icons.close_rounded, color: p.error),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  draft.feat!.text,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.4,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        if (manual.isNotEmpty) ...[
          const SizedBox(height: 16),
          _ManualChecklistCard(
            items: manual,
            checked: draft.manualChecks,
            onChanged: draft.setManualChecked,
          ),
        ],
      ],
    );
  }

  Future<void> _pickFeat(CharacterDraft draft) async {
    final loc = AppLocalizations.of(context)!;
    final selected = await pushWikiSinglePicker<FeatData>(
      context: context,
      parser: widget.wikiParser,
      category: WikiCategory.feats,
      title: loc.choosefeat,
    );
    if (selected == null) return;
    await _handleInvalidationRequest(
      () async => draft.requestFeatChange(selected),
    );
  }

  // -------------------------------------------------------------------------
  // Ability Scores
  // -------------------------------------------------------------------------

  Widget _buildAbilitiesStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final error = draft.abilityError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DndCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DndDropdownButtonFormField<String>(
                key: ValueKey('ability-method-${draft.abilityMethod}'),
                initialValue: draft.abilityMethod,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: loc.creatorAbilityMethod,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'standard',
                    child: Text(
                      loc.standardArray,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'pointBuy',
                    child: Text(
                      loc.pointBuy,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'rolled',
                    child: Text(
                      loc.roll4d6,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'custom',
                    child: Text(
                      loc.custom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value == null || value == draft.abilityMethod) return;
                  if (value == 'custom') {
                    for (final c in _customScoreControllers.values) {
                      c.dispose();
                    }
                    _customScoreControllers.clear();
                  }
                  draft.setAbilityMethod(value);
                },
              ),
              const SizedBox(height: 12),
              _buildAbilityMethodBody(context, loc, draft, p),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildAbilityBonusesSection(context, loc, draft, p),
        const SizedBox(height: 14),
        _buildAbilityTotalsSection(context, loc, draft, p),
        if (_stepAttempted && error != null) ...[
          const SizedBox(height: 10),
          _InlineError(
            text: _abilityErrorText(loc, error) ?? loc.completeallsteps,
          ),
        ],
      ],
    );
  }

  Widget _buildAbilityMethodBody(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    switch (draft.abilityMethod) {
      case 'standard':
        final swap = draft.standardSwapNotice;
        return Column(
          children: [
            if (swap != null) ...[
              KeyedSubtree(
                key: const ValueKey('creator-standard-swap-notice'),
                child: _InfoBanner(
                  text: loc.creatorStandardSwapNotice(
                    _abilityLabel(loc, swap.ability),
                    swap.value,
                    _abilityLabel(loc, swap.otherAbility),
                    swap.otherValue,
                  ),
                  icon: Icons.swap_horiz_rounded,
                ),
              ),
              const SizedBox(height: 10),
            ],
            for (final key in abilityKeys)
              _AbilityRow(
                label: _abilityLabel(loc, key),
                trailing: _bonusTotalPreview(loc, draft, key, p),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DndDropdownButton<int>(
                    key: ValueKey(
                      'ability-standard-$key-${draft.baseScores[key]}',
                    ),
                    value: draft.baseScores[key],
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    // Standard array values are always all in use, so every
                    // option must stay selectable. Choosing a value swaps it
                    // with the ability that currently holds it.
                    items: const [8, 10, 12, 13, 14, 15]
                        .map(
                          (value) => DropdownMenuItem<int>(
                            value: value,
                            child: Text('$value'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => draft.setStandardScore(key, value),
                  ),
                ),
              ),
          ],
        );
      case 'pointBuy':
        return Column(
          children: [
            for (final key in abilityKeys)
              _AbilityRow(
                label: _abilityLabel(loc, key),
                trailing: _bonusTotalPreview(loc, draft, key, p),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      key: ValueKey('ability-pointbuy-minus-$key'),
                      visualDensity: VisualDensity.compact,
                      onPressed: draft.canChangePointBuy(key, -1)
                          ? () => draft.changePointBuy(key, -1)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${draft.baseScores[key] ?? 8}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      key: ValueKey('ability-pointbuy-plus-$key'),
                      visualDensity: VisualDensity.compact,
                      onPressed: draft.canChangePointBuy(key, 1)
                          ? () => draft.changePointBuy(key, 1)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                loc.usedpoints(draft.pointBuyUsed, 27),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: draft.pointBuyUsed > 27 ? p.error : p.accentTeal,
                ),
              ),
            ),
          ],
        );
      case 'rolled':
        final valuesText = draft.rolledValues.isEmpty
            ? loc.notrolledyet
            : draft.rolledValues.join(', ');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    loc.rolledstats(valuesText),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('ability-roll-all'),
                  onPressed: draft.rollAbilityScores,
                  icon: const Icon(Icons.casino_outlined, size: 18),
                  label: Text(loc.rollAllTooltip),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              loc.assignRolledValues,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            for (final key in abilityKeys)
              _AbilityRow(
                label: _abilityLabel(loc, key),
                trailing: _bonusTotalPreview(loc, draft, key, p),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DndDropdownButton<int?>(
                    key: ValueKey(
                      'ability-rolled-$key-${draft.rolledAssignments[key]}',
                    ),
                    value: draft.rolledAssignments[key],
                    isExpanded: true,
                    hint: Text(loc.selectRoll),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (var i = 0; i < draft.rolledValues.length; i++)
                        DropdownMenuItem<int?>(
                          value: i,
                          enabled:
                              draft.rolledAssignments[key] == i ||
                              !draft.rolledAssignments.values.contains(i),
                          child: Text('${draft.rolledValues[i]}'),
                        ),
                    ],
                    onChanged: (value) => draft.assignRolledScore(key, value),
                  ),
                ),
              ),
          ],
        );
      case 'custom':
        return Column(
          children: [
            for (final key in abilityKeys)
              _AbilityRow(
                label: _abilityLabel(loc, key),
                trailing: _bonusTotalPreview(loc, draft, key, p),
                child: Builder(
                  builder: (context) {
                    final controller = _customScoreControllers.putIfAbsent(
                      key,
                      () => TextEditingController(
                        text: draft.baseScores[key]?.toString() ?? '',
                      ),
                    );
                    final raw = controller.text.trim();
                    final parsed = int.tryParse(raw);
                    final invalid = parsed == null || parsed < 3 || parsed > 18;
                    final showError =
                        invalid && (raw.isNotEmpty || _stepAttempted);
                    return TextFormField(
                      key: ValueKey('ability-custom-$key'),
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: loc.creatorAbilityFieldRange,
                        errorText: showError
                            ? loc.creatorAbilityFieldRange
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onChanged: (value) => draft.setCustomScore(key, value),
                    );
                  },
                ),
              ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _bonusTotalPreview(
    AppLocalizations loc,
    CharacterDraft draft,
    String key,
    DndPalette p,
  ) {
    final bonus = draft.bonusFor(key);
    final base = draft.baseScores[key];
    final total = base == null ? null : (base + bonus).clamp(0, 20);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '+$bonus',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            color: bonus == 0 ? p.textMuted : p.accentTeal,
          ),
        ),
        Text(
          total == null ? '—' : '= $total',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildAbilityBonusesSection(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final originBonuses = draft.originBonuses();
    final primaryPattern = draft.primaryActivePattern;
    final patterns = draft.primaryChoicePatterns;
    final primarySourceTitle =
        draft.backgroundMechanics.ability?.choices.isNotEmpty == true
        ? loc.creatorStepOrigin
        : draft.backgroundMechanics.ability?.isNotEmpty == true
        ? loc.background
        : loc.race;
    final featViews = draft.featBonusViews;
    final hasAny =
        originBonuses.isNotEmpty ||
        primaryPattern != null ||
        draft.canCustomizePrimaryBonuses ||
        featViews.isNotEmpty;
    if (!hasAny) return const SizedBox.shrink();

    return DndCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loc.creatorAbilityOriginBonuses(primarySourceTitle),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (originBonuses.isNotEmpty || primaryPattern == null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (originBonuses.isEmpty)
                  Text(
                    loc.creatorNone,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: p.textSecondary,
                    ),
                  ),
                for (final e in originBonuses.entries)
                  DndBadge(label: '${_abilityLabel(loc, e.key)} +${e.value}'),
              ],
            ),
          ],
          if (draft.canCustomizePrimaryBonuses) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              key: const ValueKey('creator-customize-bonuses'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                loc.creatorCustomizeBonuses,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                loc.creatorCustomizeHint,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: p.textSecondary,
                ),
              ),
              value: draft.customizeBonuses,
              onChanged: draft.setCustomizeBonuses,
            ),
          ],
          if (patterns.length > 1) ...[
            const SizedBox(height: 8),
            Text(
              loc.creatorBonusPattern,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < patterns.length; i++)
                  ChoiceChip(
                    key: ValueKey('creator-primary-pattern-$i'),
                    label: Text(_patternLabel(loc, patterns[i])),
                    selected: draft.primaryPatternIndex == i,
                    onSelected: (_) => draft.setPrimaryPattern(i),
                  ),
              ],
            ),
          ],
          if (draft.primaryNeedsAssignments && primaryPattern != null) ...[
            const SizedBox(height: 10),
            for (
              var slot = 0;
              slot < primaryPattern.amounts.length;
              slot++
            ) ...[
              _BonusAssignmentRow(
                key: ValueKey('creator-primary-slot-$slot'),
                amount: primaryPattern.amounts[slot],
                allowed: draft.primaryAllowedAbilities(slot),
                value: draft.primaryAssignments[slot],
                unavailable: {
                  for (
                    var other = 0;
                    other < primaryPattern.amounts.length;
                    other++
                  )
                    if (other != slot &&
                        draft.primaryAssignments[other] != null)
                      draft.primaryAssignments[other]!,
                },
                abilityLabel: (key) => _abilityLabel(loc, key),
                onChanged: (value) => draft.setPrimaryAssignment(slot, value),
              ),
              if (slot < primaryPattern.amounts.length - 1)
                const SizedBox(height: 8),
            ],
          ],
          for (final view in featViews) ...[
            const SizedBox(height: 14),
            Divider(color: p.divider, height: 1),
            const SizedBox(height: 12),
            Text(
              loc.creatorFeatBonuses(view.title),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (view.patterns.length > 1) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < view.patterns.length; i++)
                    ChoiceChip(
                      key: ValueKey('creator-feat-pattern-${view.key}-$i'),
                      label: Text(_patternLabel(loc, view.patterns[i])),
                      selected: view.selectedPatternIndex == i,
                      onSelected: (_) => draft.setFeatPattern(view.key, i),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            for (var slot = 0; slot < view.pattern.amounts.length; slot++) ...[
              _BonusAssignmentRow(
                key: ValueKey('creator-feat-slot-${view.key}-$slot'),
                amount: view.pattern.amounts[slot],
                allowed: view.pattern.from,
                value: view.assignments[slot],
                unavailable: {
                  for (
                    var other = 0;
                    other < view.pattern.amounts.length;
                    other++
                  )
                    if (other != slot && view.assignments[other] != null)
                      view.assignments[other]!,
                },
                abilityLabel: (key) => _abilityLabel(loc, key),
                onChanged: (value) =>
                    draft.setFeatAssignment(view.key, slot, value),
              ),
              if (slot < view.pattern.amounts.length - 1)
                const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }

  String _patternLabel(AppLocalizations loc, AbilityChoice pattern) {
    final sorted = [...pattern.amounts]..sort((a, b) => b.compareTo(a));
    if (listEquals(sorted, [2, 1])) {
      return loc.creatorBonusPatternPlusTwoPlusOne;
    }
    if (listEquals(sorted, [1, 1, 1])) {
      return loc.creatorBonusPatternThreePlusOne;
    }
    return sorted.map((a) => '+$a').join(' / ');
  }

  Widget _buildAbilityTotalsSection(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final finalScores = draft.finalScores;
    final originBonuses = draft.originBonuses();
    final featBonuses = draft.featBonuses();
    return DndCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loc.creatorFinalStats,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  loc.ability,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: p.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  loc.creatorBaseScore,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: p.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  loc.creatorBonusColumn,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: p.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  loc.creatorTotalScore,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: p.textMuted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  loc.creatorModifier,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: p.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final key in abilityKeys)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      _abilityLabel(loc, key),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${draft.baseScores[key] ?? '—'}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '+${(originBonuses[key] ?? 0) + (featBonuses[key] ?? 0)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.accentTeal),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      finalScores == null ? '—' : '${finalScores[key]}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      finalScores == null
                          ? '—'
                          : _signed(abilityModifier(finalScores[key]!)),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        color: p.gold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Skills
  // -------------------------------------------------------------------------

  Widget _buildSkillsStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final classOptions = draft.availableClassSkillOptions;
    final requiredCount = draft.requiredClassSkillCount;
    final remaining = (requiredCount - draft.classSkillSelections.length).clamp(
      0,
      requiredCount,
    );
    final decisions = draft.proficiencyDecisions;
    final autoSkills = <String>{
      ...draft.proficientSkills.difference(draft.classSkillSelections),
    };
    final fixedTools = draft.toolProficiencies;
    final fixedLanguages = draft.languageProficiencies;
    final fixedArmor = draft.armorProficiencies;
    final fixedWeapons = draft.weaponProficiencies;
    final saves = draft.savingThrows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DndCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loc.creatorClassSkillChoices,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  DndBadge(
                    label: loc.creatorChooseRemaining(remaining, requiredCount),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                loc.creatorSkillsRequiredHint,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              if (classOptions.isEmpty)
                Text(
                  loc.creatorNoChoicesNeeded,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: p.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skill in classOptions)
                      FilterChip(
                        key: ValueKey('creator-class-skill-$skill'),
                        label: Text(_skillLabel(loc, skill)),
                        selected: draft.classSkillSelections.contains(skill),
                        onSelected: (_) => draft.toggleClassSkill(skill),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DndCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.creatorGrantedProficiencies,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (autoSkills.isEmpty)
                Text(
                  loc.creatorNoChoicesNeeded,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skill in autoSkills.toList()..sort())
                      DndBadge(label: _skillLabel(loc, skill)),
                  ],
                ),
              if (decisions.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  loc.creatorNoChoicesNeeded,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                for (final decision in decisions) ...[
                  _DecisionSelector(
                    decision: decision,
                    requiredCount: draft.decisionRequiredCount(decision),
                    selected: draft.decisionSelected(decision.id),
                    optionLabel: (option) => _optionLabel(loc, option),
                    kindLabel: _decisionKindLabel(loc, decision.kind),
                    onToggle: (option) =>
                        draft.toggleDecisionOption(decision.id, option),
                    onPickMany: decision.options.length > 8
                        ? () async {
                            final result = await showDndDialog<List<String>>(
                              context: context,
                              builder: (_) => _OptionSelectionDialog(
                                title: loc.creatorSelectOptionsTitle(
                                  draft.decisionRequiredCount(decision),
                                ),
                                options: decision.options,
                                initialSelected: draft.decisionSelected(
                                  decision.id,
                                ),
                                maxCount: draft.decisionRequiredCount(decision),
                                labelFor: (o) => _optionLabel(loc, o),
                              ),
                            );
                            if (result != null) {
                              draft.setDecisionSelection(decision.id, result);
                            }
                          }
                        : null,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              if (fixedTools.isNotEmpty ||
                  fixedLanguages.isNotEmpty ||
                  fixedArmor.isNotEmpty ||
                  fixedWeapons.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (fixedTools.isNotEmpty)
                      DndBadge(
                        label:
                            '${loc.creatorToolProficiency}: ${_titleList(fixedTools)}',
                      ),
                    if (fixedLanguages.isNotEmpty)
                      DndBadge(
                        label:
                            '${loc.creatorLanguageProficiency}: ${_titleList(fixedLanguages)}',
                      ),
                    if (fixedArmor.isNotEmpty)
                      DndBadge(
                        label:
                            '${loc.creatorArmorProficiency}: ${_titleList(fixedArmor)}',
                      ),
                    if (fixedWeapons.isNotEmpty)
                      DndBadge(
                        label:
                            '${loc.creatorWeaponProficiency}: ${_titleList(fixedWeapons)}',
                      ),
                  ],
                ),
              ],
              if (saves.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '${loc.creatorSavingThrowProficiency}: ${saves.map((s) => _saveName(loc, s)).join(', ')}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_stepAttempted && !draft.skillsValid) ...[
          const SizedBox(height: 10),
          _InlineError(text: loc.creatorSkillsRequiredHint),
        ],
      ],
    );
  }

  String _decisionKindLabel(AppLocalizations loc, String kind) {
    switch (kind) {
      case 'skill':
        return loc.skills;
      case 'expertise':
        return loc.creatorExpertise;
      case 'tool':
        return loc.creatorToolProficiency;
      case 'language':
        return loc.creatorLanguageProficiency;
      case 'save':
        return loc.creatorSavingThrowProficiency;
      case 'armor':
        return loc.creatorArmorProficiency;
      case 'weapon':
        return loc.creatorWeaponProficiency;
      case 'mixed':
        return loc.creatorOtherProficiencies;
      default:
        return loc.creatorOtherProficiencies;
    }
  }

  // -------------------------------------------------------------------------
  // Spells
  // -------------------------------------------------------------------------

  Widget _buildSpellsStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final groups = draft.spellGrantGroups;
    final quotas = draft.spellQuotas();
    final sourceIds = <String>[];
    for (final quota in quotas) {
      if (!sourceIds.contains(quota.sourceId)) sourceIds.add(quota.sourceId);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          loc.creatorSpellsIntro,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            height: 1.4,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        for (final group in groups) ...[
          DndCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  group.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (group.grants.length > 1 && !group.locked)
                  DndDropdownButtonFormField<int>(
                    key: ValueKey('spell-variant-${group.id}'),
                    initialValue: group.selectedIndex,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: loc.creatorSpellGrantVariant,
                    ),
                    items: [
                      for (var i = 0; i < group.grants.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text(
                            _titleCase(group.grants[i].name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) draft.setSpellVariant(group.id, value);
                    },
                  )
                else if (group.selectedIndex != null)
                  Text(
                    _titleCase(group.grants[group.selectedIndex!].name),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: p.textSecondary,
                    ),
                  )
                else
                  _InlineError(text: loc.creatorChoose),
                if (group.selectedIndex != null) ...[
                  if (group
                      .grants[group.selectedIndex!]
                      .abilityChoices
                      .isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DndDropdownButtonFormField<String>(
                      key: ValueKey('spell-ability-${group.id}'),
                      initialValue: draft.spellAbilitySelection(
                        group.id,
                        group.grants[group.selectedIndex!],
                      ),
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: loc.creatorSpellAbilityChoice,
                      ),
                      items: [
                        for (final ability
                            in group
                                .grants[group.selectedIndex!]
                                .abilityChoices)
                          DropdownMenuItem(
                            value: ability,
                            child: Text(
                              _abilityName(loc, ability),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          draft.setSpellAbility(
                            group.id,
                            group.grants[group.selectedIndex!].id,
                            value,
                          );
                        }
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        for (final sourceId in sourceIds) ...[
          _buildSpellSourceCard(
            context,
            loc,
            draft,
            p,
            sourceId,
            quotas.where((q) => q.sourceId == sourceId).toList(),
          ),
          const SizedBox(height: 12),
        ],
        if (_stepAttempted && !draft.spellsValid)
          _InlineError(text: loc.creatorSpellRequiredHint),
      ],
    );
  }

  Widget _buildSpellSourceCard(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
    String sourceId,
    List<SpellQuotaView> quotas,
  ) {
    final title = quotas.isEmpty
        ? ''
        : _localizedCreatorSourceTitle(loc, quotas.first.sourceTitle);
    return DndCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          for (var i = 0; i < quotas.length; i++) ...[
            _SpellQuotaRow(
              quota: quotas[i],
              label: _quotaTitle(loc, quotas[i]),
              showError: _stepAttempted,
              onChange: () => _pickSpellsForQuota(draft, quotas[i], loc),
              onChangeClass: () => draft.goToStep(CreatorStepId.origin),
              onSkipSpells: draft.goNext,
            ),
            if (i < quotas.length - 1) Divider(height: 18, color: p.divider),
          ],
        ],
      ),
    );
  }

  String _quotaTitle(AppLocalizations loc, SpellQuotaView quota) {
    if (quota.title == 'cantrips') return loc.creatorSpellQuotaCantrips;
    if (quota.title == 'preparedSpells') return loc.creatorSpellQuotaPrepared;
    if (quota.title == 'spellsKnown') return loc.creatorSpellQuotaKnown;
    if (quota.title == 'spells') return loc.creatorSpellQuotaSpells;
    if (quota.title.startsWith('spellLevelN:')) {
      final lvl = quota.title.split(':').last;
      return loc.creatorSpellQuotaLevel(lvl);
    }
    return _titleCase(quota.title);
  }

  Future<void> _pickSpellsForQuota(
    CharacterDraft draft,
    SpellQuotaView quota,
    AppLocalizations loc,
  ) async {
    if (quota.eligible.isEmpty) {
      _showValidationMessage(loc.creatorNoEligibleSpells);
      return;
    }
    final eligibleIds = quota.eligible.map((s) => s.id).toSet();
    final maxSelectable = quota.max == null
        ? null
        : (quota.max! < quota.eligible.length
              ? quota.max!
              : quota.eligible.length);
    final minSelectable = quota.min.clamp(0, quota.eligible.length);
    final selected = await pushWikiMultiPicker<SpellData>(
      context: context,
      parser: widget.wikiParser,
      category: WikiCategory.spells,
      title: _quotaTitle(loc, quota),
      banner: WikiPickerBanner(
        message: quota.exact
            ? loc.creatorSpellPickerBanner(
                quota.min,
                _localizedCreatorSourceTitle(loc, quota.sourceTitle),
              )
            : loc.creatorSpellPickerUncapped(
                _localizedCreatorSourceTitle(loc, quota.sourceTitle),
              ),
      ),
      entryFilter: (entry) =>
          entry is SpellData && eligibleIds.contains(entry.id),
      initialSelection: quota.selected,
      minSelection: minSelectable,
      maxSelection: maxSelectable,
      confirmLabel: (count, l) => l.wikiSelectCount('$count', l.spells),
    );
    if (selected == null) return;
    draft.setSpellQuotaSelection(quota.id, selected);
  }

  // -------------------------------------------------------------------------
  // Equipment
  // -------------------------------------------------------------------------

  Widget _buildEquipmentStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final groups = draft.equipmentGroups;
    final prompts = draft.flexiblePrompts;
    final loadoutLines = draft.loadoutLines;
    final currency = draft.loadoutCurrency;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionalStepHeader(
          text: loc.creatorEquipmentOptionalHint,
          optionalLabel: loc.creatorOptional,
        ),
        const SizedBox(height: 12),
        DndCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                loc.creatorLoadoutSuggestions,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (groups.isEmpty)
                Text(
                  loc.creatorNoLoadoutSuggestions,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                )
              else
                for (var gi = 0; gi < groups.length; gi++) ...[
                  Text(
                    _loadoutGroupTitle(loc, groups, gi),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: ValueKey('loadout-${groups[gi].groupKey}-none'),
                        label: Text(loc.creatorNone),
                        selected:
                            draft.loadoutSelections[groups[gi].groupKey] ==
                            null,
                        onSelected: (_) => draft.setLoadoutSelection(
                          groups[gi].groupKey,
                          null,
                        ),
                      ),
                      for (final option in groups[gi].group.options)
                        ChoiceChip(
                          key: ValueKey(
                            'loadout-${groups[gi].groupKey}-${option.key}',
                          ),
                          label: Text(option.label),
                          selected:
                              draft.loadoutSelections[groups[gi].groupKey] ==
                              option.key,
                          onSelected: (_) => draft.setLoadoutSelection(
                            groups[gi].groupKey,
                            option.key,
                          ),
                        ),
                    ],
                  ),
                  if (draft.loadoutSelections[groups[gi].groupKey] != null) ...[
                    const SizedBox(height: 6),
                    _OptionSummary(
                      option: groups[gi].group.options.firstWhere(
                        (o) =>
                            o.key ==
                            draft.loadoutSelections[groups[gi].groupKey],
                        orElse: () => groups[gi].group.options.first,
                      ),
                      loc: loc,
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              if (loadoutLines.isNotEmpty || !currency.isZero) ...[
                Divider(color: p.divider),
                const SizedBox(height: 8),
                Text(
                  loc.creatorLoadoutManaged,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                for (final line in loadoutLines)
                  Text(
                    '${line.item.name} ×${line.quantity}',
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 13),
                  ),
                if (!currency.isZero)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      loc.creatorCurrencySummary(
                        currency.gp,
                        currency.sp,
                        currency.cp,
                      ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.gold,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (prompts.isNotEmpty) ...[
          const SizedBox(height: 12),
          DndCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final prompt in prompts) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.creatorFlexibleCount(
                                prompt.flexible.label,
                                prompt.flexible.count,
                              ),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              loc.creatorSelectedCount(
                                prompt.selected.length,
                                prompt.flexible.count,
                              ),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color:
                                    prompt.selected.length ==
                                        prompt.flexible.count
                                    ? p.accentTeal
                                    : p.warning,
                              ),
                            ),
                            if (prompt.selected.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  prompt.selected.map((i) => i.name).join(', '),
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        key: ValueKey('flexible-pick-${prompt.key}'),
                        onPressed: () => _pickFlexibleItems(draft, prompt, loc),
                        child: Text(loc.creatorChooseFlexible),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        DndCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      loc.creatorManualItems,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('equipment-add-items'),
                    onPressed: () => _pickManualItems(draft),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      draft.manualItems.isEmpty
                          ? loc.creatorAddItems
                          : loc.creatorChangeItems,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (draft.manualItems.isEmpty)
                Text(
                  loc.creatorNoManualItems,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                )
              else
                for (var i = 0; i < draft.manualItems.length; i++)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          draft.manualItems[i].name,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                          ),
                        ),
                      ),
                      IconButton(
                        key: ValueKey('equipment-remove-$i'),
                        tooltip: loc.creatorRemoveItem,
                        onPressed: () => draft.removeManualItemAt(i),
                        icon: Icon(Icons.close_rounded, color: p.error),
                      ),
                    ],
                  ),
            ],
          ),
        ),
        if (_stepAttempted && !draft.equipmentValid) ...[
          const SizedBox(height: 10),
          _InlineError(text: _validationMessage(loc, draft) ?? ''),
        ],
      ],
    );
  }

  String _loadoutGroupTitle(
    AppLocalizations loc,
    List<EquipmentGroupView> groups,
    int index,
  ) {
    final view = groups[index];
    final isClassGroup = view.groupKey.startsWith('class:');
    final sameKindIndex = groups
        .take(index)
        .where((g) => g.groupKey.startsWith('class:') == isClassGroup)
        .length;
    return '${isClassGroup ? loc.chooseclass : loc.choosebackground} '
        '${sameKindIndex + 1}';
  }

  Future<void> _pickFlexibleItems(
    CharacterDraft draft,
    FlexiblePromptView prompt,
    AppLocalizations loc,
  ) async {
    final selected = await pushWikiMultiPicker<ItemData>(
      context: context,
      parser: widget.wikiParser,
      category: WikiCategory.items,
      title: prompt.flexible.label,
      banner: WikiPickerBanner(
        message: loc.creatorEquipmentPickerBanner(
          loc.creatorFlexibleCount(
            prompt.flexible.label,
            prompt.flexible.count,
          ),
        ),
      ),
      entryFilter: (entry) =>
          entry is ItemData && flexibleEquipmentAccepts(prompt.flexible, entry),
      initialSelection: prompt.selected,
      minSelection: prompt.flexible.count,
      maxSelection: prompt.flexible.count,
      confirmLabel: (count, l) => l.wikiSelectCount('$count', l.items),
    );
    if (selected == null) return;
    draft.setFlexibleSelection(prompt.key, selected);
  }

  Future<void> _pickManualItems(CharacterDraft draft) async {
    final loc = AppLocalizations.of(context)!;
    final selected = await pushWikiMultiPicker<ItemData>(
      context: context,
      parser: widget.wikiParser,
      category: WikiCategory.items,
      title: loc.creatorManualItems,
      initialSelection: draft.manualItems,
      confirmLabel: (count, l) => l.wikiSelectCount('$count', l.items),
    );
    if (selected == null) return;
    draft.setManualItems(selected);
  }

  // -------------------------------------------------------------------------
  // Hit points
  // -------------------------------------------------------------------------

  Widget _buildHitPointsStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final faces = draft.hitDieFaces;
    final conMod = draft.constitutionModifier;
    final error = draft.hpError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DndCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                loc.creatorHpHint,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.4,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              DndDropdownButtonFormField<String>(
                key: ValueKey('hp-method-${draft.hpMethod}'),
                initialValue: draft.hpMethod,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: loc.creatorAbilityMethod,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'median',
                    child: Text(
                      loc.medianHp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'roll',
                    child: Text(
                      loc.rollHp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'custom',
                    child: Text(
                      loc.customHp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (value) {
                  if (value != null && value != draft.hpMethod) {
                    if (value == 'custom') {
                      // Start empty so the user must enter a positive total.
                      draft.hpCustomValue = null;
                    }
                    draft.setHpMethod(value);
                  }
                },
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  DndBadge(label: loc.creatorHitDieValue(faces)),
                  DndBadge(
                    label: '${loc.creatorConModifier}: ${_signed(conMod)}',
                  ),
                  DndBadge(label: loc.creatorLevelOption(draft.level)),
                ],
              ),
              const SizedBox(height: 14),
              if (draft.hpMethod == 'custom')
                TextFormField(
                  key: const ValueKey('hp-custom-field'),
                  initialValue: draft.hpCustomValue?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: loc.totalHp,
                    hintText: loc.creatorHpCustomHint,
                    errorText: _stepAttempted && error != null
                        ? _hpErrorText(loc, error) ?? loc.creatorHpInvalid
                        : null,
                  ),
                  onChanged: draft.setCustomHp,
                )
              else ...[
                Text(
                  draft.hpMethod == 'roll'
                      ? loc.creatorHpRoll
                      : loc.creatorHpPerLevel,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (draft.hpMethod == 'roll')
                  for (var i = 0; i < draft.rolledHpParts.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${loc.levelHp(i + 1, draft.rolledHpParts[i])}${i == 0 ? ' ${loc.maxLevel}' : ''}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                        ),
                      ),
                    )
                else
                  for (var i = 1; i <= draft.level; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${loc.levelHp(i, i == 1 ? draft.medianHp - (draft.level - 1) * _draftPerLevelMedian(draft) : _draftPerLevelMedian(draft))}${i == 1 ? ' ${loc.maxLevel}' : ''}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                        ),
                      ),
                    ),
                if (draft.hpMethod == 'roll') ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      key: const ValueKey('hp-roll-button'),
                      onPressed: draft.rollHp,
                      icon: const Icon(Icons.casino_outlined, size: 18),
                      label: Text(loc.reroll),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  loc.totalHpValue(draft.hpValue ?? 0),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: p.accentTeal),
                ),
              ],
            ],
          ),
        ),
        if (_stepAttempted && error != null) ...[
          const SizedBox(height: 10),
          _InlineError(text: _hpErrorText(loc, error) ?? loc.creatorHpInvalid),
        ],
      ],
    );
  }

  int _draftPerLevelMedian(CharacterDraft draft) {
    // First level uses the full hit die, subsequent levels use the median.
    final faces = draft.hitDieFaces;
    final median = (faces / 2).ceil() + 1 + draft.constitutionModifier;
    return median < 1 ? 1 : median;
  }

  // -------------------------------------------------------------------------
  // Review
  // -------------------------------------------------------------------------

  Widget _buildReviewStep(
    BuildContext context,
    AppLocalizations loc,
    CharacterDraft draft,
    DndPalette p,
  ) {
    final scores = draft.finalScores ?? const <String, int>{};
    final equipment = draft.aggregatedEquipment;
    final currency = draft.loadoutCurrency;
    final manual = draft.allManualItems();
    final spells = draft.selectedSpells;
    final originFeats = draft.originFeatSources;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          loc.creatorReviewIntro,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.5,
            height: 1.4,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        _ReviewSection(
          title: loc.creatorStepIdentity,
          onEdit: () => draft.goToStep(CreatorStepId.identity),
          editLabel: loc.edit,
          children: [
            _ReviewLine(label: loc.name, value: draft.name.trim()),
            _ReviewLine(
              label: loc.level,
              value: loc.creatorLevelOption(draft.level),
            ),
          ],
        ),
        _ReviewSection(
          title: loc.creatorStepOrigin,
          onEdit: () => draft.goToStep(CreatorStepId.origin),
          editLabel: loc.edit,
          children: [
            _ReviewLine(label: loc.race, value: draft.race!.name),
            _ReviewLine(label: loc.classKey, value: draft.classData!.name),
            _ReviewLine(label: loc.background, value: draft.background!.name),
          ],
        ),
        _ReviewSection(
          title: loc.creatorStepFeat,
          onEdit: () => draft.goToStep(CreatorStepId.feat),
          editLabel: loc.edit,
          children: [
            _ReviewLine(
              label: loc.feat,
              value: draft.feat?.name ?? loc.creatorStepSkipped,
            ),
            for (final originFeat in originFeats)
              _ReviewLine(
                label: loc.creatorBackgroundFeat,
                value: originFeat.displayName,
              ),
          ],
        ),
        _ReviewSection(
          title: loc.creatorStepAbilities,
          onEdit: () => draft.goToStep(CreatorStepId.abilities),
          editLabel: loc.edit,
          children: [
            for (final key in abilityKeys)
              _ReviewLine(
                label: _abilityLabel(loc, key),
                value:
                    '${scores[key] ?? '—'} (${_signed(abilityModifier(scores[key] ?? 10))})',
              ),
            if (draft.originBonuses().isNotEmpty)
              _ReviewLine(
                label: loc.creatorBonusColumn,
                value: draft
                    .originBonuses()
                    .entries
                    .map((e) => '${_abilityLabel(loc, e.key)} +${e.value}')
                    .join(', '),
              ),
            if (draft.featBonuses().isNotEmpty)
              _ReviewLine(
                label: loc.creatorFeatBonuses(loc.feat),
                value: draft
                    .featBonuses()
                    .entries
                    .map((e) => '${_abilityLabel(loc, e.key)} +${e.value}')
                    .join(', '),
              ),
          ],
        ),
        _ReviewSection(
          title: loc.creatorStepSkills,
          onEdit: () => draft.goToStep(CreatorStepId.skills),
          editLabel: loc.edit,
          children: [
            _ReviewLine(
              label: loc.skills,
              value: draft.proficientSkills.isEmpty
                  ? loc.creatorNoSelection
                  : (draft.proficientSkills.toList()..sort())
                        .map((s) => _skillLabel(loc, s))
                        .join(', '),
            ),
            if (draft.expertiseSkills.isNotEmpty)
              _ReviewLine(
                label: loc.creatorExpertise,
                value: (draft.expertiseSkills.toList()..sort())
                    .map((s) => _skillLabel(loc, s))
                    .join(', '),
              ),
            if (draft.savingThrows.isNotEmpty)
              _ReviewLine(
                label: loc.creatorSavingThrowProficiency,
                value: (draft.savingThrows.toList()..sort())
                    .map((s) => _saveName(loc, s))
                    .join(', '),
              ),
            if (draft.toolProficiencies.isNotEmpty)
              _ReviewLine(
                label: loc.creatorToolProficiency,
                value: _titleList(draft.toolProficiencies),
              ),
            if (draft.languageProficiencies.isNotEmpty)
              _ReviewLine(
                label: loc.creatorLanguageProficiency,
                value: _titleList(draft.languageProficiencies),
              ),
          ],
        ),
        if (draft.visibleSteps.contains(CreatorStepId.spells))
          _ReviewSection(
            title: loc.creatorStepSpells,
            onEdit: () => draft.goToStep(CreatorStepId.spells),
            editLabel: loc.edit,
            children: [
              _ReviewLine(
                label: loc.spells,
                value: spells.isEmpty
                    ? loc.creatorNoSpellsSelected
                    : spells.map((s) => s.name).join(', '),
              ),
            ],
          ),
        _ReviewSection(
          title: loc.creatorStepEquipment,
          onEdit: () => draft.goToStep(CreatorStepId.equipment),
          editLabel: loc.edit,
          children: [
            _ReviewLine(
              label: loc.items,
              value: equipment.isEmpty
                  ? loc.creatorNoEquipmentSelected
                  : equipment
                        .map((l) => '${l.item.name} ×${l.quantity}')
                        .join(', '),
            ),
            _ReviewLine(
              label: loc.creatorStartingCurrency,
              value: loc.creatorCurrencySummary(
                currency.gp,
                currency.sp,
                currency.cp,
              ),
            ),
          ],
        ),
        _ReviewSection(
          title: loc.creatorStepHitPoints,
          onEdit: () => draft.goToStep(CreatorStepId.hitPoints),
          editLabel: loc.edit,
          children: [
            _ReviewLine(
              label: loc.creatorHPValue,
              value: '${draft.hpValue ?? 0}',
            ),
            _ReviewLine(
              label: loc.hitDie,
              value: loc.creatorHitDieValue(draft.hitDieFaces),
            ),
            _ReviewLine(
              label: loc.creatorConModifier,
              value: _signed(draft.constitutionModifier),
            ),
          ],
        ),
        if (manual.isNotEmpty)
          DndCard(
            padding: const EdgeInsets.all(14),
            child: _ManualChecklistCard(
              title: loc.creatorManualChecklist,
              items: manual,
              checked: draft.manualChecks,
              onChanged: draft.setManualChecked,
            ),
          ),
        if (!draft.canCreate) ...[
          const SizedBox(height: 10),
          _InlineError(text: _reviewErrorMessage(loc, draft)),
        ],
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Small helpers
  // -------------------------------------------------------------------------

  String _sourceLabel(WikiEntryMeta? meta) {
    if (meta == null) return '';
    final source = meta.sourceName.trim();
    return source.isNotEmpty ? source : meta.source;
  }

  String _abilityName(AppLocalizations loc, String key) {
    switch (key.toUpperCase()) {
      case 'STR':
        return loc.strength;
      case 'DEX':
        return loc.dexterity;
      case 'CON':
        return loc.constitution;
      case 'INT':
        return loc.intelligence;
      case 'WIS':
        return loc.wisdom;
      case 'CHA':
        return loc.charisma;
      default:
        return _titleCase(key);
    }
  }

  String _abilityLabel(AppLocalizations loc, String key) {
    switch (key.toUpperCase()) {
      case 'STR':
        return loc.strengthShort;
      case 'DEX':
        return loc.dexterityShort;
      case 'CON':
        return loc.constitutionShort;
      case 'INT':
        return loc.intelligenceShort;
      case 'WIS':
        return loc.wisdomShort;
      case 'CHA':
        return loc.charismaShort;
      default:
        return key;
    }
  }

  String _saveName(AppLocalizations loc, String key) => _abilityName(loc, key);

  String _skillLabel(AppLocalizations loc, String key) {
    switch (key) {
      case 'acrobatics':
        return loc.skillAcrobatics;
      case 'animal_handling':
        return loc.skillAnimalHandling;
      case 'arcana':
        return loc.skillArcana;
      case 'athletics':
        return loc.skillAthletics;
      case 'deception':
        return loc.skillDeception;
      case 'history':
        return loc.skillHistory;
      case 'insight':
        return loc.skillInsight;
      case 'intimidation':
        return loc.skillIntimidation;
      case 'investigation':
        return loc.skillInvestigation;
      case 'medicine':
        return loc.skillMedicine;
      case 'nature':
        return loc.skillNature;
      case 'perception':
        return loc.skillPerception;
      case 'performance':
        return loc.skillPerformance;
      case 'persuasion':
        return loc.skillPersuasion;
      case 'religion':
        return loc.skillReligion;
      case 'sleight_of_hand':
        return loc.skillSleightOfHand;
      case 'stealth':
        return loc.skillStealth;
      case 'survival':
        return loc.skillSurvival;
      default:
        return _titleCase(key);
    }
  }

  String _optionLabel(AppLocalizations loc, String option) {
    final idx = option.indexOf(':');
    if (idx < 0) return option;
    final kind = option.substring(0, idx);
    final value = option.substring(idx + 1);
    switch (kind) {
      case 'skill':
      case 'expertise':
        return _skillLabel(loc, value);
      case 'tool':
        return '${loc.creatorToolProficiency}: ${_titleCase(value)}';
      case 'language':
        return '${loc.creatorLanguageProficiency}: ${_titleCase(value)}';
      case 'armor':
        return '${loc.creatorArmorProficiency}: ${_titleCase(value)}';
      case 'weapon':
        return '${loc.creatorWeaponProficiency}: ${_titleCase(value)}';
      case 'save':
        return '${loc.creatorSavingThrowProficiency}: ${_saveName(loc, value)}';
      default:
        return _titleCase(value);
    }
  }

  String _signed(int value) => value >= 0 ? '+$value' : '$value';

  String _titleList(Iterable<String> values) =>
      (values.toList()..sort()).map(_titleCase).join(', ');

  String _titleCase(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return cleaned;
    return cleaned
        .split(RegExp(r'[\s_-]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
}

// ---------------------------------------------------------------------------
// Reusable wizard widgets
// ---------------------------------------------------------------------------

class _InfoBanner extends StatelessWidget {
  final String text;
  final IconData icon;

  const _InfoBanner({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          p.gold.withValues(alpha: p.isDark ? 0.10 : 0.07),
          p.surfaceAlt,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.gold.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: p.gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.35,
                color: p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatefulWidget {
  final String text;

  const _InlineError({required this.text});

  @override
  State<_InlineError> createState() => _InlineErrorState();
}

class _InlineErrorState extends State<_InlineError>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DndMotion.short,
      value: 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (DndMotion.reduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: DndMotion.standardCurve,
    );
    final content = Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: p.error.withValues(alpha: p.isDark ? 0.12 : 0.08),
          borderRadius: BorderRadius.circular(DndRadius.sm),
          border: Border.all(color: p.error.withValues(alpha: 0.32)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, size: 17, color: p.error),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                widget.text,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.35,
                  color: p.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (DndMotion.reduceMotion(context)) return content;
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.12),
            end: Offset.zero,
          ).animate(curved),
          child: content,
        ),
      ),
    );
  }
}

class _OptionalStepHeader extends StatelessWidget {
  final String text;
  final String optionalLabel;

  const _OptionalStepHeader({required this.text, required this.optionalLabel});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DndBadge(label: optionalLabel),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.35,
                color: p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualChecklistCard extends StatelessWidget {
  final String? title;
  final List<ManualCheckItem> items;
  final Map<String, bool> checked;
  final void Function(String id, bool value) onChanged;

  const _ManualChecklistCard({
    this.title,
    required this.items,
    required this.checked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title ?? loc.creatorManualChecklist,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            loc.creatorManualChecklistHint,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.35,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in items) ...[
            Semantics(
              container: true,
              checked: checked[item.id] == true,
              label: item.title,
              hint: loc.creatorManualChecklistHint,
              onTap: () => onChanged(item.id, !(checked[item.id] == true)),
              excludeSemantics: true,
              child: InkWell(
                key: ValueKey('manual-check-${item.id}'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => onChanged(item.id, !(checked[item.id] == true)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        checked[item.id] == true
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 21,
                        color: checked[item.id] == true
                            ? p.accentTeal
                            : p.textMuted,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (item.description.trim().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  item.description,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    height: 1.35,
                                    color: p.textSecondary,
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
            ),
            if (item != items.last) Divider(height: 1, color: p.divider),
          ],
        ],
      ),
    );
  }
}

class _AbilityRow extends StatelessWidget {
  final String label;
  final Widget trailing;
  final Widget child;

  const _AbilityRow({
    required this.label,
    required this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
          const SizedBox(width: 10),
          trailing,
          const SizedBox(width: 6),
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: p.textMuted.withValues(alpha: 0.0),
          ),
        ],
      ),
    );
  }
}

class _BonusAssignmentRow extends StatelessWidget {
  final int amount;
  final List<String> allowed;
  final Set<String> unavailable;
  final String? value;
  final String Function(String key) abilityLabel;
  final ValueChanged<String?> onChanged;

  const _BonusAssignmentRow({
    super.key,
    required this.amount,
    required this.allowed,
    this.unavailable = const {},
    required this.value,
    required this.abilityLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final validValue = value != null && allowed.contains(value) ? value : null;
    final opts = allowed.toSet().toList();
    return Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            loc.creatorBonusSlot(amount),
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              color: p.accentTeal,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: opts.length == 1
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.border),
                  ),
                  child: Text(
                    abilityLabel(opts.first),
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 13.5),
                  ),
                )
              : Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: p.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DndDropdownButton<String>(
                    key: ValueKey('bonus-dropdown-$validValue'),
                    value: validValue,
                    isExpanded: true,
                    hint: Text(loc.creatorChoose),
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final option in opts)
                        DropdownMenuItem(
                          value: option,
                          enabled:
                              !unavailable.contains(option) ||
                              option == validValue,
                          child: Text(
                            abilityLabel(option),
                            style:
                                unavailable.contains(option) &&
                                    option != validValue
                                ? TextStyle(color: p.textMuted)
                                : null,
                          ),
                        ),
                    ],
                    onChanged: onChanged,
                  ),
                ),
        ),
      ],
    );
  }
}

class _DecisionSelector extends StatelessWidget {
  final ProficiencyDecision decision;
  final int requiredCount;
  final List<String> selected;
  final String Function(String option) optionLabel;
  final String kindLabel;
  final void Function(String option) onToggle;
  final VoidCallback? onPickMany;

  const _DecisionSelector({
    required this.decision,
    required this.requiredCount,
    required this.selected,
    required this.optionLabel,
    required this.kindLabel,
    required this.onToggle,
    this.onPickMany,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final complete = selected.length == requiredCount;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: p.isDark ? 0.55 : 0.7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: complete ? p.accentTeal.withValues(alpha: 0.5) : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_localizedCreatorSourceTitle(loc, decision.sourceTitle)} · $kindLabel',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                loc.creatorSelectedCount(selected.length, requiredCount),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: complete ? p.accentTeal : p.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (onPickMany != null)
            OutlinedButton.icon(
              key: ValueKey('decision-pick-${decision.id}'),
              onPressed: onPickMany,
              icon: const Icon(Icons.checklist_rounded, size: 18),
              label: Text(loc.creatorChooseOptions(requiredCount, kindLabel)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in decision.options)
                  FilterChip(
                    key: ValueKey('decision-${decision.id}-$option'),
                    label: Text(optionLabel(option)),
                    selected: selected.contains(option),
                    onSelected: (_) => onToggle(option),
                  ),
              ],
            ),
          if (selected.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              selected.map(optionLabel).join(', '),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: p.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionSelectionDialog extends StatefulWidget {
  final String title;
  final List<String> options;
  final List<String> initialSelected;
  final int maxCount;
  final String Function(String option) labelFor;

  const _OptionSelectionDialog({
    required this.title,
    required this.options,
    required this.initialSelected,
    required this.maxCount,
    required this.labelFor,
  });

  @override
  State<_OptionSelectionDialog> createState() => _OptionSelectionDialogState();
}

class _OptionSelectionDialogState extends State<_OptionSelectionDialog> {
  late List<String> _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final filtered = widget.options.where((o) {
      return widget.labelFor(o).toLowerCase().contains(_query.toLowerCase());
    }).toList();
    return DndDialog(
      key: const ValueKey('creator-option-dialog'),
      title: '${widget.title} (${_selected.length}/${widget.maxCount})',
      content: SizedBox(
        width: (MediaQuery.sizeOf(context).width - 100).clamp(220, 460),
        height: (MediaQuery.sizeOf(context).height * 0.48).clamp(220, 420),
        child: Column(
          children: [
            TextField(
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: loc.searchItems,
                prefixIcon: const Icon(Icons.search_rounded, size: 19),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final option in filtered)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        widget.labelFor(option),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                        ),
                      ),
                      value: _selected.contains(option),
                      onChanged:
                          _selected.length >= widget.maxCount &&
                              !_selected.contains(option)
                          ? null
                          : (checked) {
                              setState(() {
                                if (checked == true) {
                                  if (_selected.length < widget.maxCount) {
                                    _selected.add(option);
                                  }
                                } else {
                                  _selected.remove(option);
                                }
                              });
                            },
                    ),
                ],
              ),
            ),
            if (_selected.length > widget.maxCount)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  loc.creatorSelectedCount(_selected.length, widget.maxCount),
                  style: TextStyle(color: p.error, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.cancel),
        ),
        FilledButton(
          key: const ValueKey('creator-option-dialog-done'),
          onPressed: _selected.length == widget.maxCount
              ? () => Navigator.of(context).pop(_selected)
              : null,
          child: Text(loc.done),
        ),
      ],
    );
  }
}

class _SpellQuotaRow extends StatelessWidget {
  final SpellQuotaView quota;
  final String label;
  final VoidCallback onChange;
  final VoidCallback? onChangeClass;
  final VoidCallback? onSkipSpells;
  final bool showError;

  const _SpellQuotaRow({
    required this.quota,
    required this.label,
    required this.onChange,
    this.onChangeClass,
    this.onSkipSpells,
    this.showError = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final count = quota.selected.length;
    final satisfied = quota.satisfied;
    String? error;
    if (quota.hasDuplicateNames) {
      error = loc.creatorSpellDuplicateError;
    } else if (!satisfied) {
      if (quota.exact && quota.max != null) {
        error = loc.creatorSpellCountError(quota.max!);
      } else if (quota.min > 0 && count < quota.min) {
        error = loc.creatorSpellMinError;
      }
    }
    String? note;
    if (quota.note == 'classSpellCountsUnavailable') {
      note = loc.creatorSpellQuotaNoteFallback;
    } else if (quota.note == 'frequency:daily') {
      note = loc.creatorSpellQuotaFrequencyDaily;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              quota.exact
                  ? loc.creatorSelectedCount(count, quota.max ?? quota.min)
                  : loc.creatorSpellSelectedCount(count),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: satisfied && !quota.hasNoEligibleData
                    ? p.accentTeal
                    : p.warning,
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              key: ValueKey('spell-quota-${quota.id}'),
              onPressed: quota.eligible.isEmpty ? null : onChange,
              child: Text(
                count == 0 ? loc.creatorChoose : loc.creatorChangeSpells,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          quota.selected.isEmpty
              ? loc.creatorSpellEligibleNone(quota.eligible.length)
              : quota.selected.map((s) => s.name).join(', '),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            color: p.textSecondary,
          ),
        ),
        if (quota.hasNoEligibleData) ...[
          const SizedBox(height: 8),
          Text(
            loc.creatorSpellNoEligibleData,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.35,
              color: p.warning,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (onChangeClass != null)
                OutlinedButton(
                  key: const ValueKey('spell-quota-change-class'),
                  onPressed: onChangeClass,
                  child: Text(loc.creatorChangeClass),
                ),
              if (onSkipSpells != null)
                FilledButton(
                  key: const ValueKey('spell-quota-skip-spells'),
                  onPressed: onSkipSpells,
                  child: Text(loc.creatorSkipSpells),
                ),
            ],
          ),
        ],
        if (note != null) ...[
          const SizedBox(height: 4),
          Text(
            note,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.35,
              color: p.textSecondary,
            ),
          ),
        ],
        if (showError && error != null) ...[
          const SizedBox(height: 4),
          _InlineError(text: error),
        ],
      ],
    );
  }
}

class _OptionSummary extends StatelessWidget {
  final EquipmentOption option;
  final AppLocalizations loc;

  const _OptionSummary({required this.option, required this.loc});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final parts = <String>[
      if (option.items.isNotEmpty)
        option.items
            .map((i) => '${i.name}${i.quantity > 1 ? ' ×${i.quantity}' : ''}')
            .join(', '),
      if (!option.currency.isZero)
        loc.creatorCurrencySummary(
          option.currency.gp,
          option.currency.sp,
          option.currency.cp,
        ),
      if (option.flexible.isNotEmpty)
        option.flexible
            .map((f) => loc.creatorFlexibleCount(f.label, f.count))
            .join(', '),
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: p.isDark ? 0.55 : 0.7),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: p.border),
      ),
      child: Text(
        parts.isEmpty ? loc.creatorNone : parts.join(' · '),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          height: 1.35,
          color: p.textSecondary,
        ),
      ),
    );
  }
}

class _ReviewSection extends StatelessWidget {
  final String title;
  final VoidCallback onEdit;
  final String editLabel;
  final List<Widget> children;

  const _ReviewSection({
    required this.title,
    required this.onEdit,
    required this.editLabel,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return DndCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(editLabel),
                style: TextButton.styleFrom(foregroundColor: p.gold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }
}

class _ReviewLine extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: p.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
