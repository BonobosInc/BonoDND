import 'dart:io';

import 'package:dnd/backup/local/backup_settings.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/local/snapshot_service.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/restore/restore_service.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:path/path.dart' as p;

/// Runs before any database manager or screen is created. If a restore was
/// staged in the previous session it is applied here with rollback protection.
Future<RestoreFeedback?> applyPendingRestoreAtStartup({
  AppDataPaths paths = const AppDataPaths(),
}) async {
  final support = await paths.supportDirectory();
  final store = LocalBackupStore(Directory(p.join(support.path, 'backups')));
  if (!await store.pendingRestoreExists()) {
    return consumeRestoreFeedback(store);
  }
  final snapshotService = SnapshotService(
    paths: paths,
    store: store,
    appVersion: appVersion,
    deviceId: await BackupSettings.deviceId(),
    deviceLabel: await BackupSettings.deviceLabel(),
  );
  final bootstrap = RestoreBootstrap(
    paths: paths,
    store: store,
    safetyFactory: _ServiceSafetyFactory(
      snapshotService: snapshotService,
      store: store,
    ),
  );
  await bootstrap.applyIfPending();
  return consumeRestoreFeedback(store);
}

class _ServiceSafetyFactory implements SnapshotSafetyFactory {
  final SnapshotService snapshotService;
  final LocalBackupStore store;

  _ServiceSafetyFactory({required this.snapshotService, required this.store});

  @override
  Future<void> createSafetySnapshot() async {
    final record = await snapshotService.create(kind: SnapshotKind.safety);
    if (record == null) {
      throw StateError('Could not create a pre-restore safety copy.');
    }
    await BackupRetentionPolicy.applyLocal(store);
  }
}
