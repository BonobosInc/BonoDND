import 'dart:async';
import 'dart:io';

import 'package:dnd/backup/backup_controller.dart';
import 'package:dnd/backup/backup_scope.dart';
import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_sign_in_exception.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:dnd/backup/restore/restore_service.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/theme/dnd_typography.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BackupsPage extends StatefulWidget {
  const BackupsPage({super.key});

  @override
  State<BackupsPage> createState() => _BackupsPageState();
}

class _BackupsPageState extends State<BackupsPage> {
  BackupController? _controller;
  final Map<String, bool> _configured = {};
  String? _connectingProvider;
  bool _working = false;
  bool _recoveryExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = BackupScope.maybeOf(context);
    if (controller != _controller) {
      _controller = controller;
      unawaited(_loadConfiguration());
    }
  }

  Future<void> _loadConfiguration() async {
    final controller = _controller;
    if (controller == null) return;
    final result = <String, bool>{};
    for (final id in controller.sessions.providers.keys) {
      result[id] = await controller.isProviderConfigured(id);
    }
    if (!mounted) return;
    setState(() {
      _configured
        ..clear()
        ..addAll(result);
    });
  }

  Future<void> _connect(String providerId) async {
    final controller = _controller;
    if (controller == null) return;
    final loc = AppLocalizations.of(context)!;
    final name = BackupController.providerName(providerId);
    if (!controller.cloudFeatureEnabled || _configured[providerId] != true) {
      await _showMessage(
        title: loc.cloudSignInFailed(name),
        body: loc.cloudNotConfigured(name),
      );
      return;
    }
    setState(() => _connectingProvider = providerId);
    try {
      await controller.connectProvider(providerId);
    } catch (error, stack) {
      debugPrint('Cloud provider connection failed: $error\n$stack');
      if (!mounted) return;
      if (error is CloudSignInException) {
        if (error.failure == CloudSignInFailure.canceled) return;
        final body = switch (error.failure) {
          CloudSignInFailure.reauthRequired => loc.googleSignInReauth,
          CloudSignInFailure.configuration => loc.googleSignInConfiguration,
          _ => loc.googleSignInFailed,
        };
        await _showMessage(title: loc.cloudSignInFailed(name), body: body);
      } else {
        await _showMessage(
          title: loc.cloudSignInFailed(name),
          body: loc.googleSignInFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _connectingProvider = null);
    }
  }

  Future<void> _chooseFolder() async {
    final controller = _controller;
    if (controller == null || _connectingProvider != null) return;
    final loc = AppLocalizations.of(context)!;
    final hadLocalSnapshots = controller.localSnapshots.isNotEmpty;
    setState(() => _connectingProvider = BackupController.folderProviderId);
    try {
      final selected = await controller.chooseFolder(
        dialogTitle: loc.chooseFolderTitle,
      );
      if (selected && mounted) {
        showDndSnackBar(context, loc.folderSelected);
        if (!hadLocalSnapshots) {
          await _promptExistingFolderBackups(controller);
        }
      }
    } catch (_) {
      if (mounted) {
        await _showMessage(
          title: loc.folderDestination,
          body: loc.folderPickFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _connectingProvider = null);
    }
  }

  Future<void> _promptExistingFolderBackups(BackupController controller) async {
    if (!mounted || controller.localSnapshots.isNotEmpty) return;
    final snapshots = [...controller.cloudSnapshots]
      ..sort(
        (a, b) => b.manifest.createdAtUtc.compareTo(a.manifest.createdAtUtc),
      );
    if (snapshots.isEmpty) return;
    final newest = snapshots.first;
    final loc = AppLocalizations.of(context)!;
    final restore = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: loc.folderBackupsFoundTitle,
        iconAsset: DndIcons.time,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              loc.folderBackupsFoundBody(
                snapshots.length,
                controller.displayDeviceName(newest.manifest),
                _formatDateTime(dialogContext, newest.manifest.createdAtUtc),
              ),
            ),
            _buildManifestDetails(
              dialogContext,
              loc,
              newest.manifest,
              includeTopSpacing: true,
            ),
            const SizedBox(height: 12),
            Text(loc.restoreWarning),
          ],
        ),
        actions: [
          DndSecondaryButton(
            key: const ValueKey('folder-backups-not-now'),
            label: loc.notNow,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          DndPrimaryButton(
            key: const ValueKey('folder-backups-restore-newest'),
            label: loc.restoreNewestBackup,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (restore != true || !mounted) return;
    await _prepareRestore(() => controller.downloadAndPrepareRestore(newest));
  }

  Future<void> _disconnect() async {
    final controller = _controller;
    if (controller == null) return;
    final loc = AppLocalizations.of(context)!;
    final folder = controller.folderActive;
    final name = BackupController.providerName(controller.activeProviderId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: folder ? loc.removeFolderTitle : loc.disconnectTitle(name),
        iconAsset: DndIcons.spellbook,
        content: Text(folder ? loc.removeFolderBody : loc.disconnectBody),
        actions: [
          DndSecondaryButton(
            label: loc.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          DndPrimaryButton(
            label: folder ? loc.removeFolder : loc.disconnect,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.disconnectProvider();
    }
  }

  Future<void> _backupNow() async {
    final controller = _controller;
    if (controller == null || _working) return;
    final note = await _promptBackupNote();
    if (note == null || !mounted) return;
    final loc = AppLocalizations.of(context)!;
    setState(() => _working = true);
    try {
      await controller.backupNow(note: note);
      if (!mounted) return;
      if (controller.lastUploadError != null &&
          controller.activeProviderId != null) {
        showDndErrorSnackBar(context, _syncFailureMessage(context, controller));
      } else {
        showDndSnackBar(context, loc.backupCreated);
      }
    } catch (error) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          _operationErrorText(context, error, fallback: loc.backupFailed),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<String?> _promptBackupNote() async {
    if (!mounted) return null;
    return showDialog<String>(
      context: context,
      builder: (_) => const _BackupNoteDialog(),
    );
  }

  Future<void> _syncNow() async {
    final controller = _controller;
    if (controller == null || controller.syncing) return;
    await controller.syncNow();
    if (!mounted) return;
    if (controller.lastUploadError != null) {
      showDndErrorSnackBar(context, _syncFailureMessage(context, controller));
    }
  }

  Future<void> _restoreFromFile() async {
    final controller = _controller;
    if (controller == null) return;
    final loc = AppLocalizations.of(context)!;
    final result = await FilePicker.pickFiles(
      dialogTitle: loc.restoreFilePickerTitle,
      type: FileType.any,
    );
    if (result.isEmpty) return;
    final picked = result.single;
    try {
      final bytes = await picked.readAsBytes();
      await _prepareRestore(() async {
        return controller.prepareRestoreFromBytes(bytes, sourceLabel: 'file');
      });
    } catch (_) {
      if (mounted) {
        await _showMessage(
          title: loc.restoreFailedTitle,
          body: loc.invalidBackup,
        );
      }
    }
  }

  Future<void> _restoreItem(BackupSnapshotItem item) async {
    final controller = _controller;
    if (controller == null) return;
    final confirmed = await _confirmRestoreSnapshot(controller, item.manifest);
    if (!confirmed) return;
    await _prepareRestore(() async {
      final local = item.local;
      if (local != null) {
        final bytes = await controller.exportLocalSnapshot(local);
        return controller.prepareRestoreFromBytes(bytes, sourceLabel: 'local');
      }
      return controller.downloadAndPrepareRestore(item.cloud!);
    });
  }

  Future<void> _restoreRecoveryCopy(LocalSnapshotRecord record) async {
    final controller = _controller;
    if (controller == null) return;
    final confirmed = await _confirmRestoreSnapshot(
      controller,
      record.manifest,
    );
    if (!confirmed) return;
    await _prepareRestore(() async {
      final bytes = await controller.exportLocalSnapshot(record);
      return controller.prepareRestoreFromBytes(bytes, sourceLabel: 'safety');
    });
  }

  Future<bool> _confirmRestoreSnapshot(
    BackupController controller,
    SnapshotManifest manifest,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: loc.restoreReviewTitle,
        iconAsset: DndIcons.time,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              controller.isCurrentDevice(manifest)
                  ? loc.restoreReviewBodyThisDevice(
                      _formatDateTime(dialogContext, manifest.createdAtUtc),
                    )
                  : loc.restoreReviewBody(
                      controller.displayDeviceName(manifest),
                      _formatDateTime(dialogContext, manifest.createdAtUtc),
                    ),
            ),
            _buildManifestDetails(
              dialogContext,
              loc,
              manifest,
              includeTopSpacing: true,
            ),
            const SizedBox(height: 12),
            Text(loc.restoreWarning),
          ],
        ),
        actions: [
          DndSecondaryButton(
            label: loc.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          DndPrimaryButton(
            label: loc.restoreConfirm,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _prepareRestore(
    Future<PreparedRestore> Function() operation,
  ) async {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => DndDialog(
          title: loc.restoreInProgress,
          showCloseButton: false,
          content: const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: DndCircularProgressIndicator(size: DndSpinnerSize.large),
            ),
          ),
        ),
      ),
    );
    try {
      await operation();
      if (!mounted) return;
      final controller = _controller;
      final relaunched = controller != null
          ? await controller.relaunchForRestore()
          : false;
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      if (!relaunched) {
        await _showMessage(
          title: loc.restoreReadyTitle,
          body: loc.restoreReadyBody,
        );
      }
    } catch (error, stack) {
      debugPrint('Restore preparation failed: $error\n$stack');
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await _showMessage(
        title: loc.restoreFailedTitle,
        body: error is BackupFormatException
            ? loc.invalidBackup
            : _operationErrorText(
                context,
                error,
                fallback: loc.restoreFailedBody,
              ),
      );
    }
  }

  Future<void> _saveCopy(BackupSnapshotItem item) async {
    final controller = _controller;
    final local = item.local;
    if (controller == null || local == null) return;
    final loc = AppLocalizations.of(context)!;
    try {
      final bytes = await controller.exportLocalSnapshot(local);
      final fileName =
          'BonoDND-${local.manifest.createdAtUtc.toUtc().toIso8601String().replaceAll(':', '-')}.dndbackup';
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getTemporaryDirectory();
        final file = File(p.join(directory.path, fileName));
        await file.writeAsBytes(bytes, flush: true);
        await SharePlus.instance.share(
          ShareParams(files: [XFile(file.path)], text: fileName),
        );
      } else {
        final saved = await FilePicker.saveFile(
          dialogTitle: loc.backupFileDialogTitle,
          fileName: fileName,
          bytes: bytes,
        );
        if (saved == null) return;
      }
      if (mounted) showDndSnackBar(context, loc.copySaved);
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.copySaveFailed);
    }
  }

  Future<void> _deleteItem(BackupSnapshotItem item) async {
    final controller = _controller;
    if (controller == null) return;
    final loc = AppLocalizations.of(context)!;
    final remote = item.cloud != null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: remote ? loc.deleteEverywhereTitle : loc.deleteBackupTitle,
        iconAsset: DndIcons.time,
        content: Text(_deleteBackupBody(controller, item)),
        actions: [
          DndSecondaryButton(
            label: loc.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          DndPrimaryButton(
            label: remote ? loc.deleteEverywhere : loc.delete,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (item.cloud != null) {
        await controller.deleteCloudSnapshot(item.cloud!);
      }
      if (item.local != null) {
        await controller.deleteLocalSnapshot(item.local!);
      }
    } catch (error) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          _operationErrorText(context, error, fallback: loc.deleteBackupFailed),
        );
      }
    }
  }

  String _deleteBackupBody(
    BackupController controller,
    BackupSnapshotItem item,
  ) {
    final loc = AppLocalizations.of(context)!;
    final folderLabel = controller.folderActive
        ? controller.folderDestination?.label ?? controller.accountLabel
        : null;
    final location = folderLabel != null
        ? loc.folderStoredIn(folderLabel)
        : (item.cloud != null
              ? BackupController.providerName(controller.activeProviderId)
              : null);
    if (item.local != null && item.cloud != null && location != null) {
      return loc.deleteBackupEverywhereLocalAndFolderBody(location);
    }
    if (item.local != null && item.cloud == null) {
      return loc.deleteBackupLocalBody;
    }
    if (item.cloud != null && item.local == null && location != null) {
      return loc.deleteBackupEverywhereFolderBody(location);
    }
    if (item.cloud != null) {
      return loc.deleteBackupEverywhereCloudBody;
    }
    return loc.deleteBackupBody;
  }

  Future<void> _showMessage({
    required String title,
    required String body,
  }) async {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: title,
        iconAsset: DndIcons.time,
        content: Text(body),
        actions: [
          DndPrimaryButton(
            label: loc.close,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final controller = _controller;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.backupsTitle,
        iconAsset: DndIcons.spellbook,
        actions: [
          if (controller?.activeProviderId != null)
            IconButton(
              key: const ValueKey('backups-refresh-cloud'),
              tooltip: loc.syncNow,
              onPressed: controller!.refreshing ? null : () => _syncNow(),
              icon: controller.refreshing
                  ? DndCircularProgressIndicator(
                      size: DndSpinnerSize.compact,
                      color: p.gold,
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: DndBackdrop(
        child: DndSafeScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: controller == null
                  ? const SizedBox.shrink()
                  : AnimatedBuilder(
                      animation: controller,
                      builder: (context, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (controller.remoteDeletionNotice > 0) ...[
                            _buildRemoteDeletionNotice(
                              context,
                              controller,
                              loc,
                              p,
                            ),
                            const SizedBox(height: 16),
                          ],
                          _buildCloudSection(context, controller, loc, p),
                          const SizedBox(height: 16),
                          _buildActions(context, controller, loc, p),
                          const SizedBox(height: 26),
                          _buildSnapshotList(context, controller, loc, p),
                          if (controller.recoverySnapshots.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            _buildRecoveryCopies(context, controller, loc, p),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRemoteDeletionNotice(
    BuildContext context,
    BackupController controller,
    AppLocalizations loc,
    DndPalette p,
  ) {
    return DndCard(
      key: const ValueKey('remote-deletion-notice'),
      accentColor: p.gold,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.delete_sweep_outlined, color: p.gold, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              loc.remoteBackupRemovedNotice(controller.remoteDeletionNotice),
              style: DndTypography.bodySmall.copyWith(
                color: p.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const ValueKey('remote-deletion-notice-dismiss'),
            onPressed: controller.acknowledgeRemoteDeletionNotice,
            child: Text(loc.dismiss),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudSection(
    BuildContext context,
    BackupController controller,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final active = controller.activeProviderId;
    final googleAvailable =
        controller.cloudFeatureEnabled && _configured['google_drive'] == true;
    if (active == null) {
      return DndCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (googleAvailable) ...[
              Text(
                loc.connectGoogleHint,
                style: DndTypography.bodyMedium.copyWith(
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              DndPrimaryButton(
                key: const ValueKey('connect-google_drive'),
                label: loc.connectProvider('Google Drive'),
                iconAsset: DndIcons.spellbook,
                isLoading: _connectingProvider == 'google_drive',
                expand: true,
                onPressed: _connectingProvider != null || _working
                    ? null
                    : () => _connect('google_drive'),
              ),
              const SizedBox(height: 10),
            ] else ...[
              Text(
                loc.folderOptionalTitle,
                style: DndTypography.titleCompact.copyWith(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                loc.folderOptionalBody,
                style: DndTypography.bodySmall.copyWith(
                  color: p.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
            ],
            DndSecondaryButton(
              key: const ValueKey('choose-folder-button'),
              label: loc.chooseFolder,
              iconAsset: DndIcons.spellbook,
              expand: true,
              onPressed: _connectingProvider != null || _working
                  ? null
                  : _chooseFolder,
            ),
          ],
        ),
      );
    }

    if (controller.folderActive) {
      final label =
          controller.folderDestination?.label ??
          controller.accountLabel ??
          loc.folderDestination;
      return DndCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DndIconBadge(
                  asset: DndIcons.spellbook,
                  size: 40,
                  iconSize: 21,
                  color: p.gold,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.folderDestination,
                        style: DndTypography.titleCompact.copyWith(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        loc.folderStoredIn(label),
                        style: DndTypography.bodySmall.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (controller.folderUnavailable) ...[
              DndPrimaryButton(
                key: const ValueKey('choose-folder-again'),
                label: loc.chooseFolderAgain,
                iconAsset: DndIcons.spellbook,
                isLoading:
                    _connectingProvider == BackupController.folderProviderId,
                expand: true,
                onPressed: controller.syncing || _working
                    ? null
                    : _chooseFolder,
              ),
              const SizedBox(height: 4),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!controller.folderUnavailable)
                  TextButton(
                    key: const ValueKey('change-folder-button'),
                    onPressed: controller.syncing || _working
                        ? null
                        : _chooseFolder,
                    child: Text(loc.changeFolder),
                  ),
                TextButton(
                  key: const ValueKey('disconnect-provider'),
                  onPressed: controller.syncing ? null : _disconnect,
                  child: Text(loc.removeFolder),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _StatusRows(controller: controller),
          ],
        ),
      );
    }

    final name = BackupController.providerName(active);
    final account = controller.accountLabel;
    return DndCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DndIconBadge(
                asset: DndIcons.spellbook,
                size: 40,
                iconSize: 21,
                color: p.gold,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: DndTypography.titleCompact.copyWith(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account == null || account.isEmpty
                          ? loc.cloudNoAccount
                          : loc.connectedAs(account),
                      style: DndTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: const ValueKey('disconnect-provider'),
                onPressed: controller.syncing ? null : _disconnect,
                child: Text(loc.disconnect),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            loc.cloudFolderGoogle,
            style: DndTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: 8),
          _StatusRows(controller: controller),
          const SizedBox(height: 4),
          SwitchListTile.adaptive(
            key: const ValueKey('wifi-only-switch'),
            contentPadding: EdgeInsets.zero,
            value: controller.wifiOnly,
            onChanged: (value) => controller.setWifiOnly(value),
            title: Text(loc.wifiOnlyTitle),
            subtitle: Text(loc.wifiOnlySubtitle),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    BackupController controller,
    AppLocalizations loc,
    DndPalette p,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DndPrimaryButton(
          key: const ValueKey('backup-now-button'),
          label: loc.backupNow,
          iconAsset: DndIcons.spellbook,
          isLoading: _working,
          expand: true,
          onPressed: _working || controller.syncing ? null : _backupNow,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            DndSecondaryButton(
              key: const ValueKey('restore-from-file-button'),
              label: loc.restoreFromFile,
              onPressed: _working ? null : _restoreFromFile,
            ),
            if (controller.activeProviderId != null)
              DndSecondaryButton(
                key: const ValueKey('sync-now-button'),
                label: loc.syncNow,
                onPressed: controller.syncing || _working ? null : _syncNow,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          loc.autoBackupInfoLong,
          style: DndTypography.bodySmall.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }

  Widget _buildSnapshotList(
    BuildContext context,
    BackupController controller,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final items = controller.allSnapshots;
    if (items.isEmpty) {
      return DndEmptyState(
        iconAsset: DndIcons.spellbook,
        title: loc.noBackupsTitle,
        message: loc.noBackupsBody,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DndSectionHeader(
          title: loc.backupsTitle,
          subtitle: loc.backupsSubtitle,
          iconAsset: DndIcons.time,
        ),
        const SizedBox(height: 12),
        for (final item in items) ...[
          _SnapshotCard(
            key: ValueKey('snapshot-${item.id}'),
            item: item,
            restoring: _working,
            onRestore: () => _restoreItem(item),
            onSaveCopy: item.local == null ? null : () => _saveCopy(item),
            onDelete: () => _deleteItem(item),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildRecoveryCopies(
    BuildContext context,
    BackupController controller,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final copies = controller.recoverySnapshots;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DndCard(
          key: const ValueKey('recovery-copies-toggle'),
          onTap: () => setState(() => _recoveryExpanded = !_recoveryExpanded),
          child: Row(
            children: [
              Icon(Icons.restore_rounded, color: p.gold, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.recoveryCopiesTitle(copies.length),
                      style: DndTypography.titleCompact.copyWith(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      loc.recoveryCopiesSubtitle,
                      style: DndTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                _recoveryExpanded
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                color: p.textSecondary,
              ),
            ],
          ),
        ),
        if (_recoveryExpanded) ...[
          const SizedBox(height: 10),
          for (final record in copies) ...[
            _RecoveryCopyCard(
              key: ValueKey('recovery-copy-${record.id}'),
              record: record,
              restoring: _working,
              onRestore: () => _restoreRecoveryCopy(record),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

class _StatusRows extends StatelessWidget {
  final BackupController controller;

  const _StatusRows({required this.controller});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final rows = <Widget>[];
    if (controller.syncing) {
      rows.add(
        _StatusRow(
          icon: DndCircularProgressIndicator(
            size: DndSpinnerSize.compact,
            color: p.gold,
          ),
          text: loc.statusSyncing,
          color: p.gold,
        ),
      );
    }
    if (controller.lastUploadError != null) {
      rows.add(
        _StatusRow(
          icon: Icon(Icons.error_outline_rounded, size: 18, color: p.error),
          text: _statusErrorText(context, controller),
          color: p.error,
        ),
      );
    }
    final last = controller.lastSuccessfulUpload;
    rows.add(
      _StatusRow(
        icon: Icon(
          controller.folderActive
              ? (last == null
                    ? Icons.folder_off_outlined
                    : Icons.folder_rounded)
              : (last == null
                    ? Icons.cloud_off_rounded
                    : Icons.cloud_done_rounded),
          size: 18,
          color: last == null ? p.textMuted : p.accentTeal,
        ),
        text: last == null
            ? loc.lastSyncNever
            : loc.lastSyncAt(_formatDateTime(context, last)),
        color: p.textSecondary,
      ),
    );
    if (controller.wifiOnly && controller.activeProviderId == 'google_drive') {
      rows.add(
        _StatusRow(
          icon: Icon(Icons.wifi_rounded, size: 18, color: p.textMuted),
          text: loc.wifiGoogleOnly,
          color: p.textSecondary,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in rows)
          Padding(padding: const EdgeInsets.only(bottom: 6), child: row),
      ],
    );
  }
}

class _StatusRow extends StatelessWidget {
  final Widget icon;
  final String text;
  final Color color;

  const _StatusRow({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: icon),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: DndTypography.bodySmall.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _RecoveryCopyCard extends StatelessWidget {
  final LocalSnapshotRecord record;
  final bool restoring;
  final VoidCallback onRestore;

  const _RecoveryCopyCard({
    super.key,
    required this.record,
    required this.restoring,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final manifest = record.manifest;
    final controller = BackupScope.maybeOf(context);
    final fromThisDevice = controller?.isCurrentDevice(manifest) ?? false;
    final deviceName =
        controller?.displayDeviceName(manifest) ?? manifest.deviceLabel;
    final size = _formatBytes(record.packageSize);
    return DndCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            fromThisDevice
                ? loc.backupFromThisDevice
                : loc.backupFromDevice(deviceName),
            style: DndTypography.titleCompact.copyWith(
              color: p.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${loc.backupSafety} · ${_formatDateTime(context, manifest.createdAtUtc)} · $size',
            style: DndTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
          _buildManifestDetails(
            context,
            loc,
            manifest,
            includeTopSpacing: true,
            maxNoteLines: 2,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: DndSecondaryButton(
              key: ValueKey('recovery-restore-${record.id}'),
              label: loc.restoreAction,
              onPressed: restoring ? null : onRestore,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupNoteDialog extends StatefulWidget {
  const _BackupNoteDialog();

  @override
  State<_BackupNoteDialog> createState() => _BackupNoteDialogState();
}

class _BackupNoteDialogState extends State<_BackupNoteDialog> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DndDialog(
      title: loc.backupNow,
      iconAsset: DndIcons.spellbook,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('backup-note-field'),
            controller: _noteController,
            maxLength: SnapshotManifest.maxNoteLength,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
            minLines: 1,
            decoration: InputDecoration(
              labelText: loc.backupNoteLabel,
              hintText: loc.backupNoteHint,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            loc.backupSummaryIncludedHint,
            style: DndTypography.bodySmall.copyWith(
              color: p.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
      actions: [
        DndSecondaryButton(
          key: const ValueKey('backup-note-cancel'),
          label: loc.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        DndPrimaryButton(
          key: const ValueKey('backup-note-confirm'),
          label: loc.backupNow,
          onPressed: () =>
              Navigator.of(context).pop(_noteController.text.trim()),
        ),
      ],
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  final BackupSnapshotItem item;
  final bool restoring;
  final VoidCallback onRestore;
  final VoidCallback? onSaveCopy;
  final VoidCallback onDelete;

  const _SnapshotCard({
    super.key,
    required this.item,
    required this.restoring,
    required this.onRestore,
    required this.onSaveCopy,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final manifest = item.manifest;
    final kindLabel = switch (manifest.kind) {
      SnapshotKind.automatic => loc.backupAutomatic,
      SnapshotKind.manual => loc.backupManual,
      SnapshotKind.safety => loc.backupSafety,
    };
    final size = item.size == null ? '' : ' · ${_formatBytes(item.size!)}';
    final controller = BackupScope.maybeOf(context);
    final activeProviderId = controller?.activeProviderId;
    final isFolder = activeProviderId == BackupController.folderProviderId;
    final fromThisDevice = controller?.isCurrentDevice(manifest) ?? false;
    final deviceName =
        controller?.displayDeviceName(manifest) ?? manifest.deviceLabel;
    final destinationLabel = loc.cloudSnapshots(
      BackupController.providerName(activeProviderId),
    );
    return DndCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fromThisDevice
                          ? loc.backupFromThisDevice
                          : loc.backupFromDevice(deviceName),
                      style: DndTypography.titleCompact.copyWith(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$kindLabel · ${_formatDateTime(context, manifest.createdAtUtc)}$size',
                      style: DndTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                    _buildManifestDetails(
                      context,
                      loc,
                      manifest,
                      includeTopSpacing: true,
                      maxNoteLines: 2,
                    ),
                  ],
                ),
              ),
              if (item.isLocal)
                Tooltip(
                  message: loc.localSnapshots,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.smartphone_rounded,
                      size: 20,
                      color: p.textMuted,
                      semanticLabel: loc.localSnapshots,
                    ),
                  ),
                ),
              if (item.isCloud)
                Tooltip(
                  message: destinationLabel,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      isFolder
                          ? Icons.folder_rounded
                          : Icons.cloud_done_rounded,
                      size: 20,
                      color: p.accentTeal,
                      semanticLabel: destinationLabel,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DndPrimaryButton(
                key: ValueKey('restore-${item.id}'),
                label: loc.restoreAction,
                onPressed: restoring ? null : onRestore,
              ),
              if (onSaveCopy != null)
                DndSecondaryButton(
                  key: ValueKey('save-${item.id}'),
                  label: loc.saveCopy,
                  onPressed: restoring ? null : onSaveCopy,
                ),
              IconButton(
                key: ValueKey('delete-${item.id}'),
                tooltip: loc.delete,
                onPressed: restoring ? null : onDelete,
                icon: Icon(Icons.delete_outline_rounded, color: p.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatDateTime(BuildContext context, DateTime utc) {
  final local = utc.toLocal();
  final material = MaterialLocalizations.of(context);
  final date = material.formatMediumDate(local);
  final time = material.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '$date, $time';
}

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

Widget _buildManifestDetails(
  BuildContext context,
  AppLocalizations loc,
  SnapshotManifest manifest, {
  bool includeTopSpacing = false,
  int? maxNoteLines,
}) {
  final summary = manifest.summary;
  final note = manifest.note;
  if (summary == null && (note == null || note.trim().isEmpty)) {
    return const SizedBox.shrink();
  }
  final p = DndPalette.of(context);
  final children = <Widget>[];
  if (summary != null) {
    children.add(
      Text(
        loc.backupContentsSummary(
          summary.characters,
          summary.compendiumEntries,
          summary.mediaFiles,
        ),
        style: DndTypography.bodySmall.copyWith(
          color: p.textSecondary,
          height: 1.35,
        ),
      ),
    );
  }
  if (note != null && note.trim().isNotEmpty) {
    if (children.isNotEmpty) children.add(const SizedBox(height: 4));
    children.add(
      Text(
        loc.backupNote(note.trim()),
        maxLines: maxNoteLines,
        overflow: maxNoteLines == null ? null : TextOverflow.ellipsis,
        style: DndTypography.bodySmall.copyWith(
          color: p.textPrimary,
          height: 1.35,
        ),
      ),
    );
  }
  return Padding(
    padding: EdgeInsets.only(top: includeTopSpacing ? 7 : 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
  );
}

String _statusErrorText(BuildContext context, BackupController controller) {
  final loc = AppLocalizations.of(context)!;
  if (controller.folderUnavailable) return loc.folderUnavailable;
  final kind = controller.lastFailure?.kind;
  if (kind == CloudFailureKind.quotaExceeded) return loc.folderStorageFull;
  if (kind == CloudFailureKind.network) return loc.folderConnectionFailed;
  return loc.statusSyncError;
}

String _syncFailureMessage(BuildContext context, BackupController controller) {
  final loc = AppLocalizations.of(context)!;
  if (controller.folderUnavailable) return loc.folderUnavailable;
  final kind = controller.lastFailure?.kind;
  if (kind == CloudFailureKind.quotaExceeded) return loc.folderStorageFull;
  if (kind == CloudFailureKind.network) return loc.folderConnectionFailed;
  return loc.syncFailedGeneric;
}

String _operationErrorText(
  BuildContext context,
  Object error, {
  required String fallback,
}) {
  final loc = AppLocalizations.of(context)!;
  if (error is CloudFailure) {
    if (error.kind == CloudFailureKind.quotaExceeded) {
      return loc.folderStorageFull;
    }
    if (error.kind == CloudFailureKind.network) {
      return loc.folderConnectionFailed;
    }
    if (error.kind == CloudFailureKind.notFound ||
        error.kind == CloudFailureKind.permissionDenied) {
      return loc.folderUnavailable;
    }
  }
  return fallback;
}
