import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

enum FolderDestinationKind { androidSaf, directory }

class FolderDestinationConfig {
  final FolderDestinationKind kind;
  final String location;
  final String? folderDocumentId;
  final String label;

  const FolderDestinationConfig({
    required this.kind,
    required this.location,
    required this.label,
    this.folderDocumentId,
  });

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'location': location,
    'folderDocumentId': folderDocumentId,
    'label': label,
  };

  factory FolderDestinationConfig.fromJson(Map<String, dynamic> json) {
    final kind = json['kind'] == FolderDestinationKind.androidSaf.name
        ? FolderDestinationKind.androidSaf
        : FolderDestinationKind.directory;
    return FolderDestinationConfig(
      kind: kind,
      location: '${json['location']}',
      folderDocumentId: json['folderDocumentId'] as String?,
      label: '${json['label']}',
    );
  }
}

abstract interface class FolderDestinationGateway {
  Future<FolderDestinationConfig?> pick({required String dialogTitle});

  CloudBackupStore storeFor(FolderDestinationConfig config);

  Future<void> release(FolderDestinationConfig config);
}

/// Resolves the managed `BonoDND/Backups` folder for a directory-picker
/// selection without nesting it when the user picked `BonoDND` or
/// `BonoDND/Backups` itself.
({String managedPath, String label}) resolveDirectoryFolderSelection(
  String selectedPath,
) {
  final normalized = p.normalize(p.absolute(selectedPath));
  final name = p.basename(normalized);
  final lowerName = name.toLowerCase();
  final parent = p.dirname(normalized);
  final parentName = p.basename(parent);
  if (lowerName == 'backups' && parentName.toLowerCase() == 'bonodnd') {
    final grandParent = p.dirname(parent);
    final label = p.basename(grandParent);
    return (managedPath: normalized, label: label.isEmpty ? 'BonoDND' : label);
  }
  if (lowerName == 'bonodnd') {
    final label = p.basename(parent);
    return (
      managedPath: p.join(normalized, 'Backups'),
      label: label.isEmpty ? 'BonoDND' : label,
    );
  }
  return (
    managedPath: p.join(normalized, 'BonoDND', 'Backups'),
    label: name.isEmpty ? 'Folder' : name,
  );
}

/// Device implementation: SAF on Android, a normal directory on desktop.
class DeviceFolderDestinationGateway implements FolderDestinationGateway {
  static const MethodChannel _safChannel = MethodChannel(
    'com.bonobo.dnd/folder_store',
  );

  @override
  Future<FolderDestinationConfig?> pick({required String dialogTitle}) async {
    if (Platform.isAndroid) {
      final uri = await FilePicker.pickDirectory(
        dialogTitle: dialogTitle,
        androidOptions: const FilePickerAndroidOptions(
          safOptions: AndroidSAFOptions(
            grant: AndroidSAFGrant.lifetime,
            accessMode: AndroidSAFAccessMode.readWrite,
            persistGrant: true,
            copyToCache: false,
          ),
        ),
      );
      if (uri == null) return null;
      try {
        final result = await _safChannel.invokeMapMethod<String, dynamic>(
          'prepareManagedFolder',
          {'treeUri': uri.toString()},
        );
        if (result == null) {
          throw const CloudFailure(
            CloudFailureKind.invalidResponse,
            'The selected folder could not be prepared.',
          );
        }
        return FolderDestinationConfig(
          kind: FolderDestinationKind.androidSaf,
          location: uri.toString(),
          folderDocumentId: '${result['folderId']}',
          label: '${result['parentLabel'] ?? 'Folder'}',
        );
      } catch (_) {
        await release(
          FolderDestinationConfig(
            kind: FolderDestinationKind.androidSaf,
            location: uri.toString(),
            label: 'Folder',
          ),
        );
        rethrow;
      }
    }

    final selected = await FilePicker.pickDirectory(dialogTitle: dialogTitle);
    if (selected == null) return null;
    final parentPath = selected.isScheme('file')
        ? selected.toFilePath(windows: Platform.isWindows)
        : selected.path;
    final parent = Directory(parentPath);
    if (!await parent.exists()) {
      throw const CloudFailure(
        CloudFailureKind.notFound,
        'The selected folder no longer exists.',
      );
    }
    final selection = resolveDirectoryFolderSelection(parent.path);
    final managed = Directory(selection.managedPath);
    await managed.create(recursive: true);
    return FolderDestinationConfig(
      kind: FolderDestinationKind.directory,
      location: managed.path,
      label: selection.label,
    );
  }

