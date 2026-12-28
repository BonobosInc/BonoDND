import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:dnd/data/snapshot_media_guard.dart';

const int noteImageMaxLongEdge = 2560;
const int noteImageJpegQuality = 85;

class NoteImageFormatException implements Exception {
  final String message;

  const NoteImageFormatException(this.message);

  @override
  String toString() => message;
}

class ProcessedNoteImage {
  final Uint8List bytes;
  final String extension; // jpg | png
  final String mimeType;
  final int width;
  final int height;
  final String sha256;

  const ProcessedNoteImage({
    required this.bytes,
    required this.extension,
    required this.mimeType,
    required this.width,
    required this.height,
    required this.sha256,
  });

  String get storageKey => '$sha256.$extension';
}

ProcessedNoteImage processNoteImageSync(List<int> inputBytes) {
  if (inputBytes.isEmpty) {
    throw const NoteImageFormatException('Empty image file');
  }
  final Uint8List raw = inputBytes is Uint8List
      ? inputBytes
      : Uint8List.fromList(inputBytes);
  img.Image? decoded;
  try {
    decoded = img.decodeImage(raw);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null) {
    throw const NoteImageFormatException('Unsupported or corrupted image');
  }
  if (decoded.width <= 0 || decoded.height <= 0) {
    throw const NoteImageFormatException('Invalid image dimensions');
  }
  var image = img.bakeOrientation(decoded);

  final longEdge = image.width > image.height ? image.width : image.height;
  if (longEdge > noteImageMaxLongEdge) {
    final scale = noteImageMaxLongEdge / longEdge;
    final targetWidth = (image.width * scale).round().clamp(
      1,
      noteImageMaxLongEdge,
    );
    final targetHeight = (image.height * scale).round().clamp(
      1,
      noteImageMaxLongEdge,
    );
    image = img.copyResize(
      image,
      width: targetWidth,
      height: targetHeight,
      interpolation: img.Interpolation.linear,
    );
  }

  final Uint8List encodedBytes;
  final String extension;
  final String mimeType;
  if (image.hasAlpha) {
    encodedBytes = img.encodePng(image, level: 6);
    extension = 'png';
    mimeType = 'image/png';
  } else {
    final rgb = image.numChannels == 3 ? image : image.convert(numChannels: 3);
    encodedBytes = img.encodeJpg(rgb, quality: noteImageJpegQuality);
    extension = 'jpg';
    mimeType = 'image/jpeg';
  }
  final digest = crypto.sha256.convert(encodedBytes).toString();
  return ProcessedNoteImage(
    bytes: encodedBytes,
    extension: extension,
    mimeType: mimeType,
    width: image.width,
    height: image.height,
    sha256: digest,
  );
}

/// Processes image bytes in a background isolate so large decodes never block
/// the UI thread.
Future<ProcessedNoteImage> processNoteImage(List<int> inputBytes) {
  return Isolate.run(() => processNoteImageSync(inputBytes));
}

/// Content-addressed image file store. Files are written atomically under
/// `<root>/<sha256>.<ext>` and referenced from SQLite by [storageKey].
class NoteMediaStore {
  final String? rootOverride;
  Directory? _cachedRoot;

  NoteMediaStore({this.rootOverride});

  static final RegExp _safeKeyPattern = RegExp(
    r'^[a-f0-9]{64}\.(jpg|png|webp)$',
  );

  bool isSafeStorageKey(String key) => _safeKeyPattern.hasMatch(key);

  Future<Directory> directory() async {
    if (_cachedRoot != null) return _cachedRoot!;
    final base = rootOverride != null
        ? Directory(rootOverride!)
        : Directory(
            p.join((await getApplicationSupportDirectory()).path, 'note_media'),
          );
    if (!await base.exists()) {
      await base.create(recursive: true);
    }
    _cachedRoot = base;
    return base;
  }

  Future<File> fileForStorageKey(String storageKey) async {
    if (!isSafeStorageKey(storageKey)) {
      throw ArgumentError.value(storageKey, 'storageKey', 'Unsafe media key');
    }
    final dir = await directory();
    return File(p.join(dir.path, storageKey));
  }

  Future<String> writeBytes({
    required List<int> bytes,
    required String extension,
    required String sha256,
  }) async {
    final key = '$sha256.$extension';
    if (!isSafeStorageKey(key)) {
      throw ArgumentError.value(key, 'key', 'Unsafe media key');
    }
    final dir = await directory();
    final target = File(p.join(dir.path, key));
    if (await target.exists() && await target.length() == bytes.length) {
      return key;
    }
    final temp = File(
      p.join(dir.path, '.$key.${DateTime.now().microsecondsSinceEpoch}.tmp'),
    );
    try {
      await temp.writeAsBytes(bytes, flush: true);
      if (await target.exists()) {
        // Another attachment already materialized this content hash.
        await temp.delete();
      } else {
        await temp.rename(target.path);
      }
      return key;
    } catch (_) {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
      rethrow;
    }
  }

  Future<File?> resolveFile(String storageKey) async {
    if (!isSafeStorageKey(storageKey)) return null;
    final file = await fileForStorageKey(storageKey);
    return await file.exists() ? file : null;
  }

  Future<void> deleteKey(String storageKey) async {
    if (!isSafeStorageKey(storageKey)) return;
    if (SnapshotMediaGuard.isPinned(storageKey)) return;
    try {
      final file = await fileForStorageKey(storageKey);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<List<String>> listKeys() async {
    final dir = await directory();
    final keys = <String>[];
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (isSafeStorageKey(name)) keys.add(name);
    }
    return keys;
  }

  /// Removes media files that are not referenced by any attachment row.
  Future<int> sweep(Set<String> referencedKeys) async {
    var removed = 0;
    for (final key in await listKeys()) {
      if (referencedKeys.contains(key)) continue;
      await deleteKey(key);
      removed += 1;
    }
    return removed;
  }

  /// Validates the provided bytes against the expected storage extension
  /// without re-encoding; used by archive import validation.
  bool validateStoredBytes(List<int> bytes, String storageKey) {
    if (!isSafeStorageKey(storageKey)) return false;
    final Uint8List raw = bytes is Uint8List
        ? bytes
        : Uint8List.fromList(bytes);
    final decoded = img.decodeImage(raw);
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) {
      return false;
    }
    return true;
  }
}
