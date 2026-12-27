import 'dart:io';
import 'dart:typed_data';

enum CloudFailureKind {
  authRequired,
  permissionDenied,
  quotaExceeded,
  rateLimited,
  notFound,
  network,
  server,
  conflict,
  invalidResponse,
}

class CloudFailure implements Exception {
  final CloudFailureKind kind;
  final String message;
  final Duration? retryAfter;

  const CloudFailure(
    this.kind,
    this.message, {
    this.retryAfter,
  });

  bool get isRetryable =>
      kind == CloudFailureKind.network ||
      kind == CloudFailureKind.server ||
      kind == CloudFailureKind.rateLimited;

  @override
  String toString() => 'CloudFailure(${kind.name}): $message';
}

class RemoteEntry {
  final String id;
  final String name;
  final int? size;
  final DateTime? modifiedAt;

  const RemoteEntry({
    required this.id,
    required this.name,
    this.size,
    this.modifiedAt,
  });
}

/// Minimal provider storage contract. OAuth, folder IDs, pagination, upload
/// sessions and provider JSON stay inside implementations; snapshot names,
/// integrity, commit markers and retention belong to CloudMirrorEngine.
abstract interface class CloudBackupStore {
  String get providerId;

  Future<void> ensureBackupFolder();

  Future<List<RemoteEntry>> listFolder();

  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  });

  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  });

  Future<Uint8List> downloadBytes(
    RemoteEntry entry, {
    int maxBytes = 2 * 1024 * 1024,
  });

  Future<void> deleteFile(RemoteEntry entry);
}
