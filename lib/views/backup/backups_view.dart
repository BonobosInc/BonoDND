import 'dart:async';
import 'dart:io';

import 'package:dnd/backup/backup_controller.dart';
import 'package:dnd/backup/backup_scope.dart';
import 'package:dnd/backup/cloud/cloud_sign_in_exception.dart';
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
    setState(() => _connectingProvider = BackupController.folderProviderId);
    try {
      final selected = await controller.chooseFolder(
        dialogTitle: loc.chooseFolderTitle,
      );
      if (selected && mounted) {
        showDndSnackBar(context, loc.folderSelected);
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
    final loc = AppLocalizations.of(context)!;
    setState(() => _working = true);
    try {
      await controller.backupNow();
      if (!mounted) return;
      if (controller.lastUploadError != null &&
          controller.activeProviderId != null) {
        showDndErrorSnackBar(context, loc.syncFailedGeneric);
      } else {
        showDndSnackBar(context, loc.backupCreated);
      }
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.backupFailed);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _syncNow() async {
    final controller = _controller;
    if (controller == null || controller.syncing) return;
    await controller.syncNow();
    if (!mounted) return;
    if (controller.lastUploadError != null) {
      showDndErrorSnackBar(
        context,
        AppLocalizations.of(context)!.syncFailedGeneric,
      );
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
              loc.restoreReviewBody(
                item.manifest.deviceLabel,
                _formatDateTime(dialogContext, item.manifest.createdAtUtc),
              ),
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
    if (confirmed != true) return;
    await _prepareRestore(() async {
      final local = item.local;
      if (local != null) {
        final bytes = await controller.exportLocalSnapshot(local);
        return controller.prepareRestoreFromBytes(bytes, sourceLabel: 'local');
      }
      return controller.downloadAndPrepareRestore(item.cloud!);
    });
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
              child: DndCircularProgressIndicator(
                size: DndSpinnerSize.large,
              ),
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
            : loc.restoreFailedBody,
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: loc.deleteBackupTitle,
        iconAsset: DndIcons.time,
        content: Text(loc.deleteBackupBody),
        actions: [
          DndSecondaryButton(
            label: loc.cancel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          DndPrimaryButton(
            label: loc.delete,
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
    } catch (_) {
      if (mounted) showDndErrorSnackBar(context, loc.syncFailedGeneric);
    }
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
                          _buildCloudSection(context, controller, loc, p),
                          const SizedBox(height: 16),
                          _buildActions(context, controller, loc, p),
                          const SizedBox(height: 26),
                          _buildSnapshotList(context, controller, loc, p),
                        ],
                      ),
                    ),
            ),
          ),
        ),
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
        controller.cloudFeatureEnabled &&
        _configured['google_drive'] == true;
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
                loc.chooseFolderTitle,
                style: DndTypography.bodyMedium.copyWith(
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (googleAvailable)
              DndSecondaryButton(
                key: const ValueKey('choose-folder-button'),
                label: loc.chooseFolder,
                expand: true,
                onPressed: _connectingProvider != null || _working
                    ? null
                    : _chooseFolder,
              )
            else
              DndPrimaryButton(
                key: const ValueKey('choose-folder-button'),
                label: loc.chooseFolder,
                iconAsset: DndIcons.spellbook,
                isLoading: _connectingProvider == BackupController.folderProviderId,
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
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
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
        actionLabel: _working ? null : loc.backupNow,
        onAction: _working ? null : _backupNow,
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
          text: controller.folderUnavailable
              ? loc.folderUnavailable
              : loc.statusSyncError,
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
    if (controller.wifiOnly &&
        controller.activeProviderId == 'google_drive') {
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
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: row,
          ),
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
                      loc.backupFromDevice(manifest.deviceLabel),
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
                  message: loc.cloudSnapshots(
                    BackupController.providerName(
                      BackupScope.maybeOf(context)?.activeProviderId,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.cloud_done_rounded,
                      size: 20,
                      color: p.accentTeal,
                      semanticLabel: loc.cloudSnapshots(
                        BackupController.providerName(
                          BackupScope.maybeOf(context)?.activeProviderId,
                        ),
                      ),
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