  @override
  CloudBackupStore storeFor(FolderDestinationConfig config) {
    switch (config.kind) {
      case FolderDestinationKind.androidSaf:
        return AndroidSafFolderStore(
          treeUri: config.location,
          folderDocumentId: config.folderDocumentId!,
        );
      case FolderDestinationKind.directory:
        return LocalFolderStore(Directory(config.location));
    }
  }

  @override
  Future<void> release(FolderDestinationConfig config) async {
    if (config.kind != FolderDestinationKind.androidSaf) return;
    try {
      await _safChannel.invokeMethod('releaseGrant', {
        'treeUri': config.location,
      });
    } catch (_) {
      // Losing a persisted grant is harmless; the user can pick the folder
      // again and no backup files are deleted by releasing access.
    }
  }
}

class LocalFolderStore implements CloudBackupStore {
  final Directory directory;

  LocalFolderStore(this.directory);

  @override
  String get providerId => 'folder';

  CloudFailure _unavailable(Object error) {
    if (error is CloudFailure) return error;
    if (error is FileSystemException) {
      final code = error.osError?.errorCode;
      final detail = '${error.osError?.message ?? ''} ${error.message}'
          .toLowerCase();
      if (code == 28 ||
          code == 112 ||
          detail.contains('no space') ||
          detail.contains('disk full')) {
        return const CloudFailure(
          CloudFailureKind.quotaExceeded,
          'The selected backup folder has no space left.',
        );
      }
    }
    return CloudFailure(
      CloudFailureKind.permissionDenied,
      'The selected backup folder is not accessible.',
    );
  }

  Future<void> _requireFolder() async {
    if (!await directory.exists()) {
      throw const CloudFailure(
        CloudFailureKind.notFound,
        'The selected backup folder is unavailable.',
      );
    }
  }

  @override
  Future<void> ensureBackupFolder() => _requireFolder();

  @override
  Future<List<RemoteEntry>> listFolder() async {
    try {
      await _requireFolder();
      final result = <RemoteEntry>[];
      await for (final entity in directory.list(followLinks: false)) {
        if (entity is! File) continue;
        final stat = await entity.stat();
        result.add(
          RemoteEntry(
            id: p.basename(entity.path),
            name: p.basename(entity.path),
            size: stat.size,
            modifiedAt: stat.modified.toUtc(),
          ),
        );
      }
      return result;
    } catch (error) {
      throw _unavailable(error);
    }
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  }) async {
    try {
      await _requireFolder();
      final target = File(p.join(directory.path, name));
      final temp = File('${target.path}.uploading');
      await source.copy(temp.path);
      if (await target.exists()) await target.delete();
      await temp.rename(target.path);
      return RemoteEntry(
        id: name,
        name: name,
        size: await target.length(),
        modifiedAt: (await target.lastModified()).toUtc(),
      );
    } catch (error) {
      throw _unavailable(error);
    }
  }

  @override
  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  }) async {
    try {
      await _requireFolder();
      final source = File(p.join(directory.path, entry.name));
      if (!await source.exists()) {
        throw const CloudFailure(
          CloudFailureKind.notFound,
          'The backup file is no longer in the folder.',
        );
      }
      await destination.parent.create(recursive: true);
      await source.copy(destination.path);
    } catch (error) {
      throw _unavailable(error);
    }
  }

  @override
  Future<Uint8List> downloadBytes(
    RemoteEntry entry, {
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    try {
      final source = File(p.join(directory.path, entry.name));
      if (!await source.exists()) {
        throw const CloudFailure(
          CloudFailureKind.notFound,
          'The backup file is no longer in the folder.',
        );
      }
      final length = await source.length();
      if (length > maxBytes) {
        throw const CloudFailure(
          CloudFailureKind.invalidResponse,
          'The backup metadata file is unexpectedly large.',
        );
      }
      return await source.readAsBytes();
    } catch (error) {
      throw _unavailable(error);
    }
  }

  @override
  Future<void> deleteFile(RemoteEntry entry) async {
    try {
      await _requireFolder();
      final file = File(p.join(directory.path, entry.name));
      if (await file.exists()) await file.delete();
    } catch (error) {
      throw _unavailable(error);
    }
  }
}

