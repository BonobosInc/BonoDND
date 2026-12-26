import 'dart:math' as math;

import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/dice/dice_tray_controller.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_expandable.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showDiceTray(
  BuildContext context, {
  required DiceTrayLaunch launch,
}) async {
  final size = MediaQuery.sizeOf(context);
  final wide = size.width >= 980;
  if (wide) {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: DndPalette.of(context).overlay,
      transitionDuration: DndMotion.medium,
      pageBuilder: (dialogContext, _, _) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: math.min(920, size.width * 0.74),
              height: size.height,
              child: DiceTrayPanel(launch: launch, isWide: true),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, _, child) {
        if (DndMotion.reduceMotion(context)) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: DndMotion.emphasizedCurve,
          reverseCurve: DndMotion.emphasizedAccelerate,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => SizedBox(
      height: size.height * 0.92,
      child: DiceTrayPanel(launch: launch),
    ),
  );
}

class DiceTrayPanel extends StatefulWidget {
  const DiceTrayPanel({super.key, required this.launch, this.isWide = false});

  final DiceTrayLaunch launch;
  final bool isWide;

  @override
  State<DiceTrayPanel> createState() => _DiceTrayPanelState();
}

class _DiceTrayPanelState extends State<DiceTrayPanel> {
  late final DiceTrayController _controller;
  final GlobalKey _stageAnchorKey = GlobalKey();
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = DiceTrayController(widget.launch);
    _controller.loadHistory();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setError(String? message) {
    if (!mounted) return;
    setState(() => _errorMessage = message);
  }

