import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:path/path.dart' as p;

class LocalSnapshotRecord {
  final SnapshotCommitMarker marker;
  final File packageFile;
  final File markerFile;
  final int packageSize;
  final bool isLocal;

  const LocalSnapshotRecord({
    required this.marker,
    required this.packageFile,
    required this.markerFile,
    required this.packageSize,
    required this.isLocal,
  });

  SnapshotManifest get manifest => marker.manifest;
  String get id => marker.snapshotId;
  SnapshotKind get kind => manifest.kind;
  DateTime get createdAt => manifest.createdAtUtc;
}

class LocalBackupStore {
  final Directory root;

  LocalBackupStore(this.root);

  Directory get localDirectory => Directory(p.join(root.path, 'local'));
  Directory get safetyDirectory => Directory(p.join(root.path, 'safety'));
  Directory get pendingRestoreDirectory =>
      Directory(p.join(root.path, 'pending_restore'));
  File get _uploadStateFile =>
      File(p.join(root.path, 'local_upload_state.json'));

  Future<bool> pendingRestoreExists() {
    return File(p.join(pendingRestoreDirectory.path, 'restore.json')).exists();
  }

  Future<LocalSnapshotRecord> savePackage({
    required BuiltBackupPackage package,
    required bool safety,
  }) async {
    final directory = safety ? safetyDirectory : localDirectory;
    await directory.create(recursive: true);
    final id = package.manifest.snapshotId;
    final packageFile = File(p.join(directory.path, '$id.dndbackup'));
    final markerFile = File(p.join(directory.path, '$id.commit.json'));
    final marker = SnapshotCommitMarker(
      snapshotId: id,
      packageFile: packageFile.uri.pathSegments.last,
      packageSha256: package.sha256,
      manifest: package.manifest,
    );

    final packageTemp = File('${packageFile.path}.tmp');
    await packageTemp.writeAsBytes(package.bytes, flush: true);
    await packageTemp.rename(packageFile.path);

    final markerTemp = File('${markerFile.path}.tmp');
    await markerTemp.writeAsString(jsonEncode(marker.toJson()), flush: true);
    await markerTemp.rename(markerFile.path);

    return LocalSnapshotRecord(
      marker: marker,
      packageFile: packageFile,
      markerFile: markerFile,
      packageSize: package.bytes.length,
      isLocal: true,
    );
  }

  Future<List<LocalSnapshotRecord>> list({
    bool includeSafety = true,
  }) async {
    final result = <LocalSnapshotRecord>[];
    result.addAll(await _listDirectory(localDirectory, isLocal: true));
    if (includeSafety) {
      result.addAll(
        await _listDirectory(safetyDirectory, isLocal: false),
      );
    }
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<List<LocalSnapshotRecord>> _listDirectory(
    Directory directory, {
    required bool isLocal,
  }) async {
    if (!await directory.exists()) return const [];
    final records = <LocalSnapshotRecord>[];
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (!name.endsWith('.commit.json')) continue;
      try {
        final json = jsonDecode(await entity.readAsString());
        final marker = SnapshotCommitMarker.fromJson(
          Map<String, dynamic>.from(json as Map),
        );
        final packageFile = File(
          p.join(directory.path, '${marker.snapshotId}.dndbackup'),
        );
        if (!await packageFile.exists()) continue;
        final size = await packageFile.length();
        records.add(
          LocalSnapshotRecord(
            marker: marker,
            packageFile: packageFile,
            markerFile: entity,
            packageSize: size,
            isLocal: isLocal,
          ),
        );
      } catch (_) {
        // Incomplete or foreign files are not snapshots. They are ignored.
      }
    }
    return records;
  }

  Future<void> delete(LocalSnapshotRecord record) async {
    for (final file in [record.markerFile, record.packageFile]) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    await _clearUploadState(record.id);
  }

  Future<LocalSnapshotRecord?> findByPackageBytes(Uint8List bytes) async {
    final parsed = BackupPackageCodec.parse(
      bytes,
      currentFormatVersion: SnapshotManifest.currentFormatVersion,
    );
    final records = await list(includeSafety: false);
    for (final record in records) {
      if (record.id == parsed.manifest.snapshotId) return record;
    }
    return null;
  }

  Future<Map<String, dynamic>> _readUploadState() async {
    try {
      if (!await _uploadStateFile.exists()) return {};
      final decoded = jsonDecode(await _uploadStateFile.readAsString());
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return {};
  }

  Future<void> _writeUploadState(Map<String, dynamic> state) async {
    await root.create(recursive: true);
    final temp = File('${_uploadStateFile.path}.tmp');
    await temp.writeAsString(jsonEncode(state), flush: true);
    await temp.rename(_uploadStateFile.path);
  }

  Future<void> markUploadIntended(String snapshotId) async {
    final state = await _readUploadState();
    final current = Map<String, dynamic>.from(
      state[snapshotId] as Map? ?? const {},
    );
    current['intended'] = true;
    current['uploaded'] = current['uploaded'] == true;
    state[snapshotId] = current;
    await _writeUploadState(state);
  }

  Future<void> markUploaded(String snapshotId) async {
    final state = await _readUploadState();
    state[snapshotId] = {'intended': true, 'uploaded': true};
    await _writeUploadState(state);
  }

  Future<bool> isUploadIntended(String snapshotId) async {
    final state = await _readUploadState();
    final item = state[snapshotId];
    return item is Map && item['intended'] == true;
  }

  Future<bool> isUploaded(String snapshotId) async {
    final state = await _readUploadState();
    final item = state[snapshotId];
    return item is Map && item['uploaded'] == true;
  }

  Future<void> _clearUploadState(String snapshotId) async {
    final state = await _readUploadState();
    if (state.remove(snapshotId) != null) {
      await _writeUploadState(state);
    }
  }
}