/// Android Storage Access Framework store. The native side only touches
/// snapshot files inside the app-managed `BonoDND/Backups` document tree.
class AndroidSafFolderStore implements CloudBackupStore {
  static const MethodChannel _channel = MethodChannel(
    'com.bonobo.dnd/folder_store',
  );

  final String treeUri;
  final String folderDocumentId;

  AndroidSafFolderStore({
    required this.treeUri,
    required this.folderDocumentId,
  });

  @override
  String get providerId => 'folder';

  Future<T> _invoke<T>(String method, Map<String, Object?> args) async {
    try {
      final result = await _channel.invokeMethod<T>(method, {
        'treeUri': treeUri,
        'folderId': folderDocumentId,
        ...args,
      });
      return result as T;
    } on PlatformException catch (error) {
      switch (error.code) {
        case 'permission_denied':
          throw const CloudFailure(
            CloudFailureKind.permissionDenied,
            'Folder access was revoked. Choose the folder again.',
          );
        case 'not_found':
          throw const CloudFailure(
            CloudFailureKind.notFound,
            'The selected folder or backup file is unavailable.',
          );
        default:
          throw CloudFailure(
            CloudFailureKind.network,
            error.message ??
                'The folder provider could not complete the operation.',
          );
      }
    } on MissingPluginException {
      throw const CloudFailure(
        CloudFailureKind.server,
        'Folder access is not available on this platform.',
      );
    }
  }

  @override
  Future<void> ensureBackupFolder() async {
    // listFolder performs the actual availability check. This call also
    // verifies the managed folder was not removed.
    await _invoke<List<dynamic>>('listFiles', const {});
  }

  @override
  Future<List<RemoteEntry>> listFolder() async {
    final raw = await _invoke<List<dynamic>>('listFiles', const {});
    final result = <RemoteEntry>[];
    for (final value in raw) {
      final item = Map<String, dynamic>.from(value as Map);
      final id = item['id'];
      final name = item['name'];
      if (id is! String || name is! String) continue;
      final modified = item['modifiedAt'] as num?;
      result.add(
        RemoteEntry(
          id: id,
          name: name,
          size: (item['size'] as num?)?.toInt(),
          modifiedAt: modified == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(
                  modified.toInt(),
                  isUtc: true,
                ),
        ),
      );
    }
    return result;
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  }) async {
    final bytes = await source.readAsBytes();
    final result = await _invoke<Map<dynamic, dynamic>>('writeFile', {
      'name': name,
      'bytes': bytes,
    });
    final item = Map<String, dynamic>.from(result);
    return RemoteEntry(
      id: '${item['id']}',
      name: item['name'] as String? ?? name,
      size: (item['size'] as num?)?.toInt() ?? bytes.length,
    );
  }

  @override
  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  }) async {
    final bytes = await _invoke<Uint8List>('readFile', {'fileId': entry.id});
    await destination.parent.create(recursive: true);
    await destination.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<Uint8List> downloadBytes(
    RemoteEntry entry, {
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    final bytes = await _invoke<Uint8List>('readFile', {'fileId': entry.id});
    if (bytes.length > maxBytes) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'The folder provider returned an unexpectedly large metadata file.',
      );
    }
    return bytes;
  }

  @override
  Future<void> deleteFile(RemoteEntry entry) async {
    await _invoke<dynamic>('deleteFile', {'fileId': entry.id});
  }
}
