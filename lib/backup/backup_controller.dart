import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_feature_flags.dart';
import 'package:dnd/backup/cloud/cloud_mirror_engine.dart';
import 'package:dnd/backup/cloud/cloud_session_manager.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_drive_provider.dart';
import 'package:dnd/backup/folder/folder_destination.dart';
import 'package:dnd/backup/local/backup_settings.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/local/snapshot_service.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:dnd/backup/restore/app_relauncher.dart';
import 'package:dnd/backup/restore/restore_service.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

class BackupSnapshotItem {
  final String id;
  final SnapshotManifest manifest;
  final bool isCloud;
  final bool isLocal;
  final int? size;
  final LocalSnapshotRecord? local;
  final CloudSnapshot? cloud;

  const BackupSnapshotItem({
    required this.id,
    required this.manifest,
    required this.isCloud,
    required this.isLocal,
    this.size,
    this.local,
    this.cloud,
  });
}

class BackupController extends ChangeNotifier {
  static const String folderProviderId = 'folder';

  final AppDataPaths paths;
  LocalBackupStore store;
  final bool _storeInjected;
  final CloudSessionManager sessions;
  final FolderDestinationGateway folderGateway;
  final AppRelauncher appRelauncher;
  final bool cloudFeatureEnabled;
  final DateTime Function() clock;
  final Future<bool> Function() unmeteredConnection;
  final Duration automaticMinimumInterval;

  late SnapshotService snapshotService;
  late RestoreService restoreService;
  String deviceId = '';
  String deviceLabel = '';
  String? activeProviderId;
  String? accountLabel;
  FolderDestinationConfig? folderDestination;
  bool wifiOnly = true;
  bool initialized = false;
  bool refreshing = false;
  bool syncing = false;
  String? lastUploadError;
  CloudFailure? lastFailure;
  DateTime? lastSuccessfulUpload;
  List<LocalSnapshotRecord> localSnapshots = const [];
  List<LocalSnapshotRecord> recoverySnapshots = const [];
  List<CloudSnapshot> cloudSnapshots = const [];
  Map<String, String> remoteDeviceNames = const {};
  int remoteDeletionNotice = 0;
  final Set<String> _locallyDeletedSnapshotIds = {};
  bool _uploadPumpRunning = false;

  BackupController({
    AppDataPaths? paths,
    LocalBackupStore? store,
    CloudSessionManager? sessions,
    FolderDestinationGateway? folderGateway,
    AppRelauncher? appRelauncher,
    bool? cloudFeatureEnabled,
    DateTime Function()? clock,
    Future<bool> Function()? unmeteredConnection,
    this.automaticMinimumInterval = const Duration(minutes: 5),
  }) : paths = paths ?? const AppDataPaths(),
       store = store ?? _initialStore(paths),
       _storeInjected = store != null,
       sessions = sessions ?? CloudSessionManager(),
       folderGateway = folderGateway ?? DeviceFolderDestinationGateway(),
       appRelauncher = appRelauncher ?? PlatformAppRelauncher(),
       cloudFeatureEnabled = cloudFeatureEnabled ?? CloudFeatureFlags.enabled,
       clock = clock ?? DateTime.now,
       unmeteredConnection = unmeteredConnection ?? _defaultUnmetered;

  static LocalBackupStore _initialStore(AppDataPaths? paths) {
    final root = paths?.supportDirectoryOverride ?? Directory.systemTemp.path;
    return LocalBackupStore(Directory(p.join(root, 'backups')));
  }

