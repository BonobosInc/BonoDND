import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/local/backup_preferences.dart';
import 'package:dnd/backup/local/local_backup_store.dart';
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:dnd/backup/package/backup_package.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:path/path.dart' as p;

class PreparedRestore {
  final String restoreId;
  final SnapshotManifest manifest;
  final String sourceLabel;

  const PreparedRestore({
    required this.restoreId,
    required this.manifest,
    required this.sourceLabel,
  });
}

class RestoreBootstrapResult {
  final bool applied;
  final String? error;

  const RestoreBootstrapResult({required this.applied, this.error});
}

enum RestoreFeedbackStatus { success, failure }

class RestoreFeedback {
  final RestoreFeedbackStatus status;
  final DateTime atUtc;

  const RestoreFeedback({required this.status, required this.atUtc});

  Map<String, Object?> toJson() => {
    'status': status.name,
    'atUtc': atUtc.toUtc().toIso8601String(),
  };

  factory RestoreFeedback.fromJson(Map<String, dynamic> json) {
    return RestoreFeedback(
      status: json['status'] == RestoreFeedbackStatus.failure.name
          ? RestoreFeedbackStatus.failure
          : RestoreFeedbackStatus.success,
      atUtc:
          DateTime.tryParse('${json['atUtc']}')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}

File _feedbackFile(LocalBackupStore store) =>
    File(p.join(store.root.path, 'restore_feedback.json'));

Future<void> writeRestoreFeedback(
  LocalBackupStore store,
  RestoreFeedback feedback,
) async {
  await store.root.create(recursive: true);
  final file = _feedbackFile(store);
  final temp = File('${file.path}.tmp');
  await temp.writeAsString(jsonEncode(feedback.toJson()), flush: true);
  if (await file.exists()) await file.delete();
  await temp.rename(file.path);
}

Future<RestoreFeedback?> consumeRestoreFeedback(LocalBackupStore store) async {
  final file = _feedbackFile(store);
  if (!await file.exists()) return null;
  try {
    final decoded = jsonDecode(await file.readAsString());
    return RestoreFeedback.fromJson(
      Map<String, dynamic>.from(decoded as Map),
    );
  } catch (_) {
    return null;
  } finally {
    try {
      await file.delete();
    } catch (_) {}
  }
}

class RestoreService {
  final AppDataPaths paths;
  final LocalBackupStore store;

  RestoreService({required this.paths, required this.store});

  /// Validates the archive and builds staged databases/media without touching
  /// live data. Applying happens only at a clean startup boundary.
  Future<PreparedRestore> prepareFromPackage(
    Uint8List packageBytes, {
    required String sourceLabel,
  }) async {
    final parsed = BackupPackageCodec.parse(
      packageBytes,
      currentFormatVersion: SnapshotManifest.currentFormatVersion,
    );
    final manifest = parsed.manifest;

    final temporary = Directory(
      p.join(store.root.path, 'pending_restore_preparing'),
    );
    final target = store.pendingRestoreDirectory;
    if (await temporary.exists()) await temporary.delete(recursive: true);
    await temporary.create(recursive: true);

    try {
      final charactersPath = p.join(temporary.path, 'characters.db');
      final wikiPath = p.join(temporary.path, 'wiki.db');
      try {
        await DatabaseDumpCodec.materialize(
          parsed.charactersDatabaseDump,
          charactersPath,
        );
      } catch (error) {
        throw BackupFormatException(
          'Could not prepare the character database: $error',
        );
      }
      try {
        await DatabaseDumpCodec.materialize(parsed.wikiDatabaseDump, wikiPath);
      } catch (error) {
        throw BackupFormatException(
          'Could not prepare the compendium database: $error',
        );
      }

      final mediaDirectory = Directory(p.join(temporary.path, 'media'));
      await mediaDirectory.create(recursive: true);
      for (final entry in parsed.mediaFiles.entries) {
        final file = File(p.join(mediaDirectory.path, entry.key));
        await file.writeAsBytes(entry.value, flush: true);
      }

      await File(p.join(temporary.path, 'restore.json')).writeAsString(
        jsonEncode({
          'restoreId': manifest.snapshotId,
          'state': 'prepared',
          'sourceLabel': sourceLabel,
          'packageSha256': parsed.packageSha256,
          'manifest': manifest.toJson(),
        }),
        flush: true,
      );

      if (await target.exists()) await target.delete(recursive: true);
      await temporary.rename(target.path);
      return PreparedRestore(
        restoreId: manifest.snapshotId,
        manifest: manifest,
        sourceLabel: sourceLabel,
      );
    } catch (_) {
      try {
        if (await temporary.exists()) await temporary.delete(recursive: true);
      } catch (_) {}
      rethrow;
    }
  }
}

/// Applies a prepared restore before normal database managers open.
class RestoreBootstrap {
  final AppDataPaths paths;
  final LocalBackupStore store;
  final SnapshotSafetyFactory safetyFactory;

  RestoreBootstrap({
    required this.paths,
    required this.store,
    required this.safetyFactory,
  });

  Future<bool> hasPendingRestore() async {
    return File(
      p.join(store.pendingRestoreDirectory.path, 'restore.json'),
    ).exists();
  }

  Future<RestoreBootstrapResult> applyIfPending() async {
    final pending = store.pendingRestoreDirectory;
    final metadataFile = File(p.join(pending.path, 'restore.json'));
    if (!await metadataFile.exists()) {
      return const RestoreBootstrapResult(applied: false);
    }

    String? charactersTarget;
    String? wikiTarget;
    String? mediaTarget;
    var preservePendingForRetry = false;

    try {
      final meta = Map<String, dynamic>.from(
        jsonDecode(await metadataFile.readAsString()) as Map,
      );
      var state = '${meta['state'] ?? 'prepared'}';
      final manifest = SnapshotManifest.fromJson(
        Map<String, dynamic>.from(meta['manifest'] as Map),
      );
      charactersTarget = await paths.charactersDatabasePath();
      wikiTarget = await paths.wikiDatabasePath();
      mediaTarget = (await paths.mediaDirectory()).path;
      final charactersStage = File(p.join(pending.path, 'characters.db'));
      final wikiStage = File(p.join(pending.path, 'wiki.db'));
      final mediaStage = Directory(p.join(pending.path, 'media'));

      if (state == 'complete') {
        await writeRestoreFeedback(
          store,
          RestoreFeedback(
            status: RestoreFeedbackStatus.success,
            atUtc: DateTime.now().toUtc(),
          ),
        );
        await _cleanupCompleted(
          pending,
          charactersTarget,
          wikiTarget,
          mediaTarget,
        );
        return const RestoreBootstrapResult(applied: true);
      }

      if (state == 'prepared') {
        await safetyFactory.createSafetySnapshot();
        state = 'applying';
        meta['state'] = state;
        await metadataFile.writeAsString(jsonEncode(meta), flush: true);
      }

      if (state == 'applying') {
        try {
          await _swapFile(charactersStage.path, charactersTarget);
          await _swapFile(wikiStage.path, wikiTarget);
          await _swapDirectory(mediaStage.path, mediaTarget);
          await BackupPreferences.apply(manifest.preferences);
          meta['state'] = 'complete';
          await metadataFile.writeAsString(jsonEncode(meta), flush: true);
          await writeRestoreFeedback(
            store,
            RestoreFeedback(
              status: RestoreFeedbackStatus.success,
              atUtc: DateTime.now().toUtc(),
            ),
          );
          await _cleanupCompleted(
            pending,
            charactersTarget,
            wikiTarget,
            mediaTarget,
          );
        } catch (error) {
          // Put every already-replaced target back. If rollback succeeds the
          // failed restore is discarded and the user is informed on Home;
          // otherwise keep it staged for a retry on the next launch.
          try {
            await _rollbackFile(charactersTarget);
            await _rollbackFile(wikiTarget);
            await _rollbackDirectory(mediaTarget);
          } catch (_) {
            preservePendingForRetry = true;
            rethrow;
          }
          await _discardPending(
            pending,
            charactersTarget,
            wikiTarget,
            mediaTarget,
          );
          await writeRestoreFeedback(
            store,
            RestoreFeedback(
              status: RestoreFeedbackStatus.failure,
              atUtc: DateTime.now().toUtc(),
            ),
          );
          return RestoreBootstrapResult(
            applied: false,
            error: '$error',
          );
        }
      }
      return const RestoreBootstrapResult(applied: true);
    } catch (error) {
      if (!preservePendingForRetry) {
        if (charactersTarget != null &&
            wikiTarget != null &&
            mediaTarget != null) {
          try {
            await _rollbackFile(charactersTarget);
            await _rollbackFile(wikiTarget);
            await _rollbackDirectory(mediaTarget);
            await _discardPending(
              pending,
              charactersTarget,
              wikiTarget,
              mediaTarget,
            );
          } catch (_) {
            preservePendingForRetry = true;
          }
        }
        if (!preservePendingForRetry) {
          try {
            await writeRestoreFeedback(
              store,
              RestoreFeedback(
                status: RestoreFeedbackStatus.failure,
                atUtc: DateTime.now().toUtc(),
              ),
            );
          } catch (_) {}
        }
      }
      return RestoreBootstrapResult(
        applied: false,
        error: '$error',
      );
    }
  }

  Future<void> _discardPending(
    Directory pending,
    String charactersTarget,
    String wikiTarget,
    String mediaTarget,
  ) async {
    await _deleteIfExists('$charactersTarget.restore-new');
    await _deleteIfExists('$wikiTarget.restore-new');
    await _deleteRecursiveIfExists('$mediaTarget.restore-new');
    await _deleteRecursiveIfExists('$mediaTarget.restore-old');
    try {
      if (await pending.exists()) await pending.delete(recursive: true);
    } catch (_) {}
  }

  Future<void> _rollbackFile(String targetPath) async {
    final old = File('$targetPath.restore-old');
    if (!await old.exists()) return;
    final target = File(targetPath);
    if (await target.exists()) await target.delete();
    await old.rename(target.path);
    await _deleteIfExists('$targetPath.restore-new');
  }

  Future<void> _rollbackDirectory(String targetPath) async {
    final old = Directory('$targetPath.restore-old');
    if (!await old.exists()) return;
    final target = Directory(targetPath);
    if (await target.exists()) await target.delete(recursive: true);
    await old.rename(target.path);
    await _deleteRecursiveIfExists('$targetPath.restore-new');
  }

  Future<void> _cleanupCompleted(
    Directory pending,
    String charactersTarget,
    String wikiTarget,
    String mediaTarget,
  ) async {
    await _deleteIfExists('$charactersTarget.restore-old');
    await _deleteIfExists('$wikiTarget.restore-old');
    await _deleteRecursiveIfExists('$mediaTarget.restore-old');
    await _deleteIfExists('$charactersTarget.restore-new');
    await _deleteIfExists('$wikiTarget.restore-new');
    await _deleteRecursiveIfExists('$mediaTarget.restore-new');
    try {
      await pending.delete(recursive: true);
    } catch (_) {}
  }

  Future<void> _swapFile(String sourcePath, String targetPath) async {
    final source = File(sourcePath);
    final target = File(targetPath);
    final newPath = '$targetPath.restore-new';
    final oldPath = '$targetPath.restore-old';
    await target.parent.create(recursive: true);

    // Recover a target that was moved aside just before a crash.
    if (!await target.exists() && await File(oldPath).exists()) {
      await File(oldPath).rename(target.path);
    }
    await _deleteIfExists(newPath);
    if (await source.exists()) {
      await source.copy(newPath);
    }

    await _deleteIfExists(oldPath);
    if (await target.exists()) {
      await target.rename(oldPath);
      for (final suffix in ['-wal', '-shm']) {
        await _deleteIfExists('$targetPath$suffix');
      }
    }
    if (await source.exists()) {
      await File(newPath).rename(target.path);
    }
  }

  Future<void> _swapDirectory(String sourcePath, String targetPath) async {
    final source = Directory(sourcePath);
    final target = Directory(targetPath);
    final newPath = '$targetPath.restore-new';
    final oldPath = '$targetPath.restore-old';
    await Directory(target.parent.path).create(recursive: true);

    if (!await target.exists() && await Directory(oldPath).exists()) {
      await Directory(oldPath).rename(target.path);
    }
    await _deleteRecursiveIfExists(newPath);
    if (await source.exists()) {
      await _copyDirectory(source, Directory(newPath));
    }

    await _deleteRecursiveIfExists(oldPath);
    if (await target.exists()) {
      await target.rename(oldPath);
    }
    if (await source.exists()) {
      await Directory(newPath).rename(target.path);
    }
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      final name = p.basename(entity.path);
      if (entity is File) {
        await entity.copy(p.join(destination.path, name));
      } else if (entity is Directory) {
        await _copyDirectory(entity, Directory(p.join(destination.path, name)));
      }
    }
  }

  Future<void> _deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<void> _deleteRecursiveIfExists(String path) async {
    final directory = Directory(path);
    if (await directory.exists()) await directory.delete(recursive: true);
  }
}

abstract interface class SnapshotSafetyFactory {
  Future<void> createSafetySnapshot();
}
