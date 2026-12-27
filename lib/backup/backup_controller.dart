import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_mirror_engine.dart';
import 'package:dnd/backup/cloud/cloud_session_manager.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_drive_provider.dart';
import 'package:dnd/backup/cloud/providers/one_drive/one_drive_provider.dart';
import 'package:dnd/backup/local/backup_settings.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/local/snapshot_service.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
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
  final AppDataPaths paths;
  LocalBackupStore store;
  final bool _storeInjected;
  final CloudSessionManager sessions;
  final DateTime Function() clock;
  final Future<bool> Function() unmeteredConnection;
  final Duration automaticMinimumInterval;

  late SnapshotService snapshotService;
  late RestoreService restoreService;
  String deviceId = '';
  String deviceLabel = '';
  String? activeProviderId;
  String? accountLabel;
  bool wifiOnly = true;
  bool initialized = false;
  bool refreshing = false;
  bool syncing = false;
  String? lastUploadError;
  DateTime? lastSuccessfulUpload;
  List<LocalSnapshotRecord> localSnapshots = const [];
  List<CloudSnapshot> cloudSnapshots = const [];
  bool _uploadPumpRunning = false;

  BackupController({
    AppDataPaths? paths,
    LocalBackupStore? store,
    CloudSessionManager? sessions,
    DateTime Function()? clock,
    Future<bool> Function()? unmeteredConnection,
    this.automaticMinimumInterval = const Duration(minutes: 5),
  }) : paths = paths ?? const AppDataPaths(),
       store = store ?? _initialStore(paths),
       _storeInjected = store != null,
       sessions = sessions ?? CloudSessionManager(),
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
    accountLabel = await BackupSettings.accountLabel();
    wifiOnly = await BackupSettings.wifiOnly();
    lastSuccessfulUpload = await BackupSettings.lastSuccessfulUpload();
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

  Future<void> refreshLocal() async {
    localSnapshots = await store.list(includeSafety: false);
    notifyListeners();
  }

  Future<void> refreshCloud() async {
    final provider = activeProviderId;
    if (provider == null) {
      cloudSnapshots = const [];
      notifyListeners();
      return;
    }
    refreshing = true;
    notifyListeners();
    try {
      final store = await sessions.storeFor(provider);
      final engine = CloudMirrorEngine(
        store: store,
        tempDirectory: Directory(p.join(this.store.root.path, 'tmp')),
        currentDeviceId: deviceId,
        clock: clock,
      );
      cloudSnapshots = await engine.listCommitted();
      lastUploadError = null;
    } catch (error) {
      lastUploadError = _describeError(error);
    } finally {
      refreshing = false;
      notifyListeners();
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
  }) async {
    final kind = manual ? SnapshotKind.manual : SnapshotKind.automatic;
    final record = await snapshotService.create(
      kind: kind,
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

  Future<void> connectProvider(String providerId) async {
    if (!isProviderSupported(providerId)) {
      throw StateError('Unsupported provider.');
    }
    final token = await sessions.connect(providerId);
    await BackupSettings.setActiveProvider(
      providerId,
      accountLabel: token.accountLabel,
    );
    activeProviderId = providerId;
    accountLabel = token.accountLabel;
    lastUploadError = null;
    notifyListeners();

    // Connecting a provider makes the retained local normal snapshots
    // candidates for mirroring, unless they are safety copies.
    for (final record in localSnapshots) {
      if (record.kind != SnapshotKind.safety) {
        await store.markUploadIntended(record.id);
      }
    }
    await refreshCloud();
    await _pumpUploads(manual: true);
  }

  Future<void> disconnectProvider() async {
    final provider = activeProviderId;
    if (provider != null) await sessions.disconnect(provider);
    await BackupSettings.setActiveProvider(null);
    activeProviderId = null;
    accountLabel = null;
    cloudSnapshots = const [];
    lastUploadError = null;
    notifyListeners();
  }

  Future<void> setWifiOnly(bool value) async {
    wifiOnly = value;
    await BackupSettings.setWifiOnly(value);
    notifyListeners();
  }

  Future<void> backupNow() async {
    await createSnapshot(manual: true, uploadNow: true);
  }

  Future<void> syncNow() async {
    await _pumpUploads(manual: true);
  }

  Future<void> _pumpUploads({required bool manual}) async {
    if (_uploadPumpRunning) return;
    final provider = activeProviderId;
    if (provider == null) return;
    if (!manual && wifiOnly && !await unmeteredConnection()) {
      notifyListeners();
      return;
    }
    _uploadPumpRunning = true;
    syncing = true;
    notifyListeners();
    try {
      final cloudStore = await sessions.storeFor(provider);
      final engine = CloudMirrorEngine(
        store: cloudStore,
        tempDirectory: Directory(p.join(store.root.path, 'tmp')),
        currentDeviceId: deviceId,
        clock: clock,
      );
      final committed = await engine.listCommitted();
      cloudSnapshots = committed;
      final committedIds = {for (final item in committed) item.id};

      for (final record in localSnapshots) {
        if (record.kind == SnapshotKind.safety) continue;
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
      await BackupRetentionPolicy.applyLocal(store);
      await refreshLocal();
      await refreshCloud();
    } catch (error) {
      lastUploadError = _describeError(error);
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

  Future<PreparedRestore> downloadAndPrepareRestore(
    CloudSnapshot snapshot,
  ) async {
    final provider = activeProviderId;
    if (provider == null) {
      throw const CloudFailure(
        CloudFailureKind.authRequired,
        'Connect a cloud provider first.',
      );
    }
    final cloudStore = await sessions.storeFor(provider);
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
    final cloudStore = await sessions.storeFor(provider);
    final engine = CloudMirrorEngine(
      store: cloudStore,
      tempDirectory: Directory(p.join(store.root.path, 'tmp')),
      currentDeviceId: deviceId,
      clock: clock,
    );
    await engine.deleteSnapshot(snapshot);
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
      case OneDriveProvider.providerId:
        return 'OneDrive';
      default:
        return '';
    }
  }
}
