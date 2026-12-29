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

class CloudFolderState {
  final List<CloudSnapshot> snapshots;
  final Set<String> deletedSnapshotIds;
  final Map<String, String> deviceNames;

  const CloudFolderState({
    required this.snapshots,
    required this.deletedSnapshotIds,
    required this.deviceNames,
  });
}

/// Provider-neutral upload/list/download/delete orchestration.
///
/// A snapshot is committed only after its package upload succeeds and its
/// marker is uploaded afterwards. Uncommitted packages are ignored.
class CloudMirrorEngine {
  static const String markerSuffix = '.commit.json';
  static const String packageSuffix = '.dndbackup';
  static const String tombstoneSuffix = '.deleted.json';
  static const String _deviceNameKind = 'bonodnd.device.name';
  static const String _tombstoneKind = 'bonodnd.snapshot.deleted';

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
  static String tombstoneFileName(String snapshotId) =>
      '.$snapshotId$tombstoneSuffix';
  static String deviceFileName(String deviceId) => '.device_$deviceId.json';

  static final RegExp _tombstonePattern = RegExp(
    r'^\.(snap_[A-Za-z0-9_-]+)\.deleted\.json$',
  );
  static final RegExp _deviceFilePattern = RegExp(
    r'^\.device_([A-Za-z0-9_-]+)\.json$',
  );
  static final RegExp _safeDeviceIdPattern = RegExp(r'^[A-Za-z0-9_-]{4,80}$');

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
    if (existing.any((entry) => entry.name == tombstoneFileName(record.id))) {
      throw const CloudFailure(
        CloudFailureKind.conflict,
        'This snapshot was deleted on another device.',
      );
    }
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
      await store.uploadFile(name: expectedMarkerName, source: markerTemp);
    } finally {
      try {
        if (await markerTemp.exists()) await markerTemp.delete();
      } catch (_) {}
    }

    if (applyRetention) await applyCloudRetention();
  }

  Future<List<CloudSnapshot>> listCommitted() async =>
      (await listState()).snapshots;

  Future<CloudFolderState> listState() async {
    await store.ensureBackupFolder();
    final entries = await store.listFolder();
    final byName = <String, RemoteEntry>{
      for (final entry in entries) entry.name: entry,
    };
    final deletedIds = <String>{};
    for (final entry in entries) {
      final match = _tombstonePattern.firstMatch(entry.name);
      if (match != null) deletedIds.add(match.group(1)!);
    }
    final deviceNames = await _readDeviceNames(entries);
    final result = <CloudSnapshot>[];
    for (final entry in entries) {
      if (!entry.name.endsWith(markerSuffix)) continue;
      final markerSnapshotId = entry.name.substring(
        0,
        entry.name.length - markerSuffix.length,
      );
      if (deletedIds.contains(markerSnapshotId)) continue;
      final snapshot = await _readMarker(entry, entries);
      if (snapshot == null) continue;
      if (deletedIds.contains(snapshot.id)) continue;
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
    result.sort(
      (a, b) => b.manifest.createdAtUtc.compareTo(a.manifest.createdAtUtc),
    );
    return CloudFolderState(
      snapshots: result,
      deletedSnapshotIds: deletedIds,
      deviceNames: deviceNames,
    );
  }

  Future<Map<String, String>> _readDeviceNames(
    List<RemoteEntry> entries,
  ) async {
    final result = <String, String>{};
    for (final entry in entries) {
      final match = _deviceFilePattern.firstMatch(entry.name);
      if (match == null) continue;
      try {
        final bytes = await store.downloadBytes(entry, maxBytes: 64 * 1024);
        final decoded = jsonDecode(utf8.decode(bytes, allowMalformed: false));
        if (decoded is! Map) continue;
        if (decoded['kind'] != _deviceNameKind) continue;
        final deviceId = '${decoded['deviceId']}';
        final name = '${decoded['deviceName']}'.trim();
        if (deviceId != match.group(1) ||
            !_safeDeviceIdPattern.hasMatch(deviceId) ||
            name.isEmpty) {
          continue;
        }
        result[deviceId] = name;
      } catch (_) {
        // Ignore damaged or unreadable device-name metadata.
      }
    }
    return result;
  }

  Future<void> publishDeviceName(String deviceId, String deviceName) async {
    if (!_safeDeviceIdPattern.hasMatch(deviceId)) return;
    final normalized = deviceName.trim();
    if (normalized.isEmpty) return;
    await store.ensureBackupFolder();
    final entries = await store.listFolder();
    final fileName = deviceFileName(deviceId);
    final existing = entries.where((entry) => entry.name == fileName).toList();
    if (existing.isNotEmpty) {
      try {
        final bytes = await store.downloadBytes(
          existing.first,
          maxBytes: 64 * 1024,
        );
        final decoded = jsonDecode(utf8.decode(bytes, allowMalformed: false));
        if (decoded is Map &&
            decoded['deviceId'] == deviceId &&
            decoded['deviceName'] == normalized) {
          return;
        }
      } catch (_) {
        // Rewrite missing or damaged metadata below.
      }
    }
    final temp = File(p.join(tempDirectory.path, '$deviceId.device-name.tmp'));
    await temp.parent.create(recursive: true);
    await temp.writeAsString(
      jsonEncode({
        'kind': _deviceNameKind,
        'formatVersion': 1,
        'deviceId': deviceId,
        'deviceName': normalized,
        'updatedAtUtc': clock().toUtc().toIso8601String(),
      }),
      flush: true,
    );
    try {
      await store.uploadFile(name: fileName, source: temp);
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
    }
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
    final target = File(p.join(destination.path, packageFileName(snapshot.id)));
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

  Future<void> deleteEverywhere(
    CloudSnapshot snapshot, {
    required String deletedByDeviceId,
  }) async {
    await store.ensureBackupFolder();
    final temp = File(
      p.join(tempDirectory.path, '${snapshot.id}.tombstone.tmp'),
    );
    await temp.parent.create(recursive: true);
    await temp.writeAsString(
      jsonEncode({
        'kind': _tombstoneKind,
        'formatVersion': 1,
        'snapshotId': snapshot.id,
        'deletedAtUtc': clock().toUtc().toIso8601String(),
        'deletedByDeviceId': deletedByDeviceId,
      }),
      flush: true,
    );
    try {
      await store.uploadFile(
        name: tombstoneFileName(snapshot.id),
        source: temp,
      );
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
    }
    await deleteSnapshot(snapshot);
  }

  Future<void> cleanupTombstonedSnapshotFiles(Set<String> snapshotIds) async {
    if (snapshotIds.isEmpty) return;
    await store.ensureBackupFolder();
    final entries = await store.listFolder();
    for (final entry in entries) {
      for (final id in snapshotIds) {
        if (entry.name == packageFileName(id) ||
            entry.name == markerFileName(id)) {
          try {
            await store.deleteFile(entry);
          } catch (_) {
            // Leave the tombstone in place so later syncs can retry cleanup.
          }
          break;
        }
      }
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
    for (
      var i = BackupRetentionPolicyCloud.limit;
      i < ownAutomatic.length;
      i++
    ) {
      await deleteSnapshot(ownAutomatic[i]);
    }
  }

  static final RegExp _sha256 = RegExp(r'^[a-f0-9]{64}$');
}

class BackupRetentionPolicyCloud {
  static const int limit = 10;
}
