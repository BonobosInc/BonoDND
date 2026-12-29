import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/local/backup_preferences.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:dnd/data/snapshot_media_guard.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class SnapshotService {
  final AppDataPaths paths;
  final LocalBackupStore store;
  final String appVersion;
  final String deviceId;
  final String deviceLabel;
  final DateTime Function() clock;

  SnapshotService({
    required this.paths,
    required this.store,
    required this.appVersion,
    required this.deviceId,
    required this.deviceLabel,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  Future<LocalSnapshotRecord?> create({
    required SnapshotKind kind,
    Map<String, Object?>? preferences,
    String? parentSnapshotId,
    String? restoredFromSnapshotId,
    String? note,
    bool skipIfUnchanged = false,
  }) async {
    final mediaDirectory = await paths.mediaDirectory();
    final pinned = <String>{};
    try {
      final initialKeys = await _listMediaKeys(mediaDirectory);
      pinned.addAll(initialKeys);
      SnapshotMediaGuard.pin(initialKeys);

      final charactersDump = await DatabaseDumpCodec.dump(
        await paths.charactersDatabasePath(),
      );
      final wikiDump = await DatabaseDumpCodec.dump(
        await paths.wikiDatabasePath(),
      );

      // Pick up media materialised while the databases were being read. The
      // second read is safe because pinned files cannot be deleted.
      final finalKeys = await _listMediaKeys(mediaDirectory);
      final newKeys = finalKeys.toSet().difference(pinned.toSet()).toList();
      if (newKeys.isNotEmpty) {
        pinned.addAll(newKeys);
        SnapshotMediaGuard.pin(newKeys);
      }

      final mediaFiles = <String, Uint8List>{};
      for (final key in pinned) {
        final file = File(p.join(mediaDirectory.path, key));
        if (!await file.exists()) continue;
        mediaFiles[key] = await file.readAsBytes();
      }

      final snapshotId =
          'snap_${const Uuid().v4().replaceAll('-', '').substring(0, 24)}';
      final normalizedNote = _normalizeNote(note);
      final summary = SnapshotSummary(
        characters: _countDumpRows(charactersDump, const {'info'}),
        compendiumEntries: _countDumpRows(wikiDump, const {
          'wiki_classes',
          'wiki_races',
          'wiki_backgrounds',
          'wiki_feats',
          'wiki_spells',
          'wiki_creatures',
          'wiki_items',
        }),
        mediaFiles: mediaFiles.length,
      );
      final built = BackupPackageCodec.build(
        snapshotId: snapshotId,
        createdAtUtc: clock().toUtc(),
        deviceId: deviceId,
        deviceLabel: deviceLabel,
        appVersion: appVersion,
        kind: kind,
        charactersDatabaseDump: charactersDump,
        wikiDatabaseDump: wikiDump,
        mediaFiles: mediaFiles,
        preferences: preferences ?? await BackupPreferences.capture(),
        parentSnapshotId: parentSnapshotId,
        restoredFromSnapshotId: restoredFromSnapshotId,
        note: normalizedNote,
        summary: summary,
      );
      final saved = await store.savePackage(
        package: built,
        safety: kind == SnapshotKind.safety,
      );
      if (skipIfUnchanged && kind == SnapshotKind.automatic) {
        final snapshots = await store.list(includeSafety: false);
        final previous = snapshots.where(
          (item) =>
              item.id != saved.id &&
              item.kind == SnapshotKind.automatic &&
              item.manifest.deviceId == deviceId,
        );
        if (previous.isNotEmpty &&
            previous.first.manifest.contentFingerprint ==
                saved.manifest.contentFingerprint) {
          await store.delete(saved);
          return null;
        }
      }
      return saved;
    } finally {
      SnapshotMediaGuard.unpin(pinned);
    }
  }

  static String? _normalizeNote(String? note) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length <= SnapshotManifest.maxNoteLength) return trimmed;
    return trimmed.substring(0, SnapshotManifest.maxNoteLength).trim();
  }

  static int _countDumpRows(Uint8List dump, Set<String> tables) {
    try {
      final decoded = jsonDecode(utf8.decode(dump));
      if (decoded is! Map || decoded['exists'] != true) return 0;
      final tableMap = decoded['tables'];
      if (tableMap is! Map) return 0;
      var total = 0;
      for (final tableName in tables) {
        final entry = tableMap[tableName];
        if (entry is! Map) continue;
        final rows = entry['rows'];
        if (rows is List) total += rows.length;
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<List<String>> _listMediaKeys(Directory directory) async {
    if (!await directory.exists()) return const [];
    final keys = <String>[];
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (RegExp(r'^[a-f0-9]{64}\.(jpg|png|webp)$').hasMatch(name)) {
        keys.add(name);
      }
    }
    return keys;
  }
}

class BackupRetentionPolicy {
  static const int localAutomaticLimit = 3;
  static const int cloudAutomaticPerDeviceLimit = 10;
  static const int safetyLimit = 3;

  /// Deletes only local records that the policy is allowed to rotate.
  /// Pending cloud uploads, manual snapshots and the newest safety copies are
  /// never removed here.
  static Future<void> applyLocal(LocalBackupStore store) async {
    final records = await store.list(includeSafety: true);

    var safetySeen = 0;
    for (final record in records.where((r) => r.kind == SnapshotKind.safety)) {
      safetySeen += 1;
      if (safetySeen > safetyLimit) await store.delete(record);
    }

    final automatic = records
        .where((r) => r.kind == SnapshotKind.automatic && r.isLocal)
        .toList();
    var automaticSeen = 0;
    for (final record in automatic) {
      automaticSeen += 1;
      if (automaticSeen <= localAutomaticLimit) continue;
      final intended = await store.isUploadIntended(record.id);
      final uploaded = await store.isUploaded(record.id);
      if (intended && !uploaded) continue;
      await store.delete(record);
    }
  }
}
