import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/character_notes_view.dart';
import 'package:dnd/views/note_drawing_editor_view.dart';
import 'package:dnd/views/note_editor_view.dart';
import 'package:dnd/widgets/note_drawing_view.dart';

class _FakeNoteManager extends ProfileManager {
  final String mediaRoot;
  final Map<int, CharacterNote> notesMap = {};
  final Map<int, NoteDocument> documents = {};
  final Map<int, NoteAttachment> attachments = {};
  final Set<int> deletedNotes = {};
  int nextNoteId = 1;
  int nextAttachmentId = 1;

  _FakeNoteManager(this.mediaRoot);

  int _countBlocks(List<NoteBlock> blocks, NoteBlockKind kind) =>
      blocks.where((b) => b.kind == kind && b.attachmentId != null).length;

  @override
  Future<List<CharacterNote>> getNotes() async {
    final list = notesMap.values.map((note) {
      final doc = documents[note.id];
      if (doc == null) return note;
      return note.copyWith(
        imageCount: _countBlocks(doc.blocks, NoteBlockKind.image),
        drawingCount: _countBlocks(doc.blocks, NoteBlockKind.drawing),
      );
    }).toList();
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  @override
  Future<NoteDocument> loadNoteDocument(CharacterNote note) async {
    final id = note.id;
    if (id == null) return NoteDocument.legacy(note.content);
    final doc = documents[id];
    if (doc == null || doc.blocks.isEmpty) {
      return NoteDocument.legacy(note.content);
    }
    return doc;
  }

  @override
  Future<int> saveNoteDocument({
    int? noteId,
    required String title,
    required String content,
    String? category,
    bool pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    required List<NoteBlock> blocks,
  }) async {
    final now = updatedAt ?? DateTime.now().toUtc();
    final id = noteId ?? nextNoteId++;
    final created = createdAt ?? notesMap[id]?.createdAt ?? now;
    final normalized = <NoteBlock>[];
    for (final block in blocks) {
      if (block.kind == NoteBlockKind.text) {
        normalized.add(block.copyWith(position: normalized.length));
      } else if (block.attachmentId != null &&
          attachments.containsKey(block.attachmentId)) {
        normalized.add(block.copyWith(position: normalized.length));
      }
    }
    documents[id] = NoteDocument(blocks: normalized, attachments: attachments);
    notesMap[id] = CharacterNote(
      id: id,
      charId: 1,
      title: title,
      content: content,
      category: category,
      pinned: pinned,
      createdAt: created.toUtc(),
      updatedAt: now.toUtc(),
      imageCount: _countBlocks(normalized, NoteBlockKind.image),
      drawingCount: _countBlocks(normalized, NoteBlockKind.drawing),
    );
    return id;
  }

  @override
  Future<NoteAttachment> addImageAttachment({
    required int noteId,
    required ProcessedNoteImage image,
    String fileName = '',
  }) async {
    final id = nextAttachmentId++;
    final now = DateTime.now().toUtc();
    final file = File(p.join(mediaRoot, 'att_$id.${image.extension}'));
    file.writeAsBytesSync(image.bytes, flush: true);
    final attachment = NoteAttachment(
      id: id,
      noteId: noteId,
      charId: 1,
      kind: 'image',
      mimeType: image.mimeType,
      width: image.width,
      height: image.height,
      byteSize: image.bytes.length,
      sha256: image.sha256,
      storageKey: image.storageKey,
      fileName: fileName,
      createdAt: now,
      updatedAt: now,
      localPath: file.path,
    );
    attachments[id] = attachment;
    return attachment;
  }

  @override
  Future<NoteAttachment> saveDrawingAttachment({
    required int noteId,
    int? attachmentId,
    required NoteDrawingDocument document,
  }) async {
    final id = attachmentId ?? nextAttachmentId++;
    final now = DateTime.now().toUtc();
    final existing = attachments[id];
    final attachment = NoteAttachment(
      id: id,
      noteId: noteId,
      charId: 1,
      kind: 'drawing',
      mimeType: 'application/json',
      width: document.canvasWidth.round(),
      height: document.canvasHeight.round(),
      byteSize: document.toJsonString().length,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      drawing: document,
    );
    attachments[id] = attachment;
    return attachment;
  }

  @override
  Future<void> deleteUnusedAttachment(int attachmentId) async {
    final referenced = documents.values.any(
      (doc) => doc.blocks.any((b) => b.attachmentId == attachmentId),
    );
    if (referenced) return;
    final attachment = attachments.remove(attachmentId);
    if (attachment?.localPath != null) {
      final file = File(attachment!.localPath!);
      if (file.existsSync()) file.deleteSync();
    }
  }

  @override
  Future<void> cleanupNoteMedia() async {}

  @override
  Future<void> deleteNote(int id) async {
    deletedNotes.add(id);
    notesMap.remove(id);
    documents.remove(id);
    attachments.removeWhere((_, a) => a.noteId == id);
  }

  @override
  Future<void> setNotePinned({required int id, required bool pinned}) async {
    final note = notesMap[id];
    if (note != null) notesMap[id] = note.copyWith(pinned: pinned);
  }
}

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: DndTheme.light(),
    darkTheme: DndTheme.dark(),
    themeMode: ThemeMode.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

Uint8List _pngBytes() {
  final image = img.Image(width: 8, height: 8, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(40, 120, 210));
  return img.encodePng(image);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('inserts an image inline, saves, and reloads the media block', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tempDir = Directory.systemTemp.createTempSync('dnd_note_editor_img');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final imagePath = p.join(tempDir.path, 'picked.png');
    final bytes = _pngBytes();
    File(imagePath).writeAsBytesSync(bytes, flush: true);
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    Directory(manager.mediaRoot).createSync(recursive: true);

    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          pickImagePath: () async => imagePath,
          imageProcessor: (input) async => ProcessedNoteImage(
            bytes: Uint8List.fromList(input),
            extension: 'png',
            mimeType: 'image/png',
            width: 8,
            height: 8,
            sha256: 'c' * 64,
          ),
          readImagePathBytes: (path) async => Uint8List.fromList(bytes),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Image'), findsOneWidget);
    expect(find.text('Drawing'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Session Map',
    );
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'Text before',
    );
    await tester.pump();

    await tester.tap(find.text('Image'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    final note = manager.notesMap.values.single;
    expect(note.title, 'Session Map');
    final doc = manager.documents[note.id!]!;
    expect(doc.blocks.any((b) => b.kind == NoteBlockKind.image), isTrue);
    expect(
      doc.blocks.where((b) => b.kind == NoteBlockKind.text).first.text,
      'Text before',
    );
    expect(manager.attachments, hasLength(1));

    final saved = manager.notesMap.values.single;
    await tester.pumpWidget(
      _app(NoteEditorPage(profileManager: manager, note: saved)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsWidgets);
    expect(find.text('Text before'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'image failure shows inline retry/remove and cleans placeholder',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final tempDir = Directory.systemTemp.createTempSync(
        'dnd_note_editor_bad',
      );
      addTearDown(() {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final badPath = p.join(tempDir.path, 'bad.png');
      File(badPath).writeAsBytesSync([1, 2, 3, 4], flush: true);
      final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
      Directory(manager.mediaRoot).createSync(recursive: true);

      await tester.pumpWidget(
        _app(
          NoteEditorPage(
            profileManager: manager,
            pickImagePath: () async => badPath,
            imageProcessor: (input) async =>
                throw const NoteImageFormatException('corrupt image'),
            readImagePathBytes: (path) async =>
                Uint8List.fromList([1, 2, 3, 4]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Image'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.text('Could not insert image.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
      expect(find.text('Edit Note'), findsOneWidget);
      expect(manager.notesMap, isNotEmpty);

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(manager.notesMap, isEmpty);
      expect(manager.deletedNotes, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('replaces an image while preserving block position and width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync(
      'dnd_note_editor_replace',
    );
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final mediaDir = Directory(p.join(tempDir.path, 'media'))
      ..createSync(recursive: true);
    final manager = _FakeNoteManager(mediaDir.path);
    final oldBytes = _pngBytes();
    final newBytes = Uint8List.fromList([...oldBytes, 0]);
    final oldPath = p.join(tempDir.path, 'old.png');
    final newPath = p.join(tempDir.path, 'new.png');
    File(oldPath).writeAsBytesSync(oldBytes);
    File(newPath).writeAsBytesSync(newBytes);

    final processedOld = ProcessedNoteImage(
      bytes: oldBytes,
      extension: 'png',
      mimeType: 'image/png',
      width: 8,
      height: 8,
      sha256: 'a' * 64,
    );
    final oldAttachment = await manager.addImageAttachment(
      noteId: 1,
      image: processedOld,
      fileName: 'old.png',
    );
    await manager.saveNoteDocument(
      noteId: 1,
      title: 'Replace Me',
      content: 'Before\n\nAfter',
      blocks: [
        const NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'Before'),
        NoteBlock(
          position: 1,
          kind: NoteBlockKind.image,
          attachmentId: oldAttachment.id,
          widthFactor: 0.5,
        ),
        const NoteBlock(position: 2, kind: NoteBlockKind.text, text: 'After'),
      ],
    );
    final note = manager.notesMap[1]!;

    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          note: note,
          pickImagePath: () async => newPath,
          readImagePathBytes: (path) async => newBytes,
          imageProcessor: (input) async => ProcessedNoteImage(
            bytes: Uint8List.fromList(input),
            extension: 'png',
            mimeType: 'image/png',
            width: 8,
            height: 8,
            sha256: 'd' * 64,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final blockMenus = find.byWidgetPredicate(
      (widget) => widget is PopupMenuButton<String>,
    );
    expect(blockMenus, findsNWidgets(3));
    await tester.tap(blockMenus.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace image'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    final doc = manager.documents[1]!;
    expect(doc.blocks, hasLength(3));
    expect(doc.blocks[1].kind, NoteBlockKind.image);
    expect(doc.blocks[1].widthFactor, 0.5);
    expect(doc.blocks[1].attachmentId, isNot(oldAttachment.id));
    expect(manager.attachments.containsKey(oldAttachment.id), isFalse);
    expect(manager.attachments, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'drawing editor undo, redo, clear, autosave and edit round-trip',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final tempDir = Directory.systemTemp.createTempSync(
        'dnd_note_editor_draw',
      );
      addTearDown(() {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
      Directory(manager.mediaRoot).createSync(recursive: true);

      final noteId = await manager.saveNoteDocument(
        title: 'Sketch Note',
        content: '',
        blocks: const [
          NoteBlock(position: 0, kind: NoteBlockKind.text, text: ''),
        ],
      );
      final note = manager.notesMap[noteId]!;

      await tester.pumpWidget(
        _app(NoteEditorPage(profileManager: manager, note: note)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Drawing'));
      await tester.pumpAndSettle();
      expect(find.text('Draw'), findsOneWidget);
      expect(find.byKey(const ValueKey('note-drawing-canvas')), findsOneWidget);

      final canvas = find.byKey(const ValueKey('note-drawing-canvas'));
      final center = tester.getCenter(canvas);
      final gesture = await tester.startGesture(center - const Offset(50, 20));
      await gesture.moveBy(const Offset(30, 10));
      await tester.pump();
      await gesture.moveBy(const Offset(40, 25));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      expect(manager.attachments, hasLength(1));
      var drawingAttachment = manager.attachments.values.single;
      expect(drawingAttachment.drawing!.strokes, hasLength(1));

      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments.values.single.drawing!.strokes, isEmpty);

      await tester.tap(find.byTooltip('Redo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments.values.single.drawing!.strokes, hasLength(1));

      await tester.tap(find.byTooltip('Clear canvas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments.values.single.drawing!.strokes, isEmpty);

      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments.values.single.drawing!.strokes, hasLength(1));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(NoteDrawingView), findsOneWidget);

      final savedDoc = manager.documents[noteId]!;
      expect(
        savedDoc.blocks.any((b) => b.kind == NoteBlockKind.drawing),
        isTrue,
      );

      // Reopen the saved drawing and continue where we left off.
      await tester.tap(find.byType(NoteDrawingView));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('note-drawing-canvas')), findsOneWidget);
      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(find.byTooltip('Redo'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('notes list shows media indicators for media notes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_list_media');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    manager.notesMap[1] = CharacterNote(
      id: 1,
      charId: 1,
      title: 'Images and Sketches',
      content: '',
      category: NoteCategories.session,
      imageCount: 2,
      drawingCount: 1,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );
    await tester.pumpWidget(
      _app(Scaffold(body: CharacterNotesTab(profileManager: manager))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Images and Sketches'), findsOneWidget);
    expect(find.text('2 images'), findsOneWidget);
    expect(find.text('1 drawing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('drawing editor page can be constructed directly', (_) async {
    // Ensure the public result type remains usable for future callers.
    final result = NoteDrawingEditorResult(
      attachment: null,
      document: const NoteDrawingDocument(canvasWidth: 100, canvasHeight: 100),
    );
    expect(result.document.isEmpty, isTrue);
  });
}
