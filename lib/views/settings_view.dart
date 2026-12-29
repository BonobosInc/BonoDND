import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:dnd/main.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/configs/app_links.dart';
import 'package:dnd/configs/changelog.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/backup/backup_controller.dart';
import 'package:dnd/backup/backup_scope.dart';
import 'package:dnd/backup/local/backup_settings.dart';
import 'package:dnd/configs/units.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/theme/dnd_typography.dart';
import 'package:dnd/views/whats_new_page.dart';
import 'package:dnd/views/backup/backups_view.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class _DeviceNameDialog extends StatefulWidget {
  final String initialName;

  const _DeviceNameDialog({required this.initialName});

  @override
  State<_DeviceNameDialog> createState() => _DeviceNameDialogState();
}

class _DeviceNameDialogState extends State<_DeviceNameDialog> {
  late final TextEditingController _controller;
  late bool _valid;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
    _valid = BackupSettings.normalizeDeviceLabel(widget.initialName).isNotEmpty;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndDialog(
      title: loc.deviceNameTitle,
      iconAsset: DndIcons.person,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('device-name-field'),
            controller: _controller,
            maxLength: BackupSettings.maxDeviceLabelLength,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: loc.deviceNameLabel,
              hintText: loc.deviceNameHint,
            ),
            onChanged: (value) {
              final next = BackupSettings.normalizeDeviceLabel(value)
                  .isNotEmpty;
              if (next != _valid) setState(() => _valid = next);
            },
          ),
          const SizedBox(height: 4),
          Text(
            loc.deviceNameHelper,
            style: DndTypography.bodySmall.copyWith(
              color: p.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
      actions: [
        DndSecondaryButton(
          key: const ValueKey('device-name-cancel'),
          label: loc.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        DndPrimaryButton(
          key: const ValueKey('device-name-save'),
          label: loc.save,
          onPressed: _valid
              ? () => Navigator.of(context).pop(_controller.text)
              : null,
        ),
      ],
    );
  }
}

class SettingsPage extends StatefulWidget {
  /// Explicit override for tests. When null, support is detected at runtime.
  final bool? showUpdateChecks;

  /// Optional test hook replacing the real update check.
  final Future<UpdateCheckResult> Function(BuildContext context)? updateChecker;

  /// Optional test hooks for sharing and rating; defaults use platform APIs.
  final Future<AppShareOutcome> Function(String message)? shareApp;
  final Future<bool> Function()? rateApp;

  /// Explicit Android override for widget tests.
  final bool? isAndroid;

