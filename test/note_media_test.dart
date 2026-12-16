import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import 'package:dnd/classes/note_media_store.dart';

List<int> _samplePng({int width = 20, int height = 10, bool alpha = false}) {
  final image = img.Image(
    width: width,
    height: height,
    numChannels: alpha ? 4 : 3,
  );
  img.fill(image, color: img.ColorRgb8(120, 80, 40));
  if (alpha) {
    image.setPixelRgba(0, 0, 0, 0, 0, 0);
  }
  return img.encodePng(image);
}

void main() {
  test('processes large photo to JPEG with max long edge 2560', () {
    final source = img.Image(width: 3200, height: 1600, numChannels: 3);
    img.fill(source, color: img.ColorRgb8(10, 120, 200));
    final bytes = img.encodeJpg(source, quality: 95);
    final processed = processNoteImageSync(bytes);
    expect(processed.extension, 'jpg');
    expect(processed.mimeType, 'image/jpeg');
    expect(processed.width, 2560);
    expect(processed.height, 1280);
    expect(processed.sha256, hasLength(64));
    expect(processed.storageKey, '${processed.sha256}.jpg');
    expect(processed.bytes.length, lessThan(bytes.length));
  });

  test('preserves transparency as PNG for alpha input', () {
    final processed = processNoteImageSync(_samplePng(alpha: true));
    expect(processed.extension, 'png');
    expect(processed.mimeType, 'image/png');
    final decoded = img.decodePng(processed.bytes);
    expect(decoded, isNotNull);
    expect(decoded!.hasAlpha, isTrue);
  });

  test('rejects empty, corrupt and unsupported input', () {
    expect(
      () => processNoteImageSync(const []),
      throwsA(isA<NoteImageFormatException>()),
    );
    expect(
      () => processNoteImageSync([1, 2, 3, 4, 5]),
      throwsA(isA<NoteImageFormatException>()),
    );
  });

  test(
    'media store writes content-addressed files atomically and dedupes',
    () async {
      final dir = await Directory.systemTemp.createTemp('dnd_note_media_test');
      addTearDown(() => dir.delete(recursive: true));
      final store = NoteMediaStore(rootOverride: dir.path);
      final bytes = _samplePng();
      final sha = 'a' * 64;
      final key1 = await store.writeBytes(
        bytes: bytes,
        extension: 'png',
        sha256: sha,
      );
      expect(key1, '$sha.png');
      final file = await store.resolveFile(key1);
      expect(file, isNotNull);
      expect(await file!.readAsBytes(), bytes);

      // Writing same content again keeps one file.
      final key2 = await store.writeBytes(
        bytes: bytes,
        extension: 'png',
        sha256: sha,
      );
      expect(key2, key1);
      expect((await store.directory()).listSync().length, 1);

      expect(store.isSafeStorageKey('../evil.png'), isFalse);
      expect(store.isSafeStorageKey('${'a' * 64}.png'), isTrue);
      expect(store.validateStoredBytes(bytes, key1), isTrue);
      expect(store.validateStoredBytes([1, 2, 3], key1), isFalse);

      await store.writeBytes(
        bytes: _samplePng(width: 5, height: 5),
        extension: 'png',
        sha256: 'b' * 64,
      );
      expect(await store.listKeys(), hasLength(2));
      final removed = await store.sweep({key1});
      expect(removed, 1);
      expect(await store.listKeys(), [key1]);
    },
  );

  test('processed image is identical on repeated runs', () {
    final a = processNoteImageSync(_samplePng());
    final b = processNoteImageSync(_samplePng());
    expect(a.sha256, b.sha256);
    expect(a.bytes, b.bytes);
    expect(p.extension(a.storageKey), '.jpg');
  });
}
