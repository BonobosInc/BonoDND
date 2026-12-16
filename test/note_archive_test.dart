import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_archive.dart';
import 'package:dnd/classes/profile_manager.dart';

ProcessedNoteImage _photo(int r, int g, int b, {int w = 30, int h = 20}) {
  final image = img.Image(width: w, height: h, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(r, g, b));
  return processNoteImageSync(img.encodePng(image));
}

class _FailingMediaStore extends NoteMediaStore {
  _FailingMediaStore({required super.rootOverride});

  @override
  Future<String> writeBytes({
    required List<int> bytes,
    required String extension,
    required String sha256,
  }) {
    throw StateError('Simulated disk failure');
  }
}

Future<ProfileManager> _newManager(
  Directory dir, {
  NoteMediaStore? store,
}) async {
  final manager = ProfileManager(
    databasePathOverride: p.join(dir.path, 'characters.db'),
    mediaStore:
        store ?? NoteMediaStore(rootOverride: p.join(dir.path, 'note_media')),
  );
  await manager.initialize();
  return manager;
}

Future<ProfileManager> _newManagerWithHero(
  Directory dir, {
  NoteMediaStore? store,
}) async {
  final manager = await _newManager(dir, store: store);
  await manager.createProfile('Hero');
  final profile = manager.profiles.firstWhere((p) => p.name == 'Hero');
  await manager.selectProfile(profile);
  return manager;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'exports self-contained archive and imports all note media intact',
    () async {
      final dir = await Directory.systemTemp.createTemp('dnd_archive_source');
      final targetDir = await Directory.systemTemp.createTemp(
        'dnd_archive_target',
      );
      final source = await _newManagerWithHero(dir);
      try {
        final legacyId = await source.addNote(
          title: 'Legacy Note',
          content: 'Plain text only',
          category: NoteCategories.general,
        );
        expect(legacyId, greaterThan(0));

        final mixedId = await source.saveNoteDocument(
          title: 'Mixed Note',
          content: 'Intro\n\nOutro',
          category: NoteCategories.session,
          pinned: true,
          blocks: const [
            NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'Intro'),
          ],
        );
        final image = _photo(10, 120, 200);
        final image2 = _photo(200, 40, 50);
        final imageAtt = await source.addImageAttachment(
          noteId: mixedId,
          image: image,
          fileName: 'map.png',
        );
        final imageAtt2 = await source.addImageAttachment(
          noteId: mixedId,
          image: image2,
          fileName: 'npc.png',
        );
        final drawing = NoteDrawingDocument(
          canvasWidth: 1200,
          canvasHeight: 900,
          strokes: const [
            NoteStroke(
              width: 0.008,
              color: 0xFF3B6FB6,
              points: [NoteDrawingPoint(100, 100), NoteDrawingPoint(400, 450)],
            ),
            NoteStroke(
              width: 0.012,
              color: 0xFF201A15,
              erase: true,
              points: [NoteDrawingPoint(200, 200)],
            ),
          ],
        );
        final drawingAtt = await source.saveDrawingAttachment(
          noteId: mixedId,
          document: drawing,
        );
        await source.saveNoteDocument(
          noteId: mixedId,
          title: 'Mixed Note',
          content: 'Intro\n\nOutro',
          category: NoteCategories.session,
          pinned: true,
          blocks: [
            const NoteBlock(
              position: 0,
              kind: NoteBlockKind.text,
              text: 'Intro',
            ),
            NoteBlock(
              position: 1,
              kind: NoteBlockKind.image,
              attachmentId: imageAtt.id,
              widthFactor: 0.5,
            ),
            NoteBlock(
              position: 2,
              kind: NoteBlockKind.drawing,
              attachmentId: drawingAtt.id,
            ),
            const NoteBlock(
              position: 3,
              kind: NoteBlockKind.text,
              text: 'Outro',
            ),
            NoteBlock(
              position: 4,
              kind: NoteBlockKind.image,
              attachmentId: imageAtt2.id,
              widthFactor: 0.75,
            ),
          ],
        );

        final mediaOnlyId = await source.saveNoteDocument(
          title: 'Map Board',
          content: '',
          category: NoteCategories.location,
          blocks: const [],
        );
        final mediaImage = _photo(20, 20, 20);
        final mediaAtt = await source.addImageAttachment(
          noteId: mediaOnlyId,
          image: mediaImage,
        );
        await source.saveNoteDocument(
          noteId: mediaOnlyId,
          title: 'Map Board',
          content: '',
          category: NoteCategories.location,
          blocks: [
            NoteBlock(
              position: 0,
              kind: NoteBlockKind.image,
              attachmentId: mediaAtt.id,
            ),
          ],
        );

        final profile = source.profiles.firstWhere((p) => p.name == 'Hero');
        final bytes = await source.exportProfileArchive(profile);
        final archiveFile = File(p.join(dir.path, 'hero.bdnd.zip'));
        await archiveFile.writeAsBytes(bytes, flush: true);

        final archive = ZipDecoder().decodeBytes(bytes, verify: true);
        final names = archive.files.map((f) => f.name).toSet();
        expect(names, contains('profile.xml'));
        expect(names.where((n) => n.startsWith('media/')), hasLength(3));
        final xmlString = utf8.decode(
          archive.files.firstWhere((f) => f.name == 'profile.xml').content,
        );
        expect(xmlString, contains('<note format="2">'));
        expect(xmlString, contains('<blocks>'));
        expect(xmlString, contains('<attachment'));
        expect(xmlString, contains('width="0.5"'));
        expect(xmlString, contains('<drawing format="1">'));
        expect(xmlString, contains('Plain text only'));

        await source.closeDB();

        final target = await _newManager(targetDir);
        await target.createProfileFromXmlFile(archiveFile);
        final imported = target.profiles.firstWhere((p) => p.name == 'Hero');
        await target.selectProfile(imported);
        final notes = await target.getNotes();
        expect(notes, hasLength(3));
        final legacy = notes.firstWhere((n) => n.title == 'Legacy Note');
        final legacyDoc = await target.loadNoteDocument(legacy);
        expect(legacyDoc.blocks.single.text, 'Plain text only');
        expect(legacyDoc.attachments, isEmpty);

        final mixed = notes.firstWhere((n) => n.title == 'Mixed Note');
        expect(mixed.pinned, isTrue);
        expect(mixed.category, NoteCategories.session);
        expect(mixed.imageCount, 2);
        expect(mixed.drawingCount, 1);
        final doc = await target.loadNoteDocument(mixed);
        expect(doc.blocks.map((b) => b.kind).toList(), [
          NoteBlockKind.text,
          NoteBlockKind.image,
          NoteBlockKind.drawing,
          NoteBlockKind.text,
          NoteBlockKind.image,
        ]);
        expect(doc.blocks[0].text, 'Intro');
        expect(doc.blocks[3].text, 'Outro');
        expect(doc.blocks[1].widthFactor, 0.5);
        expect(doc.blocks[4].widthFactor, 0.75);
        final importedImage = doc.attachments[doc.blocks[1].attachmentId]!;
        expect(importedImage.width, image.width);
        expect(importedImage.height, image.height);
        expect(importedImage.sha256, image.sha256);
        expect(File(importedImage.localPath!).readAsBytesSync(), image.bytes);
        expect(importedImage.fileName, 'map.png');
        final importedDrawing = doc.attachments[doc.blocks[2].attachmentId]!;
        expect(importedDrawing.drawing!.strokes, hasLength(2));
        expect(importedDrawing.drawing!.strokes[0].color, 0xFF3B6FB6);
        expect(importedDrawing.drawing!.strokes[1].erase, isTrue);
        expect(importedDrawing.drawing!.canvasWidth, 1200);

        final mediaNote = notes.firstWhere((n) => n.title == 'Map Board');
        expect(mediaNote.content, '');
        expect(mediaNote.imageCount, 1);
        final mediaDoc = await target.loadNoteDocument(mediaNote);
        expect(mediaDoc.blocks.single.kind, NoteBlockKind.image);

        // Deduplicated media files are materialized once in the target store.
        final mediaDir = Directory(p.join(targetDir.path, 'note_media'));
        expect(mediaDir.listSync().whereType<File>(), hasLength(3));

        await target.closeDB();
      } finally {
        for (final d in [dir, targetDir]) {
          if (await d.exists()) await d.delete(recursive: true);
        }
      }
    },
  );

  test('imports legacy XML notes without media', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_archive_legacy');
    final targetDir = await Directory.systemTemp.createTemp(
      'dnd_archive_legacy_target',
    );
    final source = await _newManagerWithHero(dir);
    final manager = await _newManager(targetDir);
    try {
      await source.addNote(
        title: 'Old Notes',
        content: 'Line one\nLine two',
        category: NoteCategories.general,
        pinned: true,
        createdAt: DateTime.utc(2025, 1, 2, 3, 4, 5),
        updatedAt: DateTime.utc(2025, 1, 2, 4, 5, 6),
      );
      final xmlString = await source.exportFeatsToXml(
        source.profiles.firstWhere((p) => p.name == 'Hero'),
      );
      expect(xmlString, contains('<characterNotes>'));
      final file = File(p.join(dir.path, 'legacy.xml'));
      await file.writeAsString(xmlString);

      await manager.createProfileFromXmlFile(file);
      final imported = manager.profiles.firstWhere((p) => p.name == 'Hero');
      await manager.selectProfile(imported);
      final note = (await manager.getNotes()).single;
      expect(note.title, 'Old Notes');
      expect(note.content, 'Line one\nLine two');
      expect(note.pinned, isTrue);
      final doc = await manager.loadNoteDocument(note);
      expect(doc.blocks.single.text, 'Line one\nLine two');
      expect(doc.mediaCountForTest, 0);
    } finally {
      await source.closeDB();
      await manager.closeDB();
      for (final d in [dir, targetDir]) {
        if (await d.exists()) await d.delete(recursive: true);
      }
    }
  });

  test('rejects tampered media checksum without creating a profile', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_archive_tamper');
    final targetDir = await Directory.systemTemp.createTemp(
      'dnd_archive_tamper_target',
    );
    final source = await _newManagerWithHero(dir);
    try {
      final noteId = await source.saveNoteDocument(
        title: 'Note',
        content: '',
        blocks: const [],
      );
      final att = await source.addImageAttachment(
        noteId: noteId,
        image: _photo(1, 2, 3),
      );
      await source.saveNoteDocument(
        noteId: noteId,
        title: 'Note',
        content: '',
        blocks: [
          NoteBlock(
            position: 0,
            kind: NoteBlockKind.image,
            attachmentId: att.id,
          ),
        ],
      );
      final profile = source.profiles.firstWhere((p) => p.name == 'Hero');
      final bytes = await source.exportProfileArchive(profile);
      final archive = ZipDecoder().decodeBytes(bytes);
      final tampered = Archive();
      for (final file in archive.files) {
        if (file.name.startsWith('media/')) {
          final content = List<int>.from(file.content);
          content[content.length - 1] ^= 0xFF;
          tampered.addFile(ArchiveFile.bytes(file.name, content));
        } else {
          tampered.addFile(ArchiveFile.bytes(file.name, file.content));
        }
      }
      final badFile = File(p.join(dir.path, 'tampered.bdnd.zip'));
      await badFile.writeAsBytes(ZipEncoder().encode(tampered), flush: true);

      final target = await _newManager(targetDir);
      final before = target.profiles.length;
      await expectLater(
        target.createProfileFromXmlFile(badFile),
        throwsA(isA<ProfileArchiveFormatException>()),
      );
      expect(target.profiles.length, before);
      final mediaDir = Directory(p.join(targetDir.path, 'note_media'));
      expect(mediaDir.existsSync() ? mediaDir.listSync() : const [], isEmpty);
      await target.closeDB();
    } finally {
      await source.closeDB();
      for (final d in [dir, targetDir]) {
        if (await d.exists()) await d.delete(recursive: true);
      }
    }
  });

  test('rejects missing media, unsafe paths and invalid drawings', () async {
    final mediaStore = NoteMediaStore(rootOverride: 'unused');
    final xml =
        '''<character>
  <characterNotes>
    <note format="2">
      <title>Bad</title>
      <content></content>
      <blocks>
        <block type="image" attachment="a1"/>
      </blocks>
      <attachments>
        <attachment id="a1" kind="image" width="1" height="1" size="1" file="media/${'a' * 64}.png"/>
      </attachments>
    </note>
  </characterNotes>
</character>''';
    expect(
      () => parseNoteDocumentsFromXml(xml, mediaStore: mediaStore),
      throwsA(isA<ProfileArchiveFormatException>()),
    );

    final badZip = <String, List<int>>{};
    final archive = Archive();
    archive.addFile(ArchiveFile.string('../evil.txt', 'x'));
    archive.addFile(ArchiveFile.string('profile.xml', '<character/>'));
    badZip['x'] = ZipEncoder().encode(archive);
    expect(
      () => parseProfileArchiveBytes(badZip['x']!, mediaStore: mediaStore),
      throwsA(isA<ProfileArchiveFormatException>()),
    );

    final duplicateIdsXml = '''<character>
  <characterNotes>
    <note format="2">
      <title>Bad</title>
      <blocks><block type="drawing" attachment="a1"/></blocks>
      <attachments>
        <attachment id="a1" kind="drawing"><drawing format="1">{"v":1,"w":100,"h":100,"strokes":[]}</drawing></attachment>
        <attachment id="a1" kind="drawing"><drawing format="1">{"v":1,"w":100,"h":100,"strokes":[]}</drawing></attachment>
      </attachments>
    </note>
  </characterNotes>
</character>''';
    expect(
      () => parseNoteDocumentsFromXml(duplicateIdsXml, mediaStore: mediaStore),
      throwsA(isA<ProfileArchiveFormatException>()),
    );

    final badDrawingXml = duplicateIdsXml
        .replaceFirst(
          RegExp(r'<attachment id="a1" kind="drawing">[\s\S]*?</attachment>'),
          '<attachment id="a1" kind="drawing"><drawing format="1">{"v":999,"w":100,"h":100,"strokes":[]}</drawing></attachment>',
        )
        .replaceFirst(
          RegExp(
            r'<attachment id="a1" kind="drawing">[\s\S]*?</attachment>\s*$',
          ),
          '',
        );
    // Directly exercise bad drawing schema without relying on regex trimming.
    final simpleBadDrawing =
        '''<character><characterNotes><note format="2"><title>Bad</title>
      <blocks><block type="drawing" attachment="a1"/></blocks>
      <attachments><attachment id="a1" kind="drawing"><drawing format="1">{"v":999,"w":100,"h":100,"strokes":[]}</drawing></attachment></attachments>
    </note></characterNotes></character>''';
    expect(simpleBadDrawing, isNot(badDrawingXml));
    expect(
      () => parseNoteDocumentsFromXml(simpleBadDrawing, mediaStore: mediaStore),
      throwsA(isA<ProfileArchiveFormatException>()),
    );
  });

  test(
    'round-trips image annotations and rejects invalid annotations',
    () async {
      final dir = await Directory.systemTemp.createTemp('dnd_archive_annot');
      final targetDir = await Directory.systemTemp.createTemp(
        'dnd_archive_annot_target',
      );
      final source = await _newManagerWithHero(dir);
      try {
        final noteId = await source.saveNoteDocument(
          title: 'Annotated Map',
          content: '',
          blocks: const [],
        );
        final image = _photo(30, 80, 160);
        final attachment = await source.addImageAttachment(
          noteId: noteId,
          image: image,
          fileName: 'map.png',
        );
        await source.saveNoteDocument(
          noteId: noteId,
          title: 'Annotated Map',
          content: '',
          blocks: [
            NoteBlock(
              position: 0,
              kind: NoteBlockKind.image,
              attachmentId: attachment.id,
            ),
          ],
        );
        const annotation = NoteDrawingDocument(
          canvasWidth: 30,
          canvasHeight: 20,
          strokes: [
            NoteStroke(
              width: 0.02,
              color: 0xFFF7F1E3,
              points: [NoteDrawingPoint(2, 3), NoteDrawingPoint(25, 17)],
            ),
          ],
        );
        await source.saveImageAnnotation(
          noteId: noteId,
          attachmentId: attachment.id!,
          document: annotation,
        );
        final profile = source.profiles.firstWhere((p) => p.name == 'Hero');
        final bytes = await source.exportProfileArchive(profile);
        final archiveFile = File(p.join(dir.path, 'hero.bdnd.zip'));
        await archiveFile.writeAsBytes(bytes, flush: true);
        final archive = ZipDecoder().decodeBytes(bytes, verify: true);
        final xml = utf8.decode(
          archive.files.firstWhere((f) => f.name == 'profile.xml').content,
        );
        expect(
          RegExp(r'<attachment[^>]*kind="image"[^>]*>\s*<drawing')
              .hasMatch(xml),
          isTrue,
        );
        await source.closeDB();

        final target = await _newManager(targetDir);
        await target.createProfileFromXmlFile(archiveFile);
        final imported = target.profiles.firstWhere((p) => p.name == 'Hero');
        await target.selectProfile(imported);
        final note = (await target.getNotes()).single;
        final doc = await target.loadNoteDocument(note);
        final importedAttachment = doc.attachments.values.single;
        expect(importedAttachment.hasAnnotation, isTrue);
        expect(importedAttachment.drawing!.strokes, hasLength(1));
        expect(importedAttachment.drawing!.strokes.single.color, 0xFFF7F1E3);
        expect(importedAttachment.drawing!.canvasWidth, 30);
        await target.closeDB();

        final mediaStore = NoteMediaStore(
          rootOverride: p.join(targetDir.path, 'unused'),
        );
        expect(
          () => parseNoteDocumentsFromXml(
            xml.replaceFirst('"v":1', '"v":99'),
            mediaStore: mediaStore,
          ),
          throwsA(isA<ProfileArchiveFormatException>()),
        );
      } finally {
        await source.closeDB();
        for (final d in [dir, targetDir]) {
          if (await d.exists()) await d.delete(recursive: true);
        }
      }
    },
  );

  test('rolls back profile and staged media when DB import fails', () async {
    final dir = await Directory.systemTemp.createTemp('dnd_archive_fail');
    final targetDir = await Directory.systemTemp.createTemp(
      'dnd_archive_fail_target',
    );
    final source = await _newManagerWithHero(dir);
    try {
      final noteId = await source.saveNoteDocument(
        title: 'Note',
        content: '',
        blocks: const [],
      );
      final att = await source.addImageAttachment(
        noteId: noteId,
        image: _photo(50, 90, 150),
      );
      await source.saveNoteDocument(
        noteId: noteId,
        title: 'Note',
        content: '',
        blocks: [
          NoteBlock(
            position: 0,
            kind: NoteBlockKind.image,
            attachmentId: att.id,
          ),
        ],
      );
      final archiveFile = File(p.join(dir.path, 'hero.bdnd.zip'));
      await archiveFile.writeAsBytes(
        await source.exportProfileArchive(
          source.profiles.firstWhere((p) => p.name == 'Hero'),
        ),
        flush: true,
      );
      await source.closeDB();

      final failingStore = _FailingMediaStore(
        rootOverride: p.join(targetDir.path, 'note_media'),
      );
      final target = await _newManager(targetDir, store: failingStore);
      final before = target.profiles.map((p) => p.name).toList();
      await expectLater(
        target.createProfileFromXmlFile(archiveFile),
        throwsA(anything),
      );
      expect(target.profiles.map((p) => p.name).toList(), before);
      final db = await openDatabase(p.join(targetDir.path, 'characters.db'));
      expect(await db.query('notes'), isEmpty);
      expect(await db.query('note_attachments'), isEmpty);
      await db.close();
      await target.closeDB();
    } finally {
      await source.closeDB();
      for (final d in [dir, targetDir]) {
        if (await d.exists()) await d.delete(recursive: true);
      }
    }
  });
}

extension on NoteDocument {
  int get mediaCountForTest =>
      blocks.where((b) => b.kind != NoteBlockKind.text).length;
}