  Future<void> initialize() async {
    if (initialized) return;
    if (!_storeInjected && paths.supportDirectoryOverride == null) {
      final support = await paths.supportDirectory();
      store = LocalBackupStore(Directory(p.join(support.path, 'backups')));
    }
    deviceId = await BackupSettings.deviceId();
    deviceLabel = await BackupSettings.deviceLabel();
    activeProviderId = await BackupSettings.activeProvider();
    folderDestination = await BackupSettings.folderDestination();
    accountLabel = await BackupSettings.accountLabel();
    wifiOnly = await BackupSettings.wifiOnly();
    lastSuccessfulUpload = await BackupSettings.lastSuccessfulUpload();
    if (!cloudFeatureEnabled) {
      await _clearDormantCloudSessions();
    }
    if (activeProviderId == folderProviderId) {
      if (folderDestination == null) activeProviderId = null;
    } else if (activeProviderId != null) {
      final providerId = activeProviderId!;
      final usable =
          cloudFeatureEnabled &&
          isProviderSupported(providerId) &&
          await isProviderConfigured(providerId);
      if (!usable) {
        if (cloudFeatureEnabled) {
          try {
            await sessions.disconnect(providerId);
          } catch (_) {}
        }
        await BackupSettings.setActiveProvider(null);
        activeProviderId = null;
      }
    }
    if (activeProviderId == null) {
      accountLabel = null;
    } else if (activeProviderId == folderProviderId) {
      accountLabel = folderDestination?.label;
    }
    snapshotService = SnapshotService(
      paths: paths,
      store: store,
      appVersion: appVersion,
      deviceId: deviceId,
      deviceLabel: deviceLabel,
      clock: clock,
    );
    restoreService = RestoreService(paths: paths, store: store);
    await refreshLocal();
    initialized = true;
    notifyListeners();
    if (activeProviderId != null) {
      unawaited(refreshCloud());
      unawaited(_pumpUploads(manual: false));
    }
  }

  Future<void> _clearDormantCloudSessions() async {
    for (final providerId in const ['google_drive', 'onedrive']) {
      try {
        await sessions.disconnect(providerId);
      } catch (_) {}
    }
  }

  static Future<bool> _defaultUnmetered() async {
    final results = await Connectivity().checkConnectivity();
    return results.any(
      (result) =>
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet,
    );
  }

  bool isProviderSupported(String providerId) =>
      sessions.providers.containsKey(providerId);

  Future<bool> isProviderConfigured(String providerId) {
    return sessions.isConfigured(providerId);
  }

  bool get folderActive => activeProviderId == folderProviderId;

  bool isCurrentDevice(SnapshotManifest manifest) =>
      manifest.deviceId.isNotEmpty && manifest.deviceId == deviceId;

  String displayDeviceName(SnapshotManifest manifest) {
    if (isCurrentDevice(manifest)) return deviceLabel;
    final remoteName = remoteDeviceNames[manifest.deviceId];
    if (remoteName != null && remoteName.trim().isNotEmpty) {
      return remoteName.trim();
    }
    return manifest.deviceLabel;
  }

  void acknowledgeRemoteDeletionNotice() {
    if (remoteDeletionNotice == 0) return;
    remoteDeletionNotice = 0;
    notifyListeners();
  }

  bool get folderUnavailable =>
      folderActive &&
      lastFailure != null &&
      (lastFailure!.kind == CloudFailureKind.notFound ||
          lastFailure!.kind == CloudFailureKind.permissionDenied);

  Future<CloudBackupStore> _storeForActive() async {
    final active = activeProviderId;
    if (active == null) {
      throw const CloudFailure(
        CloudFailureKind.authRequired,
        'No backup destination is active.',
      );
    }
    if (active == folderProviderId) {
      final config = folderDestination;
      if (config == null) {
        throw const CloudFailure(
          CloudFailureKind.notFound,
          'The selected backup folder is unavailable.',
        );
      }
      return folderGateway.storeFor(config);
    }
    return sessions.storeFor(active);
  }

  Future<void> _markRetainedSnapshotsForMirroring() async {
    for (final record in localSnapshots) {
      if (record.kind != SnapshotKind.safety) {
        await store.markUploadIntended(record.id);
      }
    }
  }

  Future<void> refreshLocal() async {
    final records = await store.list(includeSafety: true);
    localSnapshots = records
        .where((record) => record.kind != SnapshotKind.safety)
        .toList(growable: false);
    recoverySnapshots = records
        .where((record) => record.kind == SnapshotKind.safety)
        .toList(growable: false);
    notifyListeners();
  }

