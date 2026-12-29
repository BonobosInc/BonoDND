import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_mirror_engine.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/local/snapshot_service.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:dnd/backup/restore/restore_service.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory temp;
  late AppDataPaths paths;
  late LocalBackupStore localStore;
  late String charactersPath;
  late String wikiPath;
  late Directory mediaDir;
  late DateTime now;
  late SnapshotService snapshots;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('bonodnd-backup-test-');
    charactersPath = p.join(temp.path, 'characters.db');
    wikiPath = p.join(temp.path, 'wiki.db');
    mediaDir = Directory(p.join(temp.path, 'note_media'));
    await mediaDir.create(recursive: true);
    paths = AppDataPaths(
      supportDirectoryOverride: temp.path,
      charactersDatabasePathOverride: charactersPath,
      wikiDatabasePathOverride: wikiPath,
      mediaDirectoryOverride: mediaDir.path,
    );
    localStore = LocalBackupStore(Directory(p.join(temp.path, 'backups')));
    now = DateTime.utc(2026, 12, 27, 12);
    snapshots = SnapshotService(
      paths: paths,
      store: localStore,
      appVersion: '4.14.1',
      deviceId: 'device-test',
      deviceLabel: 'Test device',
      clock: () => now,
    );
    SharedPreferences.setMockInitialValues({
      'locale': 'en',
      'isDarkMode': true,
      'unit_system': 'metric',
      'backup_provider_token_should_not_travel': 'secret',
    });

    final characters = await openDatabase(charactersPath);
    await characters.execute('CREATE TABLE android_metadata (locale TEXT)');
    await characters.insert('android_metadata', {'locale': 'en_US'});
    await characters.execute(
      'CREATE TABLE info (charId INTEGER PRIMARY KEY AUTOINCREMENT, '
      'name TEXT NOT NULL, sheet BLOB)',
    );
    await characters.insert('info', {
      'charId': 1,
      'name': 'Aria',
      'sheet': Uint8List.fromList([1, 2, 3, 4]),
    });
    await characters.insert('info', {'charId': 5, 'name': 'Temporary'});
    await characters.delete('info', where: 'charId = ?', whereArgs: [5]);
    await characters.close();

    final wiki = await openDatabase(wikiPath);
    await wiki.execute(
      'CREATE TABLE wiki_spells (id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'name TEXT NOT NULL)',
    );
    await wiki.insert('wiki_spells', {'id': 1, 'name': 'Fireball'});
    await wiki.close();

    const key =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.jpg';
    await File(p.join(mediaDir.path, key)).writeAsBytes([9, 8, 7, 6]);
  });

  tearDown(() async {
    await temp.delete(recursive: true);
  });

  test(
    'package round-trip preserves databases, media, sequence and preferences',
    () async {
      final record = (await snapshots.create(
        kind: SnapshotKind.manual,
        note: '  Before level 5  ',
      ))!;
      final bytes = await record.packageFile.readAsBytes();
      final parsed = BackupPackageCodec.parse(
        bytes,
        currentFormatVersion: SnapshotManifest.currentFormatVersion,
      );
      expect(parsed.manifest.snapshotId, record.id);
      expect(parsed.manifest.note, 'Before level 5');
      expect(parsed.manifest.summary?.characters, 1);
      expect(parsed.manifest.summary?.compendiumEntries, 1);
      expect(parsed.manifest.summary?.mediaFiles, 1);
      expect(parsed.mediaFiles, hasLength(1));
      expect(
        utf8.decode(parsed.charactersDatabaseDump),
        isNot(contains('android_metadata')),
      );
      expect(parsed.manifest.preferences['unit_system'], 'metric');
      expect(
        parsed.manifest.preferences.containsKey(
          'backup_provider_token_should_not_travel',
        ),
        isFalse,
      );

      final stage = p.join(temp.path, 'materialized');
      final dbPath = p.join(stage, 'characters.db');
      await Directory(stage).create(recursive: true);
      await DatabaseDumpCodec.materialize(
        parsed.charactersDatabaseDump,
        dbPath,
      );
      final restored = await openDatabase(dbPath);
      final rows = await restored.query('info', orderBy: 'charId');
      expect(rows, hasLength(1));
      expect(rows.first['name'], 'Aria');
      expect(rows.first['sheet'], Uint8List.fromList([1, 2, 3, 4]));
      await restored.insert('info', {'name': 'New hero'});
      expect(
        (await restored.query(
          'info',
          orderBy: 'charId DESC',
          limit: 1,
        )).first['charId'],
        6,
      );
      await restored.close();
    },
  );

  test('legacy manifests without note and summary remain readable', () async {
    final record = (await snapshots.create(kind: SnapshotKind.manual))!;
    final json = Map<String, dynamic>.from(record.manifest.toJson());
    json.remove('note');
    json.remove('summary');
    final legacy = SnapshotManifest.fromJson(json);
    expect(legacy.note, isNull);
    expect(legacy.summary, isNull);
  });

  test('tampered archive is rejected', () async {
    final record = (await snapshots.create(kind: SnapshotKind.manual))!;
    final bytes = Uint8List.fromList(await record.packageFile.readAsBytes());
    bytes[bytes.length ~/ 2] ^= 0xff;
    expect(
      () => BackupPackageCodec.parse(
        bytes,
        currentFormatVersion: SnapshotManifest.currentFormatVersion,
      ),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('staged restore replaces data, media and preferences and keeps a safety copy', () async {
    final original = (await snapshots.create(kind: SnapshotKind.manual))!;
    final packageBytes = await original.packageFile.readAsBytes();

    // Mutate live data after the snapshot was created.
    final db = await openDatabase(charactersPath);
    await db.update('info', {'name': 'Changed'}, where: 'charId = 1');
    await db.close();
    await File(
      p.join(
        mediaDir.path,
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.jpg',
      ),
    ).writeAsBytes([1]);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale', 'de');

    final restore = RestoreService(paths: paths, store: localStore);
    await restore.prepareFromPackage(packageBytes, sourceLabel: 'test');
    final bootstrap = RestoreBootstrap(
      paths: paths,
      store: localStore,
      safetyFactory: _TestSafetyFactory(snapshots, localStore),
    );
    final result = await bootstrap.applyIfPending();
    expect(result.applied, isTrue, reason: result.error);
    expect(
      (await consumeRestoreFeedback(localStore))?.status,
      RestoreFeedbackStatus.success,
    );

    final restored = await openDatabase(charactersPath);
    expect(
      (await restored.query('info', where: 'charId = 1')).first['name'],
      'Aria',
    );
    await restored.close();

    expect(
      await File(
        p.join(
          mediaDir.path,
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.jpg',
        ),
      ).exists(),
      isFalse,
    );
    final safety = await localStore.list(includeSafety: true);
    expect(
      safety.where((item) => item.kind == SnapshotKind.safety),
      hasLength(1),
    );
    expect((await SharedPreferences.getInstance()).getString('locale'), 'en');
    expect(await bootstrap.hasPendingRestore(), isFalse);

    // Undo by restoring the automatically created safety copy.
    final undo = safety.firstWhere((item) => item.kind == SnapshotKind.safety);
    final undoBytes = await undo.packageFile.readAsBytes();
    await restore.prepareFromPackage(undoBytes, sourceLabel: 'safety');
    final undoResult = await RestoreBootstrap(
      paths: paths,
      store: localStore,
      safetyFactory: _TestSafetyFactory(snapshots, localStore),
    ).applyIfPending();
    expect(undoResult.applied, isTrue, reason: undoResult.error);
    final undone = await openDatabase(charactersPath);
    expect(
      (await undone.query('info', where: 'charId = 1')).first['name'],
      'Changed',
    );
    await undone.close();
  });

  test('failed startup swap rolls back and reports failure once', () async {
    final original = (await snapshots.create(kind: SnapshotKind.manual))!;
    final bytes = await original.packageFile.readAsBytes();
    final live = await openDatabase(charactersPath);
    await live.update('info', {'name': 'Still current'}, where: 'charId = 1');
    await live.close();

    final blocker = File(p.join(temp.path, 'blocked-parent'));
    await blocker.writeAsString('not a directory');
    final failingPaths = AppDataPaths(
      supportDirectoryOverride: temp.path,
      charactersDatabasePathOverride: charactersPath,
      wikiDatabasePathOverride: p.join(blocker.path, 'wiki.db'),
      mediaDirectoryOverride: mediaDir.path,
    );
    final restore = RestoreService(paths: paths, store: localStore);
    await restore.prepareFromPackage(bytes, sourceLabel: 'test');
    final result = await RestoreBootstrap(
      paths: failingPaths,
      store: localStore,
      safetyFactory: _TestSafetyFactory(snapshots, localStore),
    ).applyIfPending();

    expect(result.applied, isFalse);
    expect(await localStore.pendingRestoreExists(), isFalse);
    expect(
      (await consumeRestoreFeedback(localStore))?.status,
      RestoreFeedbackStatus.failure,
    );
    expect(await consumeRestoreFeedback(localStore), isNull);
    final current = await openDatabase(charactersPath);
    expect(
      (await current.query('info', where: 'charId = 1')).first['name'],
      'Still current',
    );
    await current.close();
  });

  test(
    'local retention protects pending uploads and keeps newest three automatic',
    () async {
      for (var i = 0; i < 6; i++) {
        now = now.add(const Duration(minutes: 1));
        final record = (await snapshots.create(kind: SnapshotKind.automatic))!;
        if (i == 0) {
          await localStore.markUploadIntended(record.id);
          // Intended but never uploaded: must survive rotation.
        }
      }
      await BackupRetentionPolicy.applyLocal(localStore);
      var auto = (await localStore.list())
          .where((item) => item.kind == SnapshotKind.automatic)
          .toList();
      expect(auto, hasLength(4));

      final firstId = auto.last.id;
      await localStore.markUploaded(firstId);
      await BackupRetentionPolicy.applyLocal(localStore);
      auto = (await localStore.list())
          .where((item) => item.kind == SnapshotKind.automatic)
          .toList();
      expect(auto, hasLength(3));
      expect(auto.any((item) => item.id == firstId), isFalse);
    },
  );

  test('cloud mirror commits marker after package, retries partial uploads and verifies downloads', () async {
    final fake = _InMemoryCloudStore();
    final engine = CloudMirrorEngine(
      store: fake,
      tempDirectory: Directory(p.join(temp.path, 'tmp')),
      currentDeviceId: 'device-test',
    );
    final first = (await snapshots.create(kind: SnapshotKind.manual))!;
    fake.failNextPackageUploadAfterPartial = true;
    await expectLater(engine.publish(first), throwsA(isA<CloudFailure>()));
    expect(await engine.listCommitted(), isEmpty);
    expect(fake.partialPackageCount, 1);

    await engine.publish(first);
    var committed = await engine.listCommitted();
    expect(committed, hasLength(1));
    expect(committed.single.id, first.id);

    // Publishing the same immutable snapshot is idempotent.
    await engine.publish(first);
    expect(await engine.listCommitted(), hasLength(1));

    final downloaded = await engine.downloadToFile(
      committed.single,
      Directory(p.join(temp.path, 'downloads')),
    );
    expect(
      sha256Hex(await downloaded.readAsBytes()),
      first.marker.packageSha256,
    );

    // Tamper with the remote package and ensure the download is rejected.
    fake.files['${first.id}.dndbackup']!.bytes[10] ^= 0xff;
    expect(
      () => engine.downloadToFile(
        committed.single,
        Directory(p.join(temp.path, 'downloads2')),
      ),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('cloud metadata publishes device names and tombstone deletes block resurrection', () async {
    final fake = _InMemoryCloudStore();
    final engine = CloudMirrorEngine(
      store: fake,
      tempDirectory: Directory(p.join(temp.path, 'tmp')),
      currentDeviceId: 'device-test',
    );
    final first = (await snapshots.create(kind: SnapshotKind.manual))!;
    await engine.publish(first);
    await engine.publishDeviceName('device-test', 'Henrik Phone');

    var state = await engine.listState();
    expect(state.deviceNames['device-test'], 'Henrik Phone');
    expect(state.snapshots, hasLength(1));

    final markerBytes = fake.files['${first.id}.commit.json']!.bytes;
    final packageBytes = fake.files['${first.id}.dndbackup']!.bytes;
    await engine.deleteEverywhere(
      state.snapshots.single,
      deletedByDeviceId: 'other-device',
    );
    state = await engine.listState();
    expect(state.snapshots, isEmpty);
    expect(state.deletedSnapshotIds, contains(first.id));
    expect(
      fake.files.containsKey(CloudMirrorEngine.tombstoneFileName(first.id)),
      isTrue,
    );
    expect(fake.files.containsKey('${first.id}.commit.json'), isFalse);
    expect(fake.files.containsKey('${first.id}.dndbackup'), isFalse);
    await expectLater(engine.publish(first), throwsA(isA<CloudFailure>()));

    // A later sync cleans up any leftover files for a tombstoned snapshot.
    fake.files['${first.id}.commit.json'] = _FakeFile(
      '${first.id}.commit.json',
      markerBytes,
    );
    fake.files['${first.id}.dndbackup'] = _FakeFile(
      '${first.id}.dndbackup',
      packageBytes,
    );
    await engine.cleanupTombstonedSnapshotFiles({first.id});
    expect(fake.files.containsKey('${first.id}.commit.json'), isFalse);
    expect(fake.files.containsKey('${first.id}.dndbackup'), isFalse);
  });

  test(
    'cloud retention rotates only current device automatic snapshots',
    () async {
      final fake = _InMemoryCloudStore();
      final engine = CloudMirrorEngine(
        store: fake,
        tempDirectory: Directory(p.join(temp.path, 'tmp')),
        currentDeviceId: 'device-test',
      );
      for (var i = 0; i < 12; i++) {
        now = now.add(const Duration(minutes: 1));
        final record = (await snapshots.create(kind: SnapshotKind.automatic))!;
        await engine.publish(record);
      }
      now = now.add(const Duration(minutes: 1));
      final manual = (await snapshots.create(kind: SnapshotKind.manual))!;
      await engine.publish(manual);

      final committed = await engine.listCommitted();
      expect(
        committed
            .where(
              (item) =>
                  item.manifest.kind == SnapshotKind.automatic &&
                  item.manifest.deviceId == 'device-test',
            )
            .length,
        10,
      );
      expect(committed.any((item) => item.id == manual.id), isTrue);
    },
  );
}

class _TestSafetyFactory implements SnapshotSafetyFactory {
  final SnapshotService service;
  final LocalBackupStore store;

  _TestSafetyFactory(this.service, this.store);

  @override
  Future<void> createSafetySnapshot() async {
    await service.create(kind: SnapshotKind.safety);
    await BackupRetentionPolicy.applyLocal(store);
  }
}

class _FakeFile {
  final String name;
  Uint8List bytes;

  _FakeFile(this.name, this.bytes);
}

class _InMemoryCloudStore implements CloudBackupStore {
  final Map<String, _FakeFile> files = {};
  int _id = 0;
  bool failNextPackageUploadAfterPartial = false;
  int partialPackageCount = 0;

  @override
  String get providerId => 'fake';

  @override
  Future<void> ensureBackupFolder() async {}

  @override
  Future<List<RemoteEntry>> listFolder() async {
    return files.values
        .map(
          (file) => RemoteEntry(
            id: file.name,
            name: file.name,
            size: file.bytes.length,
          ),
        )
        .toList();
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  }) async {
    final bytes = await source.readAsBytes();
    if (failNextPackageUploadAfterPartial && name.endsWith('.dndbackup')) {
      failNextPackageUploadAfterPartial = false;
      partialPackageCount += 1;
      files[name] = _FakeFile(name, Uint8List.fromList(bytes.sublist(0, 8)));
      throw const CloudFailure(CloudFailureKind.network, 'interrupted');
    }
    files[name] = _FakeFile(name, Uint8List.fromList(bytes));
    return RemoteEntry(id: '$name-${_id++}', name: name, size: bytes.length);
  }

  @override
  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  }) async {
    final file = files[entry.id];
    if (file == null) {
      throw const CloudFailure(CloudFailureKind.notFound, 'not found');
    }
    await destination.parent.create(recursive: true);
    await destination.writeAsBytes(file.bytes, flush: true);
  }

  @override
  Future<Uint8List> downloadBytes(
    RemoteEntry entry, {
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    final file = files[entry.id];
    if (file == null) {
      throw const CloudFailure(CloudFailureKind.notFound, 'not found');
    }
    return Uint8List.fromList(file.bytes);
  }

  @override
  Future<void> deleteFile(RemoteEntry entry) async {
    files.remove(entry.id);
  }
}
