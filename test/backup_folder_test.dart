import 'dart:convert';
import 'dart:io';

import 'package:dnd/backup/backup_controller.dart';
import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_mirror_engine.dart';
import 'package:dnd/backup/cloud/cloud_session_manager.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/oauth/token_vault.dart';
import 'package:dnd/backup/folder/folder_destination.dart';
import 'package:dnd/backup/local/backup_settings.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeFolderGateway implements FolderDestinationGateway {
  final FolderDestinationConfig config;

  _FakeFolderGateway(this.config);

  @override
  Future<FolderDestinationConfig?> pick({required String dialogTitle}) async {
    return config;
  }

  @override
  CloudBackupStore storeFor(FolderDestinationConfig config) {
    return LocalFolderStore(Directory(config.location));
  }

  @override
  Future<void> release(FolderDestinationConfig config) async {}
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test(
    'local folder store round-trips files and ignores unrelated content',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'bonodnd-folder-store-',
      );
      addTearDown(() => temp.delete(recursive: true));
      final managed = Directory(p.join(temp.path, 'BonoDND', 'Backups'));
      await managed.create(recursive: true);
      final unrelated = File(p.join(managed.path, 'my-notes.txt'));
      await unrelated.writeAsString('keep me');
      final store = LocalFolderStore(managed);
      final source = File(p.join(temp.path, 'snap.dndbackup'));
      await source.writeAsString('snapshot');
      final uploaded = await store.uploadFile(
        name: 'snap.dndbackup',
        source: source,
      );
      expect(uploaded.size, 8);
      final entries = await store.listFolder();
      expect(entries.map((entry) => entry.name), contains('snap.dndbackup'));
      final downloaded = File(p.join(temp.path, 'download.dndbackup'));
      await store.downloadFile(entry: uploaded, destination: downloaded);
      expect(await downloaded.readAsString(), 'snapshot');
      expect(await store.downloadBytes(uploaded), utf8.encode('snapshot'));
      await store.deleteFile(uploaded);
      expect(
        await File(p.join(managed.path, 'snap.dndbackup')).exists(),
        isFalse,
      );
      expect(await unrelated.exists(), isTrue);
      expect(await unrelated.readAsString(), 'keep me');
    },
  );

  test('directory folder selection avoids nested BonoDND/Backups paths', () {
    final documents = p.join(Directory.systemTemp.path, 'Documents');
    final parentSelection = resolveDirectoryFolderSelection(documents);
    expect(
      parentSelection.managedPath,
      p.join(documents, 'BonoDND', 'Backups'),
    );
    expect(parentSelection.label, 'Documents');

    final bonoSelection = resolveDirectoryFolderSelection(
      p.join(documents, 'BonoDND'),
    );
    expect(bonoSelection.managedPath, p.join(documents, 'BonoDND', 'Backups'));
    expect(bonoSelection.label, 'Documents');

    final backupsSelection = resolveDirectoryFolderSelection(
      p.join(documents, 'BonoDND', 'Backups'),
    );
    expect(
      backupsSelection.managedPath,
      p.join(documents, 'BonoDND', 'Backups'),
    );
    expect(backupsSelection.label, 'Documents');
  });

  test('folder destination reloads at startup', () async {
    final temp = await Directory.systemTemp.createTemp(
      'bonodnd-folder-reload-',
    );
    addTearDown(() => temp.delete(recursive: true));
    final managed = Directory(
      p.join(temp.path, 'chosen', 'BonoDND', 'Backups'),
    );
    await managed.create(recursive: true);
    final config = FolderDestinationConfig(
      kind: FolderDestinationKind.directory,
      location: managed.path,
      label: 'chosen',
    );
    SharedPreferences.setMockInitialValues({
      BackupSettings.activeProviderKey: BackupController.folderProviderId,
      BackupSettings.accountLabelKey: 'chosen',
      BackupSettings.folderDestinationKey: jsonEncode(config.toJson()),
    });
    final controller = BackupController(
      paths: AppDataPaths(
        supportDirectoryOverride: temp.path,
        charactersDatabasePathOverride: p.join(temp.path, 'characters.db'),
        wikiDatabasePathOverride: p.join(temp.path, 'wiki.db'),
        mediaDirectoryOverride: p.join(temp.path, 'media'),
      ),
      sessions: CloudSessionManager(
        client: MockClient((_) async => http.Response('{}', 200)),
        vault: MemoryTokenVault(),
      ),
      folderGateway: _FakeFolderGateway(config),
      cloudFeatureEnabled: false,
    );
    await controller.initialize();
    await _waitForCloudIdle(controller);
    expect(controller.activeProviderId, BackupController.folderProviderId);
    await controller.refreshCloud();
    expect(controller.cloudSnapshots, isEmpty);
  });

  test(
    'startup clears saved dormant cloud connection but keeps folder files',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'bonodnd-dormant-cleanup-',
      );
      addTearDown(() => temp.delete(recursive: true));
      final managed = Directory(
        p.join(temp.path, 'chosen', 'BonoDND', 'Backups'),
      );
      await managed.create(recursive: true);
      final snapshot = File(p.join(managed.path, 'snap_existing.dndbackup'));
      await snapshot.writeAsString('existing');
      final config = FolderDestinationConfig(
        kind: FolderDestinationKind.directory,
        location: managed.path,
        label: 'chosen',
      );
      SharedPreferences.setMockInitialValues({
        BackupSettings.activeProviderKey: 'google_drive',
        BackupSettings.accountLabelKey: 'user@example.com',
        BackupSettings.folderDestinationKey: jsonEncode(config.toJson()),
      });
      final vault = MemoryTokenVault();
      await vault.write(
        'google_drive',
        OAuthToken(
          accessToken: 'old-token',
          refreshToken: null,
          expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
          accountLabel: 'user@example.com',
        ),
      );
      final controller = BackupController(
        paths: AppDataPaths(
          supportDirectoryOverride: temp.path,
          charactersDatabasePathOverride: p.join(temp.path, 'characters.db'),
          wikiDatabasePathOverride: p.join(temp.path, 'wiki.db'),
          mediaDirectoryOverride: p.join(temp.path, 'media'),
        ),
        sessions: CloudSessionManager(vault: vault),
        folderGateway: _FakeFolderGateway(config),
        cloudFeatureEnabled: false,
      );
      await controller.initialize();
      expect(controller.activeProviderId, isNull);
      expect(controller.accountLabel, isNull);
      expect(await BackupSettings.activeProvider(), isNull);
      expect(await BackupSettings.accountLabel(), isNull);
      expect(await vault.read('google_drive'), isNull);
      expect(await BackupSettings.folderDestination(), isNotNull);
      expect(await snapshot.readAsString(), 'existing');
    },
  );

  test(
    'legacy generated device label migrates and custom names persist',
    () async {
      SharedPreferences.setMockInitialValues({
        'backup_device_label': 'Android 4869',
      });
      final migrated = await BackupSettings.deviceLabel();
      expect(migrated, isNotEmpty);
      expect(migrated, isNot('Android 4869'));
      expect(
        RegExp(r'^(Android|iPhone|Windows|Mac|Linux|Device) [0-9A-F]{4}$')
            .hasMatch(migrated),
        isFalse,
      );

      await BackupSettings.setDeviceLabel('Henrik Phone');
      expect(await BackupSettings.deviceLabel(), 'Henrik Phone');
    },
  );

  test(
    'renaming device updates settings and publishes folder metadata',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'bonodnd-device-name-',
      );
      addTearDown(() => temp.delete(recursive: true));
      SharedPreferences.setMockInitialValues({});
      final managed = Directory(
        p.join(temp.path, 'chosen', 'BonoDND', 'Backups'),
      );
      await managed.create(recursive: true);
      final config = FolderDestinationConfig(
        kind: FolderDestinationKind.directory,
        location: managed.path,
        label: 'chosen',
      );
      final controller = BackupController(
        paths: AppDataPaths(
          supportDirectoryOverride: temp.path,
          charactersDatabasePathOverride: p.join(temp.path, 'characters.db'),
          wikiDatabasePathOverride: p.join(temp.path, 'wiki.db'),
          mediaDirectoryOverride: p.join(temp.path, 'media'),
        ),
        sessions: CloudSessionManager(
          client: MockClient((_) async => http.Response('{}', 200)),
          vault: MemoryTokenVault(),
        ),
        folderGateway: _FakeFolderGateway(config),
        cloudFeatureEnabled: false,
      );
      await controller.initialize();
      expect(
        await controller.chooseFolder(dialogTitle: 'Choose folder'),
        isTrue,
      );
      await controller.renameDevice('  Henrik   Phone  ');
      expect(controller.deviceLabel, 'Henrik Phone');
      expect(await BackupSettings.deviceLabel(), 'Henrik Phone');

      final metadata = File(
        p.join(
          managed.path,
          CloudMirrorEngine.deviceFileName(controller.deviceId),
        ),
      );
      expect(await metadata.exists(), isTrue);
      final decoded = jsonDecode(await metadata.readAsString()) as Map;
      expect(decoded['deviceName'], 'Henrik Phone');
      expect(controller.remoteDeviceNames[controller.deviceId], 'Henrik Phone');
    },
  );

  test(
    'remote tombstones remove synced local copies and prevent reupload',
    () async {
      final temp = await Directory.systemTemp.createTemp('bonodnd-tombstone-');
      addTearDown(() => temp.delete(recursive: true));
      SharedPreferences.setMockInitialValues({});
      final managed = Directory(
        p.join(temp.path, 'chosen', 'BonoDND', 'Backups'),
      );
      await managed.create(recursive: true);
      final config = FolderDestinationConfig(
        kind: FolderDestinationKind.directory,
        location: managed.path,
        label: 'chosen',
      );
      final controller = BackupController(
        paths: AppDataPaths(
          supportDirectoryOverride: temp.path,
          charactersDatabasePathOverride: p.join(temp.path, 'characters.db'),
          wikiDatabasePathOverride: p.join(temp.path, 'wiki.db'),
          mediaDirectoryOverride: p.join(temp.path, 'media'),
        ),
        sessions: CloudSessionManager(
          client: MockClient((_) async => http.Response('{}', 200)),
          vault: MemoryTokenVault(),
        ),
        folderGateway: _FakeFolderGateway(config),
        cloudFeatureEnabled: false,
      );
      await controller.initialize();
      expect(
        await controller.chooseFolder(dialogTitle: 'Choose folder'),
        isTrue,
      );
      final record = await controller.createSnapshot(
        manual: true,
        uploadNow: true,
      );
      expect(record, isNotNull);
      expect(controller.cloudSnapshots, hasLength(1));
      final cloud = controller.cloudSnapshots.single;

      final otherDeviceEngine = CloudMirrorEngine(
        store: LocalFolderStore(managed),
        tempDirectory: Directory(p.join(temp.path, 'other-tmp')),
        currentDeviceId: 'other-device',
      );
      await otherDeviceEngine.deleteEverywhere(
        cloud,
        deletedByDeviceId: 'other-device',
      );

      await controller.syncNow();
      expect(controller.localSnapshots, isEmpty);
      expect(controller.cloudSnapshots, isEmpty);
      expect(controller.remoteDeletionNotice, 1);
      expect(
        await File(p.join(managed.path, '${cloud.id}.dndbackup')).exists(),
        isFalse,
      );
      expect(
        await File(p.join(managed.path, '${cloud.id}.commit.json')).exists(),
        isFalse,
      );
      expect(
        await File(
          p.join(managed.path, CloudMirrorEngine.tombstoneFileName(cloud.id)),
        ).exists(),
        isTrue,
      );

      await controller.syncNow();
      expect(controller.localSnapshots, isEmpty);
      expect(controller.cloudSnapshots, isEmpty);
      expect(controller.remoteDeletionNotice, 1);
      expect(
        await File(p.join(managed.path, '${cloud.id}.dndbackup')).exists(),
        isFalse,
      );

      final second = await controller.createSnapshot(
        manual: true,
        uploadNow: true,
      );
      expect(second, isNotNull);
      expect(controller.cloudSnapshots, hasLength(1));
      await controller.deleteCloudSnapshot(controller.cloudSnapshots.single);
      expect(controller.remoteDeletionNotice, 1);
      expect(controller.localSnapshots, isEmpty);
      await controller.deleteLocalSnapshot(second!);
      expect(controller.remoteDeletionNotice, 1);
    },
  );

  test(
    'choosing a folder mirrors retained snapshots and keeps files on removal',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'bonodnd-folder-flow-',
      );
      addTearDown(() => temp.delete(recursive: true));
      SharedPreferences.setMockInitialValues({});
      final managed = Directory(
        p.join(temp.path, 'chosen', 'BonoDND', 'Backups'),
      );
      await managed.create(recursive: true);
      final unrelated = File(p.join(managed.path, 'holiday-photo.jpg'));
      await unrelated.writeAsBytes([1, 2, 3]);
      final config = FolderDestinationConfig(
        kind: FolderDestinationKind.directory,
        location: managed.path,
        label: 'chosen',
      );
      final controller = BackupController(
        paths: AppDataPaths(
          supportDirectoryOverride: temp.path,
          charactersDatabasePathOverride: p.join(temp.path, 'characters.db'),
          wikiDatabasePathOverride: p.join(temp.path, 'wiki.db'),
          mediaDirectoryOverride: p.join(temp.path, 'media'),
        ),
        sessions: CloudSessionManager(
          client: MockClient((_) async => http.Response('{}', 200)),
          vault: MemoryTokenVault(),
        ),
        folderGateway: _FakeFolderGateway(config),
        cloudFeatureEnabled: false,
      );
      await controller.initialize();
      expect(await controller.createSnapshot(manual: true), isNotNull);
      expect(controller.activeProviderId, isNull);

      final selected = await controller.chooseFolder(
        dialogTitle: 'Choose folder',
      );
      expect(selected, isTrue);
      expect(controller.activeProviderId, BackupController.folderProviderId);
      expect(controller.folderDestination?.location, managed.path);
      expect(controller.cloudSnapshots, hasLength(1));

      final names = await managed
          .list()
          .where((entity) => entity is File)
          .map((entity) => p.basename(entity.path))
          .toList();
      expect(names.where((name) => name.endsWith('.dndbackup')), hasLength(1));
      expect(
        names.where((name) => name.endsWith('.commit.json')),
        hasLength(1),
      );
      expect(names, contains('holiday-photo.jpg'));

      final persisted = await BackupSettings.folderDestination();
      expect(persisted?.location, managed.path);

      await controller.disconnectProvider();
      expect(controller.activeProviderId, isNull);
      expect(await BackupSettings.folderDestination(), isNull);
      expect(await managed.exists(), isTrue);
      expect(await unrelated.exists(), isTrue);
    },
  );
}

Future<void> _waitForCloudIdle(BackupController controller) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  for (var i = 0; i < 100; i++) {
    if (!controller.refreshing && !controller.syncing) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