  const SettingsPage({
    super.key,
    this.showUpdateChecks,
    this.updateChecker,
    this.shareApp,
    this.rateApp,
    this.isAndroid,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool? _showUpdates;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    if (widget.showUpdateChecks != null) {
      _showUpdates = widget.showUpdateChecks;
    } else {
      _resolveUpdateSupport();
    }
  }

  Future<void> _resolveUpdateSupport() async {
    final supported = await isInAppUpdateSupported();
    if (!mounted) return;
    setState(() => _showUpdates = supported);
  }

  bool get _isAndroid =>
      widget.isAndroid ??
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  Future<void> _shareApp() async {
    final loc = AppLocalizations.of(context)!;
    final message = loc.shareAppMessage(playStoreListingUrl);
    try {
      final outcome = await (widget.shareApp ?? shareBonoDnd)(message);
      if (!mounted) return;
      if (outcome == AppShareOutcome.copied) {
        showDndSnackBar(context, loc.shareLinkCopied);
      }
    } catch (_) {
      if (!mounted) return;
      showDndErrorSnackBar(context, loc.shareAppFailed);
    }
  }

  Future<void> _rateApp() async {
    final loc = AppLocalizations.of(context)!;
    try {
      final opened = await (widget.rateApp ?? openPlayStoreRating)();
      if (!mounted) return;
      if (!opened) {
        showDndErrorSnackBar(context, loc.rateAppFailed);
      }
    } catch (_) {
      if (!mounted) return;
      showDndErrorSnackBar(context, loc.rateAppFailed);
    }
  }

  Future<void> _editDeviceName(BackupController controller) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _DeviceNameDialog(initialName: controller.deviceLabel),
    );
    if (result != null && mounted) {
      await controller.renameDevice(result);
    }
  }

  Future<void> _runUpdateCheck() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    UpdateCheckResult result;
    try {
      final checker = widget.updateChecker;
      result = checker != null
          ? await checker(context)
          : await checkForUpdateResult(context, forceCheck: true);
    } catch (_) {
      result = const UpdateCheckResult.failed();
    }
    if (!mounted) return;
    setState(() => _checkingUpdate = false);
    final loc = AppLocalizations.of(context)!;
    switch (result.status) {
      case UpdateCheckStatus.upToDate:
        showDndSnackBar(context, loc.updateUpToDate);
        break;
      case UpdateCheckStatus.failed:
        showDndErrorSnackBar(context, loc.updateCheckFailed);
        break;
      case UpdateCheckStatus.updateAvailable:
      case UpdateCheckStatus.skipped:
      case UpdateCheckStatus.unsupported:
        break;
    }
  }

  Widget _attributionRow(
    BuildContext context, {
    required String iconAsset,
    required String text,
  }) {
    final p = DndPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DndIcon(iconAsset, size: 18, color: p.gold),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.5,
              color: p.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _rowLeading(BuildContext context, String iconAsset, Color color) {
    return DndIconBadge(asset: iconAsset, size: 40, iconSize: 21, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final backupController = BackupScope.maybeOf(context);

    return Scaffold(
      appBar: DndAppBar(
        title: localizations.settings,
        iconAsset: DndIcons.settings,
      ),
      body: DndBackdrop(
        child: DndSafeScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndSectionHeader(
                    title: localizations.appearance,
                    subtitle: localizations.appearanceSubtitle,
                    iconAsset: DndIcons.light,
                  ),
                  const SizedBox(height: 12),
                  DndCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ValueListenableBuilder<bool>(
                          valueListenable: isDarkMode,
                          builder: (context, value, _) {
                            return InkWell(
                              key: const ValueKey('settings-theme-row'),
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                isDarkMode.value = !value;
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  10,
                                  12,
                                ),
                                child: Row(
                                  children: [
                                    _rowLeading(
                                      context,
                                      value ? DndIcons.light : DndIcons.star,
                                      value ? p.gold : p.accentCyan,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            localizations.darkMode,
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w600,
                                              color: p.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            localizations.themeSubtitle,
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12.5,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Switch(
                                      value: value,
                                      onChanged: (bool newValue) {
                                        isDarkMode.value = newValue;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        Divider(height: 1, color: p.divider),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Row(
                            children: [
                              _rowLeading(context, DndIcons.chat, p.accentTeal),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      localizations.language,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      localizations.languageSubtitle,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12.5,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ValueListenableBuilder<Locale>(
                                valueListenable: appLocale,
                                builder: (context, value, child) {
                                  return DropdownButtonHideUnderline(
                                    child: DndDropdownButton<Locale>(
                                      value: value,
                                      borderRadius: BorderRadius.circular(12),
                                      dropdownColor: p.cardElevated,
                                      icon: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: p.gold,
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: p.textPrimary,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: Locale('en'),
                                          child: Text('English'),
                                        ),
                                        DropdownMenuItem(
                                          value: Locale('de'),
                                          child: Text('Deutsch'),
                                        ),
                                      ],
                                      onChanged: (Locale? newLocale) async {
                                        if (newLocale != null) {
                                          appLocale.value = newLocale;
                                          await saveLocale(newLocale);
                                        }
                                      },
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: p.divider),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Row(
                            children: [
                              _rowLeading(
                                context,
                                DndIcons.explore,
                                p.accentOrange,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      localizations.units,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      localizations.unitsSubtitle,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12.5,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ValueListenableBuilder<UnitSystem>(
                                valueListenable: appUnits,
                                builder: (context, value, child) {
                                  return DropdownButtonHideUnderline(
                                    child: DndDropdownButton<UnitSystem>(
                                      key: const ValueKey(
                                        'settings-units-dropdown',
                                      ),
                                      value: value,
                                      borderRadius: BorderRadius.circular(12),
                                      dropdownColor: p.cardElevated,
                                      icon: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: p.gold,
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w500,
                                        color: p.textPrimary,
                                      ),
                                      items: [
                                        DropdownMenuItem(
                                          value: UnitSystem.imperial,
                                          child: Text(
                                            localizations.unitImperial,
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: UnitSystem.metric,
                                          child: Text(localizations.unitMetric),
                                        ),
                                      ],
                                      onChanged: (UnitSystem? newUnits) async {
                                        if (newUnits == null) return;
                                        appUnits.value = newUnits;
                                        await saveUnitsPreference(newUnits);
                                      },
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  DndSectionHeader(
                    title: localizations.backupsSyncSection,
                    subtitle: localizations.backupsSyncSubtitle,
                    iconAsset: DndIcons.spellbook,
                  ),
                  const SizedBox(height: 12),
                  DndActionTile(
                    key: const ValueKey('settings-cloud-backup-row'),
                    title: localizations.backupsSettingsRow,
                    subtitle: localizations.backupsSyncSubtitle,
                    iconAsset: DndIcons.spellbook,
                    accentColor: p.accentTeal,
                    onTap: () {
                      DndNavigator.push(context, (_) => const BackupsPage());
                    },
                  ),
                  const SizedBox(height: 10),
                  AnimatedBuilder(
                    animation:
                        backupController ??
                        const AlwaysStoppedAnimation<double>(0),
                    builder: (context, _) {
                      if (backupController == null) {
                        return const SizedBox.shrink();
                      }
                      return DndActionTile(
                        key: const ValueKey('settings-device-name-row'),
                        title: localizations.deviceNameTitle,
                        subtitle: backupController.deviceLabel,
                        iconAsset: DndIcons.person,
                        accentColor: p.accentCyan,
                        trailing: Icon(
                          Icons.edit_outlined,
                          color: p.textSecondary,
                          size: 22,
                        ),
                        onTap: () => _editDeviceName(backupController),
                      );
                    },
                  ),
                  const SizedBox(height: 26),
                  if (_showUpdates == true) ...[
                    DndSectionHeader(
                      title: localizations.updates,
                      subtitle: localizations.updatesSubtitle,
                      iconAsset: DndIcons.time,
                    ),
                    const SizedBox(height: 12),
                    DndActionTile(
                      title: localizations.checkForUpdate,
                      subtitle: _checkingUpdate
                          ? localizations.checkingForUpdates
                          : localizations.updatesSubtitle,
                      iconAsset: DndIcons.time,
                      accentColor: p.accentOrange,
                      trailing: _checkingUpdate
                          ? DndCircularProgressIndicator(
                              size: DndSpinnerSize.compact,
                              color: p.accentOrange,
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              color: p.textSecondary,
                              size: 22,
                            ),
                      onTap: _checkingUpdate ? null : _runUpdateCheck,
                    ),
                    const SizedBox(height: 26),
                  ],
                  DndSectionHeader(
                    title: localizations.aboutSection,
                    iconAsset: DndIcons.inspiration,
                  ),
                  const SizedBox(height: 12),
                  if (changelogReleases.isNotEmpty) ...[
                    DndActionTile(
                      title: localizations.whatsNew,
                      subtitle: localizations.whatsNewSettingsSubtitle,
                      iconAsset: DndIcons.star,
                      accentColor: p.gold,
                      onTap: () {
                        DndNavigator.push(
                          context,
                          (_) => const WhatsNewHistoryPage(),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  DndActionTile(
                    key: const ValueKey('settings-share-row'),
                    title: localizations.shareAppTitle,
                    subtitle: localizations.shareAppSubtitle,
                    iconAsset: DndIcons.social,
                    accentColor: p.accentTeal,
                    onTap: _shareApp,
                  ),
                  const SizedBox(height: 12),
                  if (_isAndroid) ...[
                    DndActionTile(
                      key: const ValueKey('settings-rate-row'),
                      title: localizations.rateAppTitle,
                      subtitle: localizations.rateAppSubtitle,
                      iconAsset: DndIcons.star,
                      accentColor: p.gold,
                      onTap: _rateApp,
                    ),
                    const SizedBox(height: 12),
                  ],
                  DndCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    p.gold.withValues(
                                      alpha: p.isDark ? 0.24 : 0.18,
                                    ),
                                    p.surface.withValues(alpha: 0.8),
                                  ],
                                ),
                                border: Border.all(
                                  color: p.gold.withValues(alpha: 0.5),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: DndIcon(
                                DndIcons.logoDnd,
                                size: 28,
                                color: p.gold,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'BonoDND',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                  const SizedBox(height: 3),
                                  DndBadge(
                                    label: 'v$appVersion',
                                    iconAsset: DndIcons.star,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          localizations.appDescription,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.5,
                            height: 1.5,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        DndOrnament(color: p.gold.withValues(alpha: 0.7)),
                        const SizedBox(height: 16),
                        Text(
                          localizations.creditsLicenses,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _attributionRow(
                          context,
                          iconAsset: DndIcons.spellbook,
                          text: localizations.iconAttribution,
                        ),
                        const SizedBox(height: 10),
                        _attributionRow(
                          context,
                          iconAsset: DndIcons.book,
                          text: localizations.fontsAttribution,
                        ),
                      ],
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
}
