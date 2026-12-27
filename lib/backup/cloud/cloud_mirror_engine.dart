import 'dart:convert';
import 'dart:io';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:path/path.dart' as p;

class CloudSnapshot {
  final SnapshotCommitMarker marker;
  final RemoteEntry packageEntry;
  final RemoteEntry markerEntry;

  const CloudSnapshot({
    required this.marker,
    required this.packageEntry,
    required this.markerEntry,
  });

  SnapshotManifest get manifest => marker.manifest;
  String get id => marker.snapshotId;
}

/// Provider-neutral upload/list/download/delete orchestration.
///
/// A snapshot is committed only after its package upload succeeds and its
/// marker is uploaded afterwards. Uncommitted packages are ignored.
class CloudMirrorEngine {
  static const String markerSuffix = '.commit.json';
  static const String packageSuffix = '.dndbackup';

  final CloudBackupStore store;
  final Directory tempDirectory;
  final String currentDeviceId;
  final DateTime Function() clock;

  CloudMirrorEngine({
    required this.store,
    required this.tempDirectory,
    required this.currentDeviceId,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  static String packageFileName(String snapshotId) =>
      '$snapshotId$packageSuffix';
  static String markerFileName(String snapshotId) => '$snapshotId$markerSuffix';

  Future<void> publish(
    LocalSnapshotRecord record, {
    bool applyRetention = true,
  }) async {
    final bytes = await record.packageFile.readAsBytes();
    if (sha256Hex(bytes) != record.marker.packageSha256) {
      throw const BackupFormatException(
        'Local snapshot changed after it was created.',
      );
    }
    await store.ensureBackupFolder();
    final existing = await store.listFolder();
    final expectedMarkerName = markerFileName(record.id);
    final expectedPackageName = packageFileName(record.id);
    final existingMarkers = existing
        .where((entry) => entry.name == expectedMarkerName)
        .toList();
    if (existingMarkers.isNotEmpty) {
      final existingSnapshot = await _readMarker(
        existingMarkers.first,
        existing,
      );
      if (existingSnapshot == null) {
        throw const CloudFailure(
          CloudFailureKind.conflict,
          'A damaged commit marker already exists for this snapshot.',
        );
      }
      if (existingSnapshot.marker.packageSha256 ==
          record.marker.packageSha256) {
        return;
      }
      throw const CloudFailure(
        CloudFailureKind.conflict,
        'A different snapshot already uses this identifier.',
      );
    }

    // Remove package leftovers from an interrupted earlier upload. They were
    // never committed, so replacing them is safe.
    for (final old in existing.where((e) => e.name == expectedPackageName)) {
      await store.deleteFile(old);
    }

    final uploaded = await store.uploadFile(
      name: expectedPackageName,
      source: record.packageFile,
    );
    if (uploaded.size != null && uploaded.size != record.packageSize) {
      try {
        await store.deleteFile(uploaded);
      } catch (_) {}
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'The provider reported an unexpected uploaded size.',
      );
    }

    final markerTemp = File(
      p.join(tempDirectory.path, '${record.id}.marker.tmp'),
    );
    await markerTemp.parent.create(recursive: true);
    await markerTemp.writeAsString(
      jsonEncode(record.marker.toJson()),
      flush: true,
    );
    try {
      await store.uploadFile(
        name: expectedMarkerName,
        source: markerTemp,
      );
    } finally {
      try {
        if (await markerTemp.exists()) await markerTemp.delete();
      } catch (_) {}
    }

    if (applyRetention) await applyCloudRetention();
  }

  Future<List<CloudSnapshot>> listCommitted() async {
    await store.ensureBackupFolder();
    final entries = await store.listFolder();
    final byName = <String, RemoteEntry>{
      for (final entry in entries) entry.name: entry,
    };
    final result = <CloudSnapshot>[];
    for (final entry in entries) {
      if (!entry.name.endsWith(markerSuffix)) continue;
      final snapshot = await _readMarker(entry, entries);
      if (snapshot == null) continue;
      final packageEntry = byName[snapshot.marker.packageFile];
      if (packageEntry == null) continue;
      result.add(
        CloudSnapshot(
          marker: snapshot.marker,
          packageEntry: packageEntry,
          markerEntry: entry,
        ),
      );
    }
    result.sort((a, b) => b.manifest.createdAtUtc.compareTo(a.manifest.createdAtUtc));
    return result;
  }

  Future<CloudSnapshot?> _readMarker(
    RemoteEntry markerEntry,
    List<RemoteEntry> entries,
  ) async {
    try {
      final bytes = await store.downloadBytes(markerEntry);
      final json = jsonDecode(utf8.decode(bytes, allowMalformed: false));
      final marker = SnapshotCommitMarker.fromJson(
        Map<String, dynamic>.from(json as Map),
      );
      if (markerEntry.name != markerFileName(marker.snapshotId)) return null;
      if (marker.packageFile != packageFileName(marker.snapshotId)) return null;
      if (marker.manifest.snapshotId != marker.snapshotId) return null;
      if (!_sha256.hasMatch(marker.packageSha256)) return null;
      RemoteEntry? packageEntry;
      for (final entry in entries) {
        if (entry.name == marker.packageFile) {
          packageEntry = entry;
          break;
        }
      }
      if (packageEntry == null) return null;
      return CloudSnapshot(
        marker: marker,
        packageEntry: packageEntry,
        markerEntry: markerEntry,
      );
    } catch (_) {
      return null;
    }
  }

  Future<File> downloadToFile(
    CloudSnapshot snapshot,
    Directory destination,
  ) async {
    await destination.create(recursive: true);
    final target = File(
      p.join(destination.path, packageFileName(snapshot.id)),
    );
    final temp = File('${target.path}.part');
    try {
      await store.downloadFile(entry: snapshot.packageEntry, destination: temp);
      final digest = sha256Hex(await temp.readAsBytes());
      if (digest != snapshot.marker.packageSha256) {
        throw const BackupFormatException(
          'The downloaded snapshot failed its integrity check.',
        );
      }
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
      return target;
    } catch (_) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> deleteSnapshot(CloudSnapshot snapshot) async {
    // Remove the marker first: if deletion is interrupted, the leftover
    // package is an ignored orphan rather than a half-valid snapshot.
    await store.deleteFile(snapshot.markerEntry);
    await store.deleteFile(snapshot.packageEntry);
  }

  Future<void> applyCloudRetention() async {
    final snapshots = await listCommitted();
    final ownAutomatic = snapshots
        .where(
          (snapshot) =>
              snapshot.manifest.kind == SnapshotKind.automatic &&
              snapshot.manifest.deviceId == currentDeviceId,
        )
        .toList();
    // Never remove the newest snapshot, even if configuration changes later.
    for (var i = BackupRetentionPolicyCloud.limit; i < ownAutomatic.length; i++) {
      await deleteSnapshot(ownAutomatic[i]);
    }
  }

  static final RegExp _sha256 = RegExp(r'^[a-f0-9]{64}$');
}

class BackupRetentionPolicyCloud {
  static const int limit = 10;
}