  Future<void> refreshCloud() async {
    final provider = activeProviderId;
    if (provider == null) {
      cloudSnapshots = const [];
      remoteDeviceNames = const {};
      notifyListeners();
      return;
    }
    refreshing = true;
    notifyListeners();
    try {
      final cloudStore = await _storeForActive();
      final engine = CloudMirrorEngine(
        store: cloudStore,
        tempDirectory: Directory(p.join(store.root.path, 'tmp')),
        currentDeviceId: deviceId,
        clock: clock,
      );
      final state = await engine.listState();
      await _reconcileRemoteDeletions(engine, state);
      cloudSnapshots = state.snapshots;
      remoteDeviceNames = state.deviceNames;
      lastUploadError = null;
      lastFailure = null;
    } catch (error) {
      lastUploadError = _describeError(error);
      lastFailure = error is CloudFailure ? error : null;
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  Future<void> _reconcileRemoteDeletions(
    CloudMirrorEngine engine,
    CloudFolderState state,
  ) async {
    final deletedIds = state.deletedSnapshotIds;
    if (deletedIds.isEmpty) return;
    await engine.cleanupTombstonedSnapshotFiles(deletedIds);
    var removed = 0;
    var noticed = 0;
    for (final record in [...localSnapshots]) {
      if (!deletedIds.contains(record.id)) continue;
      if (!await record.packageFile.exists() &&
          !await record.markerFile.exists()) {
        continue;
      }
      final localInitiated = _locallyDeletedSnapshotIds.contains(record.id);
      await store.delete(record);
      removed++;
      if (!localInitiated) noticed++;
    }
    if (removed > 0) {
      remoteDeletionNotice += noticed;
      await refreshLocal();
    }
  }

  Future<void> renameDevice(String value) async {
    final label = BackupSettings.normalizeDeviceLabel(value);
    if (label.isEmpty) {
      throw ArgumentError.value(value, 'value', 'Device name is required.');
    }
    deviceLabel = label;
    await BackupSettings.setDeviceLabel(label);
    snapshotService = SnapshotService(
      paths: paths,
      store: store,
      appVersion: appVersion,
      deviceId: deviceId,
      deviceLabel: deviceLabel,
      clock: clock,
    );
    remoteDeviceNames = {...remoteDeviceNames, deviceId: label};
    notifyListeners();
    if (activeProviderId != null) {
      try {
        final cloudStore = await _storeForActive();
        final engine = CloudMirrorEngine(
          store: cloudStore,
          tempDirectory: Directory(p.join(store.root.path, 'tmp')),
          currentDeviceId: deviceId,
          clock: clock,
        );
        await engine.publishDeviceName(deviceId, deviceLabel);
      } catch (_) {
        // The name is saved locally and will be published on the next sync.
      }
    }
  }

  String _describeError(Object error) {
    if (error is CloudFailure) return error.message;
    if (error is BackupFormatException) return error.message;
    return 'The operation could not be completed.';
  }

  Future<LocalSnapshotRecord?> createSnapshot({
    bool manual = false,
    bool uploadNow = false,
    String? note,
  }) async {
    final kind = manual ? SnapshotKind.manual : SnapshotKind.automatic;
    final record = await snapshotService.create(
      kind: kind,
      note: note,
      skipIfUnchanged: !manual,
    );
    if (kind == SnapshotKind.automatic) {
      await BackupSettings.markAutomaticSnapshot(clock());
    }
    await BackupRetentionPolicy.applyLocal(store);
    await refreshLocal();
    if (record != null && activeProviderId != null) {
      await store.markUploadIntended(record.id);
      if (uploadNow) {
        await _pumpUploads(manual: true);
      } else {
        unawaited(_pumpUploads(manual: false));
      }
    }
    return record;
  }

  Future<void> onAppBackgrounded() async {
    final last = await BackupSettings.lastAutomaticSnapshot();
    final now = clock().toUtc();
    if (last != null &&
        now.difference(last.toUtc()) < automaticMinimumInterval) {
      return;
    }
    await createSnapshot(manual: false);
  }

  Future<void> onAppResumed() async {
    if (activeProviderId != null) {
      await _pumpUploads(manual: false);
    }
  }

  Future<void> _clearFolderDestination({required bool releaseGrant}) async {
    final previous = folderDestination;
    folderDestination = null;
    await BackupSettings.setFolderDestination(null);
    if (releaseGrant && previous != null) {
      await folderGateway.release(previous);
    }
  }

  Future<void> connectProvider(String providerId) async {
    if (!cloudFeatureEnabled) {
      throw StateError('Cloud backup is disabled in this build.');
    }
    if (!isProviderSupported(providerId)) {
      throw StateError('Unsupported provider.');
    }
    if (!await isProviderConfigured(providerId)) {
      throw StateError('Provider sign-in is not configured.');
    }
    final token = await sessions.connect(providerId);
    if (folderActive) {
      await _clearFolderDestination(releaseGrant: true);
    }
    await BackupSettings.setActiveProvider(
      providerId,
      accountLabel: token.accountLabel,
    );
    activeProviderId = providerId;
    accountLabel = token.accountLabel;
    lastUploadError = null;
    lastFailure = null;
    notifyListeners();

    await _markRetainedSnapshotsForMirroring();
    await refreshCloud();
    await _pumpUploads(manual: true);
  }

  Future<bool> chooseFolder({String dialogTitle = 'Choose a folder'}) async {
    final config = await folderGateway.pick(dialogTitle: dialogTitle);
    if (config == null) return false;
    final previous = folderDestination;
    if (previous != null && previous.location != config.location) {
      await folderGateway.release(previous);
    }
    await BackupSettings.setFolderDestination(config);
    folderDestination = config;
    await BackupSettings.setActiveProvider(
      folderProviderId,
      accountLabel: config.label,
    );
    activeProviderId = folderProviderId;
    accountLabel = config.label;
    lastUploadError = null;
    lastFailure = null;
    notifyListeners();
    await _markRetainedSnapshotsForMirroring();
    await refreshCloud();
    await _pumpUploads(manual: true);
    return true;
  }

  Future<void> disconnectProvider() async {
    final provider = activeProviderId;
    if (provider == folderProviderId) {
      await _clearFolderDestination(releaseGrant: true);
    } else if (provider != null) {
      await sessions.disconnect(provider);
    }
    await BackupSettings.setActiveProvider(null);
    activeProviderId = null;
    accountLabel = null;
    cloudSnapshots = const [];
    remoteDeviceNames = const {};
    lastUploadError = null;
    lastFailure = null;
    notifyListeners();
  }

  Future<void> setWifiOnly(bool value) async {
    wifiOnly = value;
    await BackupSettings.setWifiOnly(value);
    notifyListeners();
  }

  Future<void> backupNow({String? note}) async {
    await createSnapshot(manual: true, uploadNow: true, note: note);
  }

  Future<void> syncNow() async {
    await _pumpUploads(manual: true);
  }

  Future<void> _pumpUploads({required bool manual}) async {
    if (_uploadPumpRunning) return;
    final provider = activeProviderId;
    if (provider == null) return;
    if (!manual &&
        provider != folderProviderId &&
        wifiOnly &&
        !await unmeteredConnection()) {
      notifyListeners();
      return;
    }
    _uploadPumpRunning = true;
    syncing = true;
    notifyListeners();
    try {
      final cloudStore = await _storeForActive();
      final engine = CloudMirrorEngine(
        store: cloudStore,
        tempDirectory: Directory(p.join(store.root.path, 'tmp')),
        currentDeviceId: deviceId,
        clock: clock,
      );
      try {
        await engine.publishDeviceName(deviceId, deviceLabel);
      } catch (_) {
        // Device-name metadata is retried without blocking backup sync.
      }
      final state = await engine.listState();
      await _reconcileRemoteDeletions(engine, state);
      cloudSnapshots = state.snapshots;
      remoteDeviceNames = state.deviceNames;
      final deletedIds = state.deletedSnapshotIds;
      final committedIds = {for (final item in state.snapshots) item.id};

      for (final record in localSnapshots) {
        if (record.kind == SnapshotKind.safety) continue;
        if (deletedIds.contains(record.id)) continue;
        if (!await store.isUploadIntended(record.id)) continue;
        if (committedIds.contains(record.id)) {
          await store.markUploaded(record.id);
          continue;
        }
        await engine.publish(record);
        await store.markUploaded(record.id);
        await BackupSettings.markUploadSuccess(clock());
      }
      lastSuccessfulUpload = await BackupSettings.lastSuccessfulUpload();
      lastUploadError = null;
      lastFailure = null;
      await BackupRetentionPolicy.applyLocal(store);
      await refreshLocal();
      await refreshCloud();
    } catch (error) {
      lastUploadError = _describeError(error);
      lastFailure = error is CloudFailure ? error : null;
    } finally {
      _uploadPumpRunning = false;
      syncing = false;
      notifyListeners();
    }
  }

  Future<Uint8List> exportLocalSnapshot(LocalSnapshotRecord record) {
    return record.packageFile.readAsBytes();
  }

  Future<PreparedRestore> prepareRestoreFromBytes(
    Uint8List bytes, {
    String sourceLabel = 'file',
  }) {
    return restoreService.prepareFromPackage(bytes, sourceLabel: sourceLabel);
  }

  Future<bool> relaunchForRestore() => appRelauncher.relaunch();

  Future<PreparedRestore> downloadAndPrepareRestore(
    CloudSnapshot snapshot,
  ) async {
    final provider = activeProviderId;
    if (provider == null) {
      throw const CloudFailure(
        CloudFailureKind.authRequired,
        'Choose a backup destination first.',
      );
    }
    final cloudStore = await _storeForActive();
    final engine = CloudMirrorEngine(
      store: cloudStore,
      tempDirectory: Directory(p.join(store.root.path, 'tmp')),
      currentDeviceId: deviceId,
      clock: clock,
    );
    final file = await engine.downloadToFile(
      snapshot,
      Directory(p.join(store.root.path, 'downloads')),
    );
    try {
      return await restoreService.prepareFromPackage(
        await file.readAsBytes(),
        sourceLabel: provider,
      );
    } finally {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  Future<void> deleteLocalSnapshot(LocalSnapshotRecord record) async {
    await store.delete(record);
    await refreshLocal();
  }

  Future<void> deleteCloudSnapshot(CloudSnapshot snapshot) async {
    final provider = activeProviderId;
    if (provider == null) return;
    final cloudStore = await _storeForActive();
    final engine = CloudMirrorEngine(
      store: cloudStore,
      tempDirectory: Directory(p.join(store.root.path, 'tmp')),
      currentDeviceId: deviceId,
      clock: clock,
    );
    _locallyDeletedSnapshotIds.add(snapshot.id);
    await engine.deleteEverywhere(snapshot, deletedByDeviceId: deviceId);
    await refreshCloud();
  }

  List<BackupSnapshotItem> get allSnapshots {
    final byId = <String, BackupSnapshotItem>{};
    for (final local in localSnapshots) {
      byId[local.id] = BackupSnapshotItem(
        id: local.id,
        manifest: local.manifest,
        isCloud: false,
        isLocal: true,
        size: local.packageSize,
        local: local,
      );
    }
    for (final cloud in cloudSnapshots) {
      final existing = byId[cloud.id];
      byId[cloud.id] = BackupSnapshotItem(
        id: cloud.id,
        manifest: cloud.manifest,
        isCloud: true,
        isLocal: existing?.isLocal ?? false,
        size: cloud.packageEntry.size ?? existing?.size,
        local: existing?.local,
        cloud: cloud,
      );
    }
    final items = byId.values.toList();
    items.sort(
      (a, b) => b.manifest.createdAtUtc.compareTo(a.manifest.createdAtUtc),
    );
    return items;
  }

  static String providerName(String? providerId) {
    switch (providerId) {
      case GoogleDriveProvider.providerId:
        return 'Google Drive';
      case folderProviderId:
        return 'Folder';
      default:
        return '';
    }
  }
}
