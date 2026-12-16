import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_manager.dart';

ProcessedNoteImage _image({int shade = 80}) {
  final image = img.Image(width: 24, height: 16, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(shade, 120, 200));
  return processNoteImageSync(img.encodePng(image));
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Directory tempDir;
  late ProfileManager manager;
  late Directory mediaDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('dnd_note_db_test');
    mediaDir = Directory(p.join(tempDir.path, 'note_media'));
    manager = ProfileManager(
      databasePathOverride: p.join(tempDir.path, 'characters.db'),
      mediaStore: NoteMediaStore(rootOverride: mediaDir.path),
    );
    await manager.initialize();
    await manager.createProfile('Hero');
    final profile = manager.profiles.firstWhere((p) => p.name == 'Hero');
    await manager.selectProfile(profile);
  });

  tearDown(() async {
    try {
      await manager.closeDB();
    } catch (_) {}
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('legacy plain-text notes load as a single text block', () async {
    final id = await manager.addNote(
      title: 'Old Note',
      content: 'Line one\nLine two',
      category: NoteCategories.session,
    );
    final note = (await manager.getNotes()).single;
    final doc = await manager.loadNoteDocument(note);
    expect(doc.blocks, hasLength(1));
    expect(doc.blocks.single.kind, NoteBlockKind.text);
    expect(doc.blocks.single.text, 'Line one\nLine two');
    expect(doc.attachments, isEmpty);
    expect(note.id, id);
  });

  test(
    'saves ordered text/image/drawing blocks and round-trips metadata',
    () async {
      final noteId = await manager.saveNoteDocument(
        title: 'Session 1',
        content: 'Intro',
        category: NoteCategories.session,
        pinned: true,
        blocks: const [
          NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'Intro'),
        ],
      );
      final image = _image();
      final imageAttachment = await manager.addImageAttachment(
        noteId: noteId,
        image: image,
        fileName: 'map.png',
      );
      expect(imageAttachment.id, isNotNull);
      expect(imageAttachment.localPath, isNotNull);
      expect(File(imageAttachment.localPath!).existsSync(), isTrue);

      final drawingDoc = NoteDrawingDocument(
        canvasWidth: 1200,
        canvasHeight: 800,
        strokes: const [
          NoteStroke(
            width: 0.01,
            color: 0xFF201A15,
            points: [NoteDrawingPoint(100, 100), NoteDrawingPoint(200, 200)],
          ),
        ],
      );
      final drawingAttachment = await manager.saveDrawingAttachment(
        noteId: noteId,
        document: drawingDoc,
      );
      expect(drawingAttachment.id, isNotNull);

      await manager.saveNoteDocument(
        noteId: noteId,
        title: 'Session 1',
        content: 'Intro\n\nOutro',
        category: NoteCategories.session,
        pinned: true,
        blocks: [
          const NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'Intro'),
          NoteBlock(
            position: 1,
            kind: NoteBlockKind.image,
            attachmentId: imageAttachment.id,
            widthFactor: 0.75,
          ),
          NoteBlock(
            position: 2,
            kind: NoteBlockKind.drawing,
            attachmentId: drawingAttachment.id,
          ),
          const NoteBlock(position: 3, kind: NoteBlockKind.text, text: 'Outro'),
        ],
      );

      final notes = await manager.getNotes();
      expect(notes.single.imageCount, 1);
      expect(notes.single.drawingCount, 1);
      final doc = await manager.loadNoteDocument(notes.single);
      expect(doc.blocks.map((b) => b.kind).toList(), [
        NoteBlockKind.text,
        NoteBlockKind.image,
        NoteBlockKind.drawing,
        NoteBlockKind.text,
      ]);
      expect(doc.blocks[0].text, 'Intro');
      expect(doc.blocks[3].text, 'Outro');
      expect(doc.blocks[1].widthFactor, 0.75);
      final loadedImage = doc.attachments[imageAttachment.id]!;
      expect(loadedImage.width, image.width);
      expect(loadedImage.height, image.height);
      expect(loadedImage.sha256, image.sha256);
      expect(loadedImage.storageKey, image.storageKey);
      expect(File(loadedImage.localPath!).existsSync(), isTrue);
      final loadedDrawing = doc.attachments[drawingAttachment.id]!;
      expect(loadedDrawing.drawing!.strokes.single.points, hasLength(2));
      expect(loadedDrawing.drawing!.canvasWidth, 1200);

      // Update drawing in place.
      final updatedDoc = drawingDoc.copyWith(
        strokes: const [
          NoteStroke(
            width: 0.02,
            color: 0xFFB33A3A,
            points: [NoteDrawingPoint(50, 60)],
          ),
        ],
      );
      final updated = await manager.saveDrawingAttachment(
        noteId: noteId,
        attachmentId: drawingAttachment.id,
        document: updatedDoc,
      );
      expect(updated.id, drawingAttachment.id);
      final reloaded = await manager.loadNoteDocument(
        (await manager.getNotes()).single,
      );
      expect(
        reloaded
            .attachments[drawingAttachment.id]!
            .drawing!
            .strokes
            .single
            .color,
        0xFFB33A3A,
      );
    },
  );

  test(
    'identical images reuse one file and cleanup respects references',
    () async {
      final note1 = await manager.saveNoteDocument(
        title: 'One',
        content: '',
        blocks: const [],
      );
      final note2 = await manager.saveNoteDocument(
        title: 'Two',
        content: '',
        blocks: const [],
      );
      final image = _image();
      final att1 = await manager.addImageAttachment(
        noteId: note1,
        image: image,
      );
      final att2 = await manager.addImageAttachment(
        noteId: note2,
        image: image,
      );
      expect(att1.storageKey, att2.storageKey);
      expect(mediaDir.listSync().whereType<File>(), hasLength(1));

      await manager.saveNoteDocument(
        noteId: note1,
        title: 'One',
        content: '',
        blocks: [
          NoteBlock(
            position: 0,
            kind: NoteBlockKind.image,
            attachmentId: att1.id,
          ),
        ],
      );
      await manager.saveNoteDocument(
        noteId: note2,
        title: 'Two',
        content: '',
        blocks: [
          NoteBlock(
            position: 0,
            kind: NoteBlockKind.image,
            attachmentId: att2.id,
          ),
        ],
      );

      await manager.deleteNote(note1);
      expect(mediaDir.listSync().whereType<File>(), hasLength(1));
      await manager.deleteNote(note2);
      expect(mediaDir.listSync().whereType<File>(), isEmpty);
      final db = manager.currentDb!;
      expect(await db.query('note_blocks'), isEmpty);
      expect(await db.query('note_attachments'), isEmpty);
      expect(await db.query('note_drawings'), isEmpty);
    },
  );

  test('orphan cleanup removes unreferenced attachments and files', () async {
    final noteId = await manager.saveNoteDocument(
      title: 'Orphan note',
      content: 'text',
      blocks: const [
        NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'text'),
      ],
    );
    final image = _image();
    final att = await manager.addImageAttachment(noteId: noteId, image: image);
    expect(mediaDir.listSync().whereType<File>(), hasLength(1));

    await manager.cleanupNoteMedia();
    expect(await manager.currentDb!.query('note_attachments'), isEmpty);
    expect(mediaDir.listSync().whereType<File>(), isEmpty);

    // Also remove a stray file that is not referenced at all.
    await File(p.join(mediaDir.path, '${'f' * 64}.jpg'))
        .writeAsBytes([1, 2, 3]);
    await manager.cleanupNoteMedia();
    expect(mediaDir.listSync().whereType<File>(), isEmpty);
    expect(att.id, isNotNull);
  });

  test('deleteUnusedAttachment keeps referenced attachments and removes unreferenced ones', () async {
    final noteId = await manager.saveNoteDocument(
      title: 'Cleanup',
      content: '',
      blocks: const [],
    );
    final unreferenced = await manager.addImageAttachment(
      noteId: noteId,
      image: _image(shade: 10),
    );
    await manager.deleteUnusedAttachment(unreferenced.id!);
    expect(await manager.currentDb!.query('note_attachments'), isEmpty);
    expect(mediaDir.listSync().whereType<File>(), isEmpty);

    final att = await manager.addImageAttachment(
      noteId: noteId,
      image: _image(),
    );
    await manager.saveNoteDocument(
      noteId: noteId,
      title: 'Cleanup',
      content: '',
      blocks: [
        NoteBlock(position: 0, kind: NoteBlockKind.image, attachmentId: att.id),
      ],
    );
    await manager.deleteUnusedAttachment(att.id!);
    expect(await manager.currentDb!.query('note_attachments'), hasLength(1));

    await manager.saveNoteDocument(
      noteId: noteId,
      title: 'Cleanup',
      content: '',
      blocks: const [],
    );
    await manager.deleteUnusedAttachment(att.id!);
    expect(await manager.currentDb!.query('note_attachments'), isEmpty);
    expect(mediaDir.listSync().whereType<File>(), isEmpty);
  });

  test(
    'deleteProfile removes note media rows and unreferenced files',
    () async {
      final noteId = await manager.saveNoteDocument(
        title: 'Profile note',
        content: '',
        blocks: const [],
      );
      final att = await manager.addImageAttachment(
        noteId: noteId,
        image: _image(),
      );
      await manager.saveNoteDocument(
        noteId: noteId,
        title: 'Profile note',
        content: '',
        blocks: [
          NoteBlock(
            position: 0,
            kind: NoteBlockKind.image,
            attachmentId: att.id,
          ),
        ],
      );
      final profile = manager.profiles.firstWhere((p) => p.name == 'Hero');
      await manager.deleteProfile(profile);
      expect(mediaDir.listSync().whereType<File>(), isEmpty);
    },
  );

  test(
    'saves, updates and removes non-destructive image annotations',
    () async {
      final noteId = await manager.saveNoteDocument(
        title: 'Annotated Map',
        content: '',
        blocks: const [],
      );
      final attachment = await manager.addImageAttachment(
        noteId: noteId,
        image: _image(),
        fileName: 'map.png',
      );
      final imageBytes = File(attachment.localPath!).readAsBytesSync();
      await manager.saveNoteDocument(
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
        canvasWidth: 24,
        canvasHeight: 16,
        strokes: [
          NoteStroke(
            width: 0.02,
            color: 0xFFF7F1E3,
            points: [NoteDrawingPoint(4, 4), NoteDrawingPoint(18, 12)],
          ),
        ],
      );
      final saved = await manager.saveImageAnnotation(
        noteId: noteId,
        attachmentId: attachment.id!,
        document: annotation,
      );
      expect(saved.hasAnnotation, isTrue);
      expect(saved.kind, 'image');
      expect(saved.width, 24);

      var doc = await manager.loadNoteDocument(
        (await manager.getNotes()).single,
      );
      var loaded = doc.attachments[attachment.id]!;
      expect(loaded.hasAnnotation, isTrue);
      expect(loaded.drawing!.strokes.single.color, 0xFFF7F1E3);
      expect(File(loaded.localPath!).readAsBytesSync(), imageBytes);

      final cleared = await manager.saveImageAnnotation(
        noteId: noteId,
        attachmentId: attachment.id!,
        document: null,
      );
      expect(cleared.hasAnnotation, isFalse);
      doc = await manager.loadNoteDocument((await manager.getNotes()).single);
      loaded = doc.attachments[attachment.id]!;
      expect(loaded.drawing, isNull);
      expect(loaded.hasAnnotation, isFalse);

      await manager.saveImageAnnotation(
        noteId: noteId,
        attachmentId: attachment.id!,
        document: annotation,
      );
      await manager.saveNoteDocument(
        noteId: noteId,
        title: 'Annotated Map',
        content: '',
        blocks: const [
          NoteBlock(position: 0, kind: NoteBlockKind.text, text: ''),
        ],
      );
      await manager.deleteUnusedAttachment(attachment.id!);
      expect(
        () => manager.saveImageAnnotation(
          noteId: noteId,
          attachmentId: attachment.id!,
          document: annotation,
        ),
        throwsStateError,
      );
    },
  );

  test('note editor helper data is scoped to selected character', () async {
    final id = await manager.saveNoteDocument(
      title: 'Scoped',
      content: 'x',
      blocks: const [
        NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'x'),
      ],
    );
    await manager.createProfile('Other');
    final other = manager.profiles.firstWhere((p) => p.name == 'Other');
    await manager.selectProfile(other);
    expect(await manager.getNote(id), isNull);
    await manager.addNote(title: 'Other note', content: 'y');
    expect((await manager.getNotes()).single.title, 'Other note');
    final hero = manager.profiles.firstWhere((p) => p.name == 'Hero');
    await manager.selectProfile(hero);
    expect((await manager.getNotes()).single.title, 'Scoped');
  });
}