  void _revealStage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stageContext = _stageAnchorKey.currentContext;
      if (stageContext == null) return;
      final reduceMotion = DndMotion.reduceMotion(context);
      Scrollable.ensureVisible(
        stageContext,
        alignment: 0.04,
        duration: reduceMotion ? Duration.zero : DndMotion.medium,
        curve: DndMotion.standardCurve,
      );
    });
  }

  Future<void> _roll() async {
    final loc = AppLocalizations.of(context)!;
    _setError(null);
    try {
      await _controller.rollCurrent();
      _revealStage();
    } on DiceSetupSaveException {
      _setError(loc.rollSetupSaveFailed);
    } catch (_) {
      _setError(loc.rollFailed);
    }
  }

  Future<void> _repeat(DiceRollResult result) async {
    final loc = AppLocalizations.of(context)!;
    _setError(null);
    try {
      final repeated = await _controller.repeatRoll(result);
      if (repeated != null) _revealStage();
    } catch (_) {
      _setError(loc.rollFailed);
    }
  }

  Future<void> _rollCritical() async {
    final loc = AppLocalizations.of(context)!;
    _setError(null);
    try {
      final result = await _controller.rollCriticalDamage();
      if (result != null) _revealStage();
    } catch (_) {
      _setError(loc.rollFailed);
    }
  }

  Future<void> _retrySave() async {
    final loc = AppLocalizations.of(context)!;
    final ok = await _controller.retrySaveUnsavedResult();
    if (!ok) _setError(loc.rollSaveFailed);
  }

  Future<void> _clearHistory() async {
    final loc = AppLocalizations.of(context)!;
    final count = _controller.activeHistoryCount;
    if (count == 0) return;
    final scope = _controller.filter;
    final title = scope == DiceTrayFilter.all
        ? loc.rollClearAllHistoryTitle
        : loc.rollClearHistoryTitle;
    final message = switch (scope) {
      DiceTrayFilter.all => loc.rollClearAllHistoryMessage(count),
      DiceTrayFilter.character => loc.rollClearCharacterHistoryMessage(count),
      DiceTrayFilter.session => loc.rollClearSessionHistoryMessage(count),
    };
    final confirmLabel = scope == DiceTrayFilter.all
        ? loc.rollClearAllHistoryConfirm
        : loc.rollClearHistoryConfirm;
    final confirmed = await showDndConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: loc.cancel,
      iconAsset: DndIcons.roll,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      await _controller.clearActiveHistory();
    } catch (_) {
      _setError(loc.operationFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final header = Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: p.divider)),
          ),
          child: Row(
            children: [
              DndIconBadge(asset: DndIcons.roll, size: 42, iconSize: 23),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      loc.rollTrayTitle,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontSize: 21),
                    ),
                    Text(
                      loc.rollTraySubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: loc.close,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: DndIcon(DndIcons.close, size: 18, color: p.textSecondary),
              ),
            ],
          ),
        );

        final config = _TrayConfigSection(
          controller: _controller,
          onRoll: _controller.canRoll && !_controller.isRolling ? _roll : null,
        );

        final stageResult = _controller.stageResult;
        final Widget stageContent =
            _controller.historyLoading && stageResult == null
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: DndLoadingState()),
              )
            : stageResult == null
            ? _EmptyStage(isConfigured: _controller.isConfigured)
            : _ResultHero(
                key: ValueKey(stageResult.id),
                result: stageResult,
                onRepeat: _controller.isRolling
                    ? null
                    : () => _repeat(stageResult),
                onCritical:
                    _controller.canRollCriticalDamage && !_controller.isRolling
                    ? _rollCritical
                    : null,
              );
        final Widget stage = Container(
          key: _stageAnchorKey,
          child: stageResult == null
              ? stageContent
              : Semantics(
                  key: const ValueKey('roll-stage-announcement'),
                  liveRegion: true,
                  container: true,
                  label: _resultAnnouncement(context, loc, stageResult),
                  child: stageContent,
                ),
        );

        final history = _TrayHistorySection(
          controller: _controller,
          onRepeat: _controller.isRolling ? null : _repeat,
          onClear: _controller.activeHistoryCount == 0 || _controller.isRolling
              ? null
              : _clearHistory,
        );

        final inlineError =
            _errorMessage != null || _controller.hasUnsavedResult
            ? _buildInlineError(
                context,
                loc,
                p,
                _controller.hasUnsavedResult
                    ? loc.rollSaveFailed
                    : _errorMessage!,
                showRetry: _controller.hasUnsavedResult,
              )
            : null;

        final body = widget.isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 6,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 18, 18, 30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (inlineError != null) ...[
                            inlineError,
                            const SizedBox(height: 12),
                          ],
                          config,
                          const SizedBox(height: 16),
                          stage,
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, color: p.divider),
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
                      child: history,
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (inlineError != null) ...[
                      inlineError,
                      const SizedBox(height: 12),
                    ],
                    config,
                    const SizedBox(height: 16),
                    stage,
                    const SizedBox(height: 20),
                    history,
                  ],
                ),
              );

        return Material(
          color: p.surface,
          shape: widget.isWide
              ? RoundedRectangleBorder(
                  side: BorderSide(color: p.gold.withValues(alpha: 0.28)),
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(DndRadius.xl),
                  ),
                )
              : null,
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                header,
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInlineError(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
    String message, {
    required bool showRetry,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          p.error.withValues(alpha: p.isDark ? 0.16 : 0.10),
          p.card,
        ),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.error.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          DndIcon(DndIcons.hazard, size: 18, color: p.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.35,
                color: p.textPrimary,
              ),
            ),
          ),
          if (showRetry)
            TextButton(onPressed: _retrySave, child: Text(loc.retry))
          else
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              visualDensity: VisualDensity.compact,
              onPressed: () => _setError(null),
              icon: Icon(Icons.close_rounded, size: 18, color: p.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _TrayConfigSection extends StatelessWidget {
  const _TrayConfigSection({required this.controller, required this.onRoll});

  final DiceTrayController controller;
  final VoidCallback? onRoll;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndCard(
      padding: const EdgeInsets.all(14),
      accentColor: p.gold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _configTitle(context, controller),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              if (controller.isManual && !controller.manualExpression.isEmpty)
                TextButton(
                  onPressed: controller.isRolling
                      ? null
                      : controller.resetManual,
                  child: Text(loc.rollReset),
                ),
            ],
          ),
          if (controller.isManual) ...[
            const SizedBox(height: 4),
            Text(
              loc.rollPoolHint,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.35,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            DicePoolSelector(
              groups: controller.manualExpression.groups,
              totalDice: controller.manualExpression.totalDice,
              onAdd: controller.isRolling
                  ? null
                  : (type) => controller.setManualDie(
                      type,
                      (controller.manualExpression.groups
                                  .where((group) => group.type == type)
                                  .firstOrNull
                                  ?.count ??
                              0) +
                          1,
                    ),
              onRemove: controller.isRolling
                  ? null
                  : (type) => controller.setManualDie(
                      type,
                      ((controller.manualExpression.groups
                                      .where((group) => group.type == type)
                                      .firstOrNull
                                      ?.count ??
                                  1) -
                              1)
                          .clamp(0, 100),
                    ),
            ),
            const SizedBox(height: 12),
            _ModifierField(
              key: const ValueKey('manualModifier'),
              label: loc.rollModifierLabel,
              value: controller.manualExpression.modifier,
              enabled: !controller.isRolling,
              onChanged: controller.setManualModifier,
            ),
          ] else ...[
            if (controller.launch.kind == DiceTrayKind.weapon ||
                controller.launch.kind == DiceTrayKind.spell) ...[
              const SizedBox(height: 10),
              _ConfiguredSetupPanel(controller: controller),
              if (controller.hasVersatileWeapon) ...[
                const SizedBox(height: 10),
                _VersatileSelector(controller: controller),
              ],
              if (controller.hasUpcastSelector) ...[
                const SizedBox(height: 10),
                _UpcastSelector(controller: controller),
              ],
              if (controller.spellSaveAbilities.isNotEmpty) ...[
                const SizedBox(height: 10),
                _SpellSaveHint(controller: controller),
              ],
              const SizedBox(height: 12),
              _ActionSelector(controller: controller),
              const SizedBox(height: 12),
            ],
            if (_showModeSelector(controller)) ...[
              _ModeSelector(controller: controller),
              const SizedBox(height: 12),
            ],
            _TemporaryAdjustments(controller: controller),
          ],
          if (!controller.isManual) ...[
            if (_showModeSelector(controller) &&
                controller.currentExpression.supportsRollMode) ...[
              const SizedBox(height: 8),
            ] else if (!controller.currentExpression.supportsRollMode &&
                controller.launch.kind != DiceTrayKind.weapon &&
                controller.launch.kind != DiceTrayKind.spell) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  loc.rollModeHint,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    color: p.textMuted,
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          if (controller.currentExpression.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _emptyExpressionHint(context, controller),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: p.textSecondary,
                ),
              ),
            ),
          DndPrimaryButton(
            key: const ValueKey('diceRollButton'),
            label: controller.isRolling ? loc.rollRolling : loc.rollRollButton,
            iconAsset: DndIcons.roll,
            expand: true,
            isLoading: controller.isRolling,
            onPressed: onRoll,
          ),
        ],
      ),
    );
  }

  static bool _showModeSelector(DiceTrayController controller) {
    if (controller.launch.kind == DiceTrayKind.spell ||
        controller.launch.kind == DiceTrayKind.weapon) {
      return controller.modeAllowed;
    }
    return true;
  }

  static String _configTitle(
    BuildContext context,
    DiceTrayController controller,
  ) {
    final loc = AppLocalizations.of(context)!;
    switch (controller.launch.kind) {
      case DiceTrayKind.manual:
        return loc.rollPoolTitle;
      case DiceTrayKind.check:
      case DiceTrayKind.weapon:
      case DiceTrayKind.spell:
        final name = controller.launch.contextName.trim();
        return name.isEmpty ? loc.rollTrayTitle : name;
    }
  }

  static String _emptyExpressionHint(
    BuildContext context,
    DiceTrayController controller,
  ) {
    final loc = AppLocalizations.of(context)!;
    switch (controller.launch.kind) {
      case DiceTrayKind.manual:
        return loc.rollEmptyPool;
      case DiceTrayKind.weapon:
        return controller.action == DiceTrayAction.secondary
            ? loc.rollSetupDamageRequired
            : loc.rollSetupRequired;
      case DiceTrayKind.spell:
        if (!controller.primaryEnabled && !controller.secondaryEnabled) {
          return loc.rollSetupRequired;
        }
        return loc.rollSetupDamageRequired;
      case DiceTrayKind.check:
        return loc.rollEmptyPool;
    }
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final enabled = controller.modeAllowed && !controller.isRolling;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          loc.rollModeLabel.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SegmentedButton<RollMode>(
          showSelectedIcon: false,
          emptySelectionAllowed: false,
          selected: {enabled ? controller.effectiveMode : RollMode.normal},
          onSelectionChanged: enabled
              ? (selection) => controller.setMode(selection.first)
              : null,
          segments: [
            ButtonSegment(value: RollMode.normal, label: Text(loc.rollNormal)),
            ButtonSegment(
              value: RollMode.advantage,
              label: Text(loc.rollAdvantage),
            ),
            ButtonSegment(
              value: RollMode.disadvantage,
              label: Text(loc.rollDisadvantage),
            ),
          ],
        ),
        if (!controller.currentExpression.supportsRollMode ||
            !controller.modeAllowed)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              loc.rollModeHint,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: p.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionSelector extends StatelessWidget {
  const _ActionSelector({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final isSpell = controller.launch.kind == DiceTrayKind.spell;
    final primaryEnabled = controller.primaryEnabled;
    final secondaryEnabled = controller.secondaryEnabled;
    if (!primaryEnabled && !secondaryEnabled) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          loc.rollSelectAction.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(
                isSpell ? loc.rollSpellAttackAction : loc.rollActionAttack,
              ),
              selected: controller.action == DiceTrayAction.primary,
              onSelected: primaryEnabled && !controller.isRolling
                  ? (_) => controller.setAction(DiceTrayAction.primary)
                  : null,
            ),
            ChoiceChip(
              label: Text(
                isSpell ? loc.rollSpellDamageAction : loc.rollActionDamage,
              ),
              selected: controller.action == DiceTrayAction.secondary,
              onSelected: secondaryEnabled && !controller.isRolling
                  ? (_) => controller.setAction(DiceTrayAction.secondary)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _TemporaryAdjustments extends StatelessWidget {
  const _TemporaryAdjustments({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final hasChanges =
        controller.situationalModifier != 0 ||
        controller.tempDiceGroups.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border),
      ),
      child: DndExpansionSection(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        maintainState: true,
        title: Row(
          children: [
            Expanded(
              child: Text(
                loc.rollAdjustmentsTitle,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            if (hasChanges)
              TextButton(
                onPressed: controller.isRolling
                    ? null
                    : controller.clearTemporaryAdjustments,
                child: Text(loc.rollClearAdjustments),
              ),
          ],
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              loc.rollAdjustmentsHint,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                height: 1.35,
                color: p.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _ModifierField(
            key: const ValueKey('situationalModifier'),
            label: loc.rollSituationalModifier,
            value: controller.situationalModifier,
            enabled: !controller.isRolling,
            onChanged: controller.setSituationalModifier,
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              loc.rollBonusDice,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          DicePoolSelector(
            groups: controller.tempDiceGroups,
            totalDice: controller.currentExpression.totalDice,
            compact: true,
            keyPrefix: 'temp',
            onAdd: controller.isRolling ? null : controller.addTempDie,
            onRemove: controller.isRolling ? null : controller.removeTempDie,
          ),
        ],
      ),
    );
  }
}

class _VersatileSelector extends StatelessWidget {
  const _VersatileSelector({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final enabled = !controller.isRolling;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          loc.rollSetupDamageDice.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        KeyedSubtree(
          key: const ValueKey('roll-versatile-toggle'),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            emptySelectionAllowed: false,
            selected: {controller.weaponTwoHanded},
            onSelectionChanged: enabled
                ? (selection) => controller.setWeaponTwoHanded(selection.first)
                : null,
            segments: [
              ButtonSegment(value: false, label: Text(loc.rollWeaponOneHanded)),
              ButtonSegment(value: true, label: Text(loc.rollWeaponTwoHanded)),
            ],
          ),
        ),
      ],
    );
  }
}

class _UpcastSelector extends StatelessWidget {
  const _UpcastSelector({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final levels = controller.spellCastLevels;
    if (levels.length <= 1) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              loc.rollSpellCastLevel,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          DndDropdownButton<int>(
            key: const ValueKey('roll-spell-cast-level'),
            value: controller.spellCastLevel,
            underline: const SizedBox.shrink(),
            onChanged: controller.isRolling
                ? null
                : (value) {
                    if (value != null) controller.setSpellCastLevel(value);
                  },
            items: [
              for (final level in levels)
                DropdownMenuItem<int>(
                  value: level,
                  child: Text('${loc.level} $level'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpellSaveHint extends StatelessWidget {
  const _SpellSaveHint({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final saves = controller.spellSaveAbilities
        .map((ability) => _saveAbilityLabel(loc, ability))
        .join(', ');
    final dc = controller.spellSaveDc ?? 0;
    return Container(
      key: const ValueKey('roll-spell-save-hint'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined, size: 16, color: p.accentCyan),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              loc.rollSpellSaveHint(saves, '$dc'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _saveAbilityLabel(AppLocalizations loc, String raw) {
  switch (raw.trim().toLowerCase()) {
    case 'strength':
      return loc.strength;
    case 'dexterity':
      return loc.dexterity;
    case 'constitution':
      return loc.constitution;
    case 'intelligence':
      return loc.intelligence;
    case 'wisdom':
      return loc.wisdom;
    case 'charisma':
      return loc.charisma;
    default:
      return raw.trim();
  }
}

class _ConfiguredSetupPanel extends StatelessWidget {
  const _ConfiguredSetupPanel({required this.controller});

  final DiceTrayController controller;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final isWeapon = controller.launch.kind == DiceTrayKind.weapon;
    final manualSaved = controller.setupSaved && !controller.setupDirty;
    final automatic = controller.isAutomaticSetup;
    final damageGroups = isWeapon
        ? controller.weaponSetup.damageGroups
        : controller.spellSetup.damageGroups;
    final damageBonus = isWeapon
        ? controller.weaponSetup.damageBonus
        : controller.spellSetup.damageBonus;
    final String statusText;
    final Color statusColor;
    if (automatic) {
      statusText = loc.rollSetupAutomatic;
      statusColor = p.gold;
    } else if (!controller.canSaveSetup) {
      statusText = loc.rollSetupTemporary;
      statusColor = p.textSecondary;
    } else if (manualSaved) {
      statusText = loc.rollSetupSaved;
      statusColor = p.health;
    } else {
      statusText = loc.rollSetupUnsaved;
      statusColor = p.textSecondary;
    }

    return Container(
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border),
      ),
      child: DndExpansionSection(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        initiallyExpanded: !(manualSaved || automatic),
        title: Text(
          loc.rollSetupTitle,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
        subtitle: Text(
          statusText,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            color: statusColor,
          ),
        ),
        children: [
          if (isWeapon) ...[
            _AbilityDropdown(
              label: loc.rollSetupAttackAbility,
              value: controller.weaponSetup.attackAbility,
              enabled: !controller.isRolling,
              onChanged: (value) {
                final next = controller.weaponSetup.copyWith(
                  attackAbility: value,
                  clearAttackAbility: value == null,
                );
                controller.updateWeaponSetup(next);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                loc.rollSetupProficient,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: p.textPrimary,
                ),
              ),
              value: controller.weaponSetup.attackProficient,
              onChanged: controller.isRolling
                  ? null
                  : (value) => controller.updateWeaponSetup(
                      controller.weaponSetup.copyWith(attackProficient: value),
                    ),
            ),
            _ModifierField(
              key: const ValueKey('weaponAttackBonus'),
              label: loc.rollSetupAttackBonus,
              value: controller.weaponSetup.attackBonus,
              enabled: !controller.isRolling,
              onChanged: (value) => controller.updateWeaponSetup(
                controller.weaponSetup.copyWith(attackBonus: value),
              ),
            ),
            const SizedBox(height: 10),
            _AbilityDropdown(
              label: loc.rollSetupDamageAbility,
              value: controller.weaponSetup.damageAbility,
              enabled: !controller.isRolling,
              onChanged: (value) {
                final next = controller.weaponSetup.copyWith(
                  damageAbility: value,
                  clearDamageAbility: value == null,
                );
                controller.updateWeaponSetup(next);
              },
            ),
          ] else ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                loc.rollSetupAttackEnabled,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: p.textPrimary,
                ),
              ),
              value: controller.spellSetup.attackEnabled,
              onChanged: controller.isRolling
                  ? null
                  : (value) => controller.updateSpellSetup(
                      controller.spellSetup.copyWith(attackEnabled: value),
                    ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                loc.rollSetupDamageEnabled,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: p.textPrimary,
                ),
              ),
              value: controller.spellSetup.damageEnabled,
              onChanged: controller.isRolling
                  ? null
                  : (value) => controller.updateSpellSetup(
                      controller.spellSetup.copyWith(damageEnabled: value),
                    ),
            ),
          ],
          const SizedBox(height: 8),
          _ModifierField(
            key: const ValueKey('setupDamageBonus'),
            label: loc.rollSetupDamageBonus,
            value: damageBonus,
            enabled: !controller.isRolling,
            onChanged: (value) {
              if (isWeapon) {
                controller.updateWeaponSetup(
                  controller.weaponSetup.copyWith(damageBonus: value),
                );
              } else {
                controller.updateSpellSetup(
                  controller.spellSetup.copyWith(damageBonus: value),
                );
              }
            },
          ),
          const SizedBox(height: 10),
          Text(
            loc.rollSetupDamageDice.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          DicePoolSelector(
            groups: damageGroups,
            totalDice: damageGroups.fold(0, (sum, group) => sum + group.count),
            compact: true,
            keyPrefix: 'setup',
            onAdd: controller.isRolling ? null : controller.addSetupDamageDie,
            onRemove: controller.isRolling
                ? null
                : controller.removeSetupDamageDie,
          ),
          if (controller.canSaveSetup || controller.canResetToAutomatic) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (controller.canResetToAutomatic)
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const ValueKey('rollSetupResetAutomatic'),
                        onPressed: controller.isRolling
                            ? null
                            : controller.resetSetupToAutomatic,
                        child: Text(
                          loc.rollSetupResetAutomatic,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                if (controller.canResetToAutomatic && controller.canSaveSetup)
                  const SizedBox(width: 8),
                if (controller.canSaveSetup)
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: DndSecondaryButton(
                        key: const ValueKey('rollSetupSave'),
                        label: loc.rollSetupSave,
                        onPressed: controller.isRolling || manualSaved
                            ? null
                            : () => controller.saveSetupIfNeeded(
                                includeAutomatic: true,
                              ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AbilityDropdown extends StatelessWidget {
  const _AbilityDropdown({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: p.textSecondary,
              ),
            ),
          ),
          DndDropdownButton<String?>(
            value: value,
            underline: const SizedBox.shrink(),
            dropdownColor: p.cardElevated,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: p.textPrimary,
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(loc.rollSetupNone),
              ),
              for (final ability in const [
                'STR',
                'DEX',
                'CON',
                'INT',
                'WIS',
                'CHA',
              ])
                DropdownMenuItem<String?>(value: ability, child: Text(ability)),
            ],
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }
}

class DicePoolSelector extends StatelessWidget {
  const DicePoolSelector({
    super.key,
    required this.groups,
    required this.totalDice,
    required this.onAdd,
    required this.onRemove,
    this.compact = false,
    this.keyPrefix = '',
  });

  final List<DiceGroup> groups;
  final int totalDice;
  final ValueChanged<DiceType>? onAdd;
  final ValueChanged<DiceType>? onRemove;
  final bool compact;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final counts = <DiceType, int>{};
    for (final group in groups) {
      counts[group.type] = (counts[group.type] ?? 0) + group.count;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final type in DiceType.values)
              _DieTypeTile(
                key: ValueKey(
                  keyPrefix.isEmpty
                      ? 'diceTile-${type.id}'
                      : 'diceTile-$keyPrefix-${type.id}',
                ),
                type: type,
                count: counts[type] ?? 0,
                compact: compact,
                enabled: onAdd != null && totalDice < 100,
                onTap: onAdd == null ? null : () => onAdd!(type),
              ),
          ],
        ),
        if (groups.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final type in DiceType.values)
                if ((counts[type] ?? 0) > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: p.surfaceAlt,
                      borderRadius: BorderRadius.circular(DndRadius.pill),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '-1 ${type.notation}',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: onRemove == null
                              ? null
                              : () => onRemove!(type),
                          icon: Icon(
                            Icons.remove_rounded,
                            size: 16,
                            color: p.textSecondary,
                          ),
                        ),
                        Text(
                          '${counts[type]}${type.notation}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        IconButton(
                          tooltip: '+1 ${type.notation}',
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: onAdd == null || totalDice >= 100
                              ? null
                              : () => onAdd!(type),
                          icon: Icon(
                            Icons.add_rounded,
                            size: 16,
                            color: p.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DieTypeTile extends StatelessWidget {
  const _DieTypeTile({
    super.key,
    required this.type,
    required this.count,
    required this.compact,
    required this.enabled,
    required this.onTap,
  });

  final DiceType type;
  final int count;
  final bool compact;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final active = count > 0;
    return Opacity(
      opacity: enabled || active ? 1 : 0.45,
      child: DndPressable(
        enabled: enabled,
        pressedScale: 0.96,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(DndRadius.md),
          child: Container(
            width: compact ? 52 : 58,
            padding: EdgeInsets.symmetric(
              horizontal: 4,
              vertical: compact ? 5 : 7,
            ),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                (active ? p.gold : p.surfaceAlt).withValues(
                  alpha: active ? (p.isDark ? 0.14 : 0.10) : 0.45,
                ),
                p.surface,
              ),
              borderRadius: BorderRadius.circular(DndRadius.md),
              border: Border.all(
                color: active ? p.gold.withValues(alpha: 0.65) : p.border,
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DndIcon(
                      _dieAsset(type),
                      size: compact ? 22 : 25,
                      color: active ? p.gold : p.textSecondary,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      type.notation,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: active ? p.textPrimary : p.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (active)
                  Positioned(
                    right: -6,
                    top: -7,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.gold,
                        borderRadius: BorderRadius.circular(DndRadius.pill),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: p.onGold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModifierField extends StatefulWidget {
  const _ModifierField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final int value;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  State<_ModifierField> createState() => _ModifierFieldState();
}

class _ModifierFieldState extends State<_ModifierField> {
  late final TextEditingController _text;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: _signed(widget.value));
    _focus = FocusNode();
  }

  @override
  void didUpdateWidget(covariant _ModifierField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focus.hasFocus) {
      final parsed = int.tryParse(_text.text.replaceAll('+', ''));
      if (parsed != widget.value) _text.text = _signed(widget.value);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  static String _signed(int value) => value > 0 ? '+$value' : '$value';

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _text,
      focusNode: _focus,
      enabled: widget.enabled,
      keyboardType: const TextInputType.numberWithOptions(signed: true),
      decoration: InputDecoration(
        labelText: widget.label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
      ),
      onChanged: (raw) {
        final normalized = raw.trim().replaceAll('+', '');
        if (normalized.isEmpty || normalized == '-') {
          widget.onChanged(0);
          return;
        }
        final value = int.tryParse(normalized);
        if (value != null) widget.onChanged(value);
      },
    );
  }
}

class _TrayHistorySection extends StatelessWidget {
  const _TrayHistorySection({
    required this.controller,
    required this.onRepeat,
    required this.onClear,
  });

  final DiceTrayController controller;
  final ValueChanged<DiceRollResult>? onRepeat;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final rows = controller.earlierHistory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: DndSectionHeader(
                title: loc.rollPreviousRolls,
                iconAsset: DndIcons.roll,
              ),
            ),
            if (onClear != null)
              IconButton(
                tooltip: loc.rollClearHistory,
                onPressed: onClear,
                icon: Icon(
                  Icons.delete_sweep_outlined,
                  size: 20,
                  color: p.textSecondary,
                ),
              ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: Text(loc.rollFilterAll),
              selected: controller.filter == DiceTrayFilter.all,
              onSelected: controller.isRolling
                  ? null
                  : (_) => controller.selectFilter(DiceTrayFilter.all),
            ),
            if (controller.canFilterCharacter)
              ChoiceChip(
                label: Text(loc.rollFilterCharacter),
                selected: controller.filter == DiceTrayFilter.character,
                onSelected: controller.isRolling
                    ? null
                    : (_) => controller.selectFilter(DiceTrayFilter.character),
              ),
            if (controller.canFilterSession)
              ChoiceChip(
                label: Text(loc.rollFilterSession),
                selected: controller.filter == DiceTrayFilter.session,
                onSelected: controller.isRolling
                    ? null
                    : (_) => controller.selectFilter(DiceTrayFilter.session),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (controller.historyLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: DndLoadingState()),
          )
        else if (rows.isEmpty)
          _HistoryEmptyState(
            hasStage: controller.stageResult != null,
            error: controller.loadError != null,
          )
        else ...[
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _HistoryRow(
                result: row,
                expanded: controller.expandedHistoryId == row.id,
                onTap: () => controller.toggleHistory(row.id),
                onRepeat: onRepeat == null ? null : () => onRepeat!(row),
              ),
            ),
          if (controller.loadError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                loc.rollHistoryLoadFailed,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: p.error,
                ),
              ),
            ),
          if (controller.hasMoreHistory || controller.loadingMoreHistory)
            Center(
              child: TextButton.icon(
                key: const ValueKey('roll-history-load-more'),
                onPressed: controller.loadingMoreHistory || controller.isRolling
                    ? null
                    : controller.loadMoreHistory,
                icon: controller.loadingMoreHistory
                    ? const DndCircularProgressIndicator(
                        size: DndSpinnerSize.compact,
                      )
                    : const Icon(Icons.expand_more_rounded, size: 18),
                label: Text(
                  controller.loadingMoreHistory
                      ? loc.rollLoadingOlder
                      : loc.rollLoadOlder,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _HistoryEmptyState extends StatelessWidget {
  const _HistoryEmptyState({required this.hasStage, required this.error});

  final bool hasStage;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        children: [
          DndIcon(DndIcons.roll, size: 24, color: p.textMuted),
          const SizedBox(height: 8),
          Text(
            error
                ? loc.rollHistoryLoadFailed
                : hasStage
                ? loc.rollNoEarlierRolls
                : loc.rollHistoryEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
          if (!hasStage && !error) ...[
            const SizedBox(height: 4),
            Text(
              loc.rollHistoryEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.35,
                color: p.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.result,
    required this.expanded,
    required this.onTap,
    required this.onRepeat,
  });

  final DiceRollResult result;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback? onRepeat;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceAlt.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(
          color: expanded ? p.gold.withValues(alpha: 0.45) : p.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(DndRadius.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 6, 9),
              child: Row(
                children: [
                  Container(
                    constraints: const BoxConstraints(minWidth: 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.11),
                      borderRadius: BorderRadius.circular(DndRadius.sm),
                    ),
                    child: Text(
                      '${result.total}',
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.gold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _contextTitle(context, result),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          _expressionSummary(context, result),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _timeLabel(context, result.createdAt.toLocal()),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      color: p.textMuted,
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: p.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            Divider(height: 1, color: p.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: _ResultBody(
                result: result,
                compact: true,
                onRepeat: onRepeat,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyStage extends StatelessWidget {
  const _EmptyStage({required this.isConfigured});

  final bool isConfigured;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: p.surfaceGradient,
        borderRadius: BorderRadius.circular(DndRadius.lg),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        children: [
          DndIconBadge(asset: DndIcons.d20, size: 48, iconSize: 26),
          const SizedBox(height: 12),
          Text(
            loc.rollStageEmptyTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cinzel',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isConfigured
                ? loc.rollStageEmptyConfiguredBody
                : loc.rollStageEmptyBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.4,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultHero extends StatefulWidget {
  const _ResultHero({
    super.key,
    required this.result,
    required this.onRepeat,
    required this.onCritical,
  });

  final DiceRollResult result;
  final VoidCallback? onRepeat;
  final VoidCallback? onCritical;

  @override
  State<_ResultHero> createState() => _ResultHeroState();
}

class _ResultHeroState extends State<_ResultHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _settle;
  bool _revealed = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController(vsync: this, duration: DndMotion.diceSettle)
      ..addListener(() {
        if (!_revealed && _settle.value >= 0.44) {
          setState(() => _revealed = true);
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    if (DndMotion.reduceMotion(context)) {
      _settle.value = 1;
      _revealed = true;
    } else {
      _settle.forward();
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return AnimatedBuilder(
      animation: _settle,
      builder: (context, _) {
        if (!_revealed) {
          return Container(
            constraints: const BoxConstraints(minHeight: 210),
            decoration: BoxDecoration(
              gradient: p.surfaceGradient,
              borderRadius: BorderRadius.circular(DndRadius.lg),
              border: Border.all(color: p.gold.withValues(alpha: 0.35)),
            ),
            child: Center(
              child: _SettlingDice(
                result: widget.result,
                progress: _settle.value,
              ),
            ),
          );
        }
        final local = _settle.value <= 0.44
            ? 0.0
            : DndMotion.emphasizedCurve.transform(
                ((_settle.value - 0.44) / 0.56).clamp(0.0, 1.0),
              );
        return Opacity(
          opacity: local.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.975 + 0.025 * local,
            child: Container(
              decoration: BoxDecoration(
                gradient: p.surfaceGradient,
                borderRadius: BorderRadius.circular(DndRadius.lg),
                border: Border.all(color: p.gold.withValues(alpha: 0.35)),
                boxShadow: [
                  BoxShadow(
                    color: p.gold.withValues(alpha: p.isDark ? 0.08 : 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(14),
              child: _ResultBody(
                result: widget.result,
                onRepeat: widget.onRepeat,
                onCritical: widget.onCritical,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SettlingDice extends StatelessWidget {
  const _SettlingDice({required this.result, required this.progress});

  final DiceRollResult result;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = DndMotion.reduceMotion(context);
    final types = <DiceType>[];
    for (final group in result.rolledGroups) {
      for (var i = 0; i < group.dice.length && types.length < 10; i++) {
        types.add(group.type);
      }
    }
    final t = DndMotion.emphasizedCurve.transform(
      (progress / 0.44).clamp(0.0, 1.0),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < types.length; i++)
          Transform.translate(
            offset: reduceMotion
                ? Offset.zero
                : Offset(
                    math.sin(t * math.pi * 3 + i) * 6 * (1 - t),
                    -math.cos(t * math.pi * 2 + i) * 8 * (1 - t),
                  ),
            child: Transform.rotate(
              angle: reduceMotion ? 0 : math.sin(i + 1) * 0.18 * (1 - t),
              child: DieToken(
                type: types[i],
                value: 0,
                size: 42,
                faceDown: true,
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({
    required this.result,
    required this.onRepeat,
    this.onCritical,
    this.compact = false,
  });

  final DiceRollResult result;
  final VoidCallback? onRepeat;
  final VoidCallback? onCritical;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final outcome = result.attackOutcome;
    final badges = <Widget>[];
    if (result.isCritical) {
      badges.add(
        DndBadge(
          label: loc.rollCriticalDamage,
          iconAsset: DndIcons.damageIcon('slashing'),
          color: p.accentOrange,
        ),
      );
    } else if (outcome == RollAttackOutcome.natural20) {
      badges.add(
        DndBadge(
          label: loc.rollCriticalHit,
          iconAsset: DndIcons.d20,
          color: p.accentOrange,
        ),
      );
    } else if (outcome == RollAttackOutcome.natural1) {
      badges.add(
        DndBadge(
          label: loc.rollCriticalMiss,
          iconAsset: DndIcons.disadvantage,
          color: p.error,
        ),
      );
    } else if (result.keptD20Value == 20) {
      badges.add(
        DndBadge(
          label: loc.rollNatural20,
          iconAsset: DndIcons.d20,
          color: p.gold,
        ),
      );
    } else if (result.keptD20Value == 1) {
      badges.add(
        DndBadge(
          label: loc.rollNatural1,
          iconAsset: DndIcons.d20,
          color: p.textSecondary,
        ),
      );
    }
    if (result.mode != RollMode.normal) {
      badges.add(
        DndBadge(
          label: result.mode == RollMode.advantage
              ? loc.rollAdvantage
              : loc.rollDisadvantage,
          iconAsset: result.mode == RollMode.advantage
              ? DndIcons.advantage
              : DndIcons.disadvantage,
          color: result.mode == RollMode.advantage
              ? p.accentTeal
              : p.accentPink,
        ),
      );
    }

    final metaParts = <String>[
      if (result.characterName != null &&
          result.characterName!.trim().isNotEmpty)
        result.characterName!.trim(),
      if (result.sessionName != null && result.sessionName!.trim().isNotEmpty)
        '${loc.rollFilterSession}: ${result.sessionName!.trim()}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!compact) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _contextTitle(context, result),
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        metaParts.join(' · '),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                _timeLabel(context, result.createdAt.toLocal()),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (badges.isNotEmpty) ...[
          Wrap(spacing: 6, runSpacing: 6, children: badges),
          const SizedBox(height: 10),
        ],
        _ResultDice(result: result, compact: compact),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: p.surfaceAlt.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(DndRadius.md),
            border: Border.all(color: p.divider),
          ),
          child: Row(
            children: [
              Expanded(
                child: _Breakdown(result: result, compact: compact),
              ),
              const SizedBox(width: 10),
              Text(
                loc.rollTotal.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.7,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${result.total}',
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: compact ? 25 : 32,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: p.gold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (onCritical != null)
              DndPrimaryButton(
                label: loc.rollRollCriticalDamage,
                iconAsset: DndIcons.roll,
                onPressed: onCritical,
              ),
            DndSecondaryButton(
              label: loc.rollRepeatRoll,
              iconAsset: DndIcons.roll,
              onPressed: onRepeat,
            ),
          ],
        ),
      ],
    );
  }
}

class _ResultDice extends StatelessWidget {
  const _ResultDice({required this.result, required this.compact});

  final DiceRollResult result;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final tokenSize = compact
        ? 36.0
        : result.rolledGroups.fold<int>(0, (sum, g) => sum + g.dice.length) > 12
        ? 32.0
        : 44.0;
    return Wrap(
      spacing: 8,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        for (final group in result.rolledGroups)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < group.dice.length; i++)
                    _DieResult(
                      type: group.type,
                      die: group.dice[i],
                      size: tokenSize,
                      advantagePair:
                          group.type == DiceType.d20 && group.dice.length == 2,
                      lastInPair: i == group.dice.length - 1,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _groupLabel(context, group),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.4,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _DieResult extends StatelessWidget {
  const _DieResult({
    required this.type,
    required this.die,
    required this.size,
    required this.advantagePair,
    required this.lastInPair,
  });

  final DiceType type;
  final RolledDie die;
  final double size;
  final bool advantagePair;
  final bool lastInPair;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final token = Opacity(
      opacity: die.kept ? 1 : 0.36,
      child: DieToken(
        type: type,
        value: die.value,
        size: size,
        highlighted: advantagePair && die.kept,
      ),
    );
    if (!advantagePair) return token;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        token,
        const SizedBox(height: 2),
        Text(
          die.kept ? loc.rollKept : loc.rollDropped,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            color: die.kept ? p.gold : p.textMuted,
          ),
        ),
      ],
    );
  }
}

class DieToken extends StatelessWidget {
  const DieToken({
    super.key,
    required this.type,
    required this.value,
    required this.size,
    this.highlighted = false,
    this.faceDown = false,
  });

  final DiceType type;
  final int value;
  final double size;
  final bool highlighted;
  final bool faceDown;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final valueText = faceDown ? '?' : '$value';
    final fontSize = valueText.length >= 3
        ? size * 0.28
        : valueText.length == 2
        ? size * 0.34
        : size * 0.40;
    return Semantics(
      label: faceDown ? '?' : '${type.notation} $value',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DieTokenPainter(
            type: type,
            fill: Color.alphaBlend(
              (highlighted ? p.gold : p.surfaceAlt).withValues(
                alpha: highlighted
                    ? (p.isDark ? 0.20 : 0.14)
                    : (p.isDark ? 0.62 : 0.45),
              ),
              p.surface,
            ),
            border: highlighted ? p.gold : p.gold.withValues(alpha: 0.55),
            innerBorder: p.border,
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(
                top: type == DiceType.d4 ? size * 0.10 : 0,
              ),
              child: Text(
                valueText,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  color: highlighted ? p.gold : p.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DieTokenPainter extends CustomPainter {
  const _DieTokenPainter({
    required this.type,
    required this.fill,
    required this.border,
    required this.innerBorder,
  });

  final DiceType type;
  final Color fill;
  final Color border;
  final Color innerBorder;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide / 2;
    final path = Path();
    switch (type) {
      case DiceType.d4:
        path
          ..moveTo(center.dx, radius * 0.16)
          ..lineTo(size.width - radius * 0.18, size.height - radius * 0.18)
          ..lineTo(radius * 0.18, size.height - radius * 0.18)
          ..close();
      case DiceType.d6:
        path.addRRect(
          RRect.fromRectAndRadius(
            rect.deflate(size.shortestSide * 0.08),
            Radius.circular(size.shortestSide * 0.16),
          ),
        );
      case DiceType.d8:
        path
          ..moveTo(center.dx, radius * 0.12)
          ..lineTo(size.width - radius * 0.14, center.dy)
          ..lineTo(center.dx, size.height - radius * 0.12)
          ..lineTo(radius * 0.14, center.dy)
          ..close();
      case DiceType.d10:
        path
          ..moveTo(center.dx, radius * 0.10)
          ..lineTo(size.width - radius * 0.20, radius * 0.92)
          ..lineTo(center.dx, size.height - radius * 0.10)
          ..lineTo(radius * 0.20, radius * 0.92)
          ..close();
      case DiceType.d12:
      case DiceType.d20:
        _regularPolygon(
          path,
          center,
          radius * 0.90,
          type == DiceType.d20 ? 6 : 5,
        );
      case DiceType.d100:
        _regularPolygon(path, center, radius * 0.88, 10);
    }
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.3, size.shortestSide * 0.035),
    );
    canvas.save();
    canvas.clipPath(path);
    final inner = Path();
    switch (type) {
      case DiceType.d20:
      case DiceType.d12:
      case DiceType.d100:
        _regularPolygon(
          inner,
          center,
          radius * 0.72,
          type == DiceType.d20
              ? 6
              : type == DiceType.d12
              ? 5
              : 10,
        );
      case DiceType.d4:
        inner
          ..moveTo(center.dx, radius * 0.42)
          ..lineTo(size.width - radius * 0.38, size.height - radius * 0.36)
          ..lineTo(radius * 0.38, size.height - radius * 0.36)
          ..close();
      case DiceType.d8:
        _regularPolygon(inner, center, radius * 0.68, 4);
      case DiceType.d10:
        inner
          ..moveTo(center.dx, radius * 0.34)
          ..lineTo(size.width - radius * 0.37, radius * 0.88)
          ..lineTo(center.dx, size.height - radius * 0.34)
          ..lineTo(radius * 0.37, radius * 0.88)
          ..close();
      case DiceType.d6:
        inner.addRRect(
          RRect.fromRectAndRadius(
            rect.deflate(size.shortestSide * 0.19),
            Radius.circular(size.shortestSide * 0.09),
          ),
        );
    }
    canvas.drawPath(
      inner,
      Paint()
        ..color = innerBorder.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    canvas.restore();
  }

  void _regularPolygon(Path path, Offset center, double radius, int sides) {
    for (var i = 0; i < sides; i++) {
      final angle = -math.pi / 2 + (math.pi * 2 * i) / sides;
      final point = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
  }

  @override
  bool shouldRepaint(covariant _DieTokenPainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.fill != fill ||
        oldDelegate.border != border ||
        oldDelegate.innerBorder != innerBorder;
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.result, required this.compact});

  final DiceRollResult result;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final parts = <String>[];
    for (final group in result.rolledGroups) {
      final kept = group.dice
          .where((die) => die.kept)
          .fold<int>(0, (sum, die) => sum + die.value);
      final count = group.dice.where((die) => die.kept).length;
      parts.add('$count${group.type.notation} $kept');
    }
    for (final source in result.expression.modifierSources) {
      if (source.value == 0) continue;
      final label = _modifierLabel(loc, source);
      parts.add('$label ${_signed(source.value)}');
    }
    return Text(
      parts.isEmpty ? '0' : parts.join(' + '),
      maxLines: compact ? 3 : 4,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: compact ? 11.5 : 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: p.textSecondary,
      ),
    );
  }
}

String _dieAsset(DiceType type) {
  switch (type) {
    case DiceType.d4:
      return DndIcons.d4;
    case DiceType.d6:
      return DndIcons.d6;
    case DiceType.d8:
      return DndIcons.d8;
    case DiceType.d10:
    case DiceType.d100:
      return DndIcons.d10;
    case DiceType.d12:
      return DndIcons.d12;
    case DiceType.d20:
      return DndIcons.d20;
  }
}

String _resultAnnouncement(
  BuildContext context,
  AppLocalizations loc,
  DiceRollResult result,
) {
  return loc.rollResultAnnouncement(
    _contextTitle(context, result),
    '${result.total}',
  );
}

String _contextTitle(BuildContext context, DiceRollResult result) {
  final loc = AppLocalizations.of(context)!;
  final kind = switch (result.contextKind) {
    RollContextKind.custom => loc.rollContextCustom,
    RollContextKind.abilityCheck => loc.rollContextAbilityCheck,
    RollContextKind.savingThrow => loc.rollContextSavingThrow,
    RollContextKind.skillCheck => loc.rollContextSkillCheck,
    RollContextKind.initiative => loc.rollContextInitiative,
    RollContextKind.weaponAttack => loc.rollContextWeaponAttack,
    RollContextKind.weaponDamage => loc.rollContextWeaponDamage,
    RollContextKind.spellAttack => loc.rollContextSpellAttack,
    RollContextKind.spellDamage => loc.rollContextSpellDamage,
  };
  final name = result.contextName.trim();
  return name.isEmpty ? kind : '$kind · $name';
}

String _groupLabel(BuildContext context, RolledGroup group) {
  final loc = AppLocalizations.of(context)!;
  final label = group.label;
  if (label == kBonusDiceLabel) return loc.rollBonusDiceLabel;
  if (label != null && label.trim().isNotEmpty) return label.trim();
  if (group.dice.any((die) => !die.kept)) {
    return group.type.notation;
  }
  return group.type.notation;
}

String _expressionSummary(BuildContext context, DiceRollResult result) {
  final loc = AppLocalizations.of(context)!;
  final pieces = <String>[];
  for (final group in result.expression.groups) {
    pieces.add(group.notation);
  }
  final modifier = result.expression.modifier;
  if (modifier != 0) pieces.add(_signed(modifier));
  final expr = pieces.join(' ');
  final mode = result.mode == RollMode.normal
      ? ''
      : ' · ${result.mode == RollMode.advantage ? loc.rollAdvantage : loc.rollDisadvantage}';
  return '$expr$mode';
}

String _modifierLabel(AppLocalizations loc, RollModifierSource source) {
  switch (source.key) {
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
    case 'proficiency':
      return loc.rollSourceProficiency;
    case 'expertise':
      return loc.rollSourceExpertise;
    case 'jack':
      return loc.rollSourceJack;
    case 'situational':
      return loc.rollSourceSituational;
    case 'weaponBonus':
      return loc.rollSourceWeaponBonus;
    case 'spellAttack':
      return loc.rollSourceSpellAttack;
    case 'spellcastingAbility':
      return loc.spellcastingability;
    case 'damageBonus':
      return loc.rollSourceDamageBonus;
    case 'initiative':
      return loc.rollSourceInitiative;
    case 'initiativeBonus':
      return loc.rollSourceInitiativeBonus;
    case 'foundryTotal':
      return loc.rollSourceFoundryTotal;
    case 'skill':
      return loc.rollSourceSkill;
    case 'modifier':
      return loc.rollSourceModifier;
    case 'bonus':
      return loc.rollSourceBonus;
    default:
      return source.label?.trim().isNotEmpty == true
          ? source.label!.trim()
          : loc.rollSourceOther;
  }
}

String _signed(int value) => value > 0 ? '+$value' : '$value';

String _timeLabel(BuildContext context, DateTime local) {
  final now = DateTime.now();
  final time = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return time;
  }
  return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}. $time';
}
