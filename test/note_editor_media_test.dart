import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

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
import 'package:dnd/widgets/note_image_view.dart';

class _FakeNoteManager extends ProfileManager {
  final String mediaRoot;
  final Map<int, CharacterNote> notesMap = {};
  final Map<int, NoteDocument> documents = {};
  final Map<int, NoteAttachment> attachments = {};
  final Set<int> deletedNotes = {};
  int nextNoteId = 1;
  int nextAttachmentId = 1;
  bool failLoadDocument = false;
  bool readOnly = false;
  bool failNoteSaves = false;
  int failSaveAttempts = 0;
  int saveNoteDocumentCalls = 0;
  Completer<void>? saveGate;

  _FakeNoteManager(this.mediaRoot);

  @override
  bool get isReadOnly => readOnly;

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
    if (failLoadDocument) {
      throw StateError('simulated load failure');
    }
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
    saveNoteDocumentCalls++;
    if (failNoteSaves) throw StateError('simulated save failure');
    if (failSaveAttempts > 0) {
      failSaveAttempts--;
      throw StateError('simulated save failure');
    }
    final gate = saveGate;
    if (gate != null) await gate.future;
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
  Future<NoteAttachment> saveImageAnnotation({
    required int noteId,
    required int attachmentId,
    required NoteDrawingDocument? document,
  }) async {
    final existing = attachments[attachmentId];
    if (existing == null || !existing.isImage) {
      throw StateError('Image attachment not found');
    }
    final annotation = document == null || document.isEmpty ? null : document;
    final updated = existing.copyWith(
      updatedAt: DateTime.now().toUtc(),
      drawing: annotation,
      clearDrawing: annotation == null,
    );
    attachments[attachmentId] = updated;
    return updated;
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

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  double textScale = 1.0,
}) {
  return MaterialApp(
    locale: locale,
    builder: textScale == 1.0
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child ?? const SizedBox.shrink(),
          ),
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

Future<({CharacterNote note, NoteAttachment attachment})> _seedImageNote(
  _FakeNoteManager manager, {
  required Uint8List imageBytes,
  bool annotated = false,
  double widthFactor = 1.0,
}) async {
  Directory(manager.mediaRoot).createSync(recursive: true);
  final processed = ProcessedNoteImage(
    bytes: imageBytes,
    extension: 'png',
    mimeType: 'image/png',
    width: 8,
    height: 8,
    sha256: 'a' * 64,
  );
  var attachment = await manager.addImageAttachment(
    noteId: 1,
    image: processed,
    fileName: 'map.png',
  );
  if (annotated) {
    attachment = await manager.saveImageAnnotation(
      noteId: 1,
      attachmentId: attachment.id!,
      document: const NoteDrawingDocument(
        canvasWidth: 8,
        canvasHeight: 8,
        strokes: [
          NoteStroke(
            width: 0.05,
            color: 0xFFF7F1E3,
            points: [NoteDrawingPoint(1, 1), NoteDrawingPoint(7, 7)],
          ),
        ],
      ),
    );
  }
  await manager.saveNoteDocument(
    noteId: 1,
    title: 'Map Note',
    content: '',
    blocks: [
      NoteBlock(
        position: 0,
        kind: NoteBlockKind.image,
        attachmentId: attachment.id,
        widthFactor: widthFactor,
      ),
    ],
  );
  return (note: manager.notesMap[1]!, attachment: attachment);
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
      expect(find.text('Remove this block?'), findsOneWidget);
      await tester.tap(find.text('Remove').last);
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
      await tester.pumpAndSettle();
      expect(
        find.text('Clear the whole canvas? This cannot be undone.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Clear canvas').last);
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

  testWidgets('mobile image action offers gallery/camera and captures photos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_camera');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final imageBytes = _pngBytes();
    final imagePath = p.join(tempDir.path, 'capture.png');
    File(imagePath).writeAsBytesSync(imageBytes, flush: true);
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    Directory(manager.mediaRoot).createSync(recursive: true);
    var galleryCalls = 0;
    var cameraCalls = 0;
    var savedBeforeCamera = false;

    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          mobileImagePicker: true,
          pickImagePath: () async {
            galleryCalls++;
            return imagePath;
          },
          pickCameraPath: () async {
            cameraCalls++;
            savedBeforeCamera =
                manager.notesMap.isNotEmpty &&
                manager.notesMap.values.single.title == 'Camera Note';
            return imagePath;
          },
          readImagePathBytes: (path) async => imageBytes,
          imageProcessor: (input) async => ProcessedNoteImage(
            bytes: Uint8List.fromList(input),
            extension: 'png',
            mimeType: 'image/png',
            width: 8,
            height: 8,
            sha256: 'b' * 64,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Camera Note',
    );
    await tester.pump();

    await tester.tap(find.text('Image'));
    await tester.pumpAndSettle();
    expect(find.text('Add image'), findsOneWidget);
    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Take photo'), findsOneWidget);

    await tester.tap(find.text('Take photo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(cameraCalls, 1);
    expect(galleryCalls, 0);
    expect(savedBeforeCamera, isTrue);
    expect(manager.attachments, hasLength(1));
    expect(
      manager.documents.values.single.blocks.any(
        (block) => block.kind == NoteBlockKind.image,
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('canceling the image source sheet changes nothing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_cancel_pick');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    var pickerCalls = 0;
    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          mobileImagePicker: true,
          pickImagePath: () async {
            pickerCalls++;
            return null;
          },
          pickCameraPath: () async {
            pickerCalls++;
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(pickerCalls, 0);
    expect(manager.notesMap, isEmpty);
    expect(manager.attachments, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera permission denial offers Open Settings', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_perm');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    var openedSettings = false;
    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          mobileImagePicker: true,
          pickCameraPath: () async =>
              throw const NoteCameraPermissionDeniedException(),
          openSettings: () async {
            openedSettings = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(
      find.text('Camera access is needed to take a photo.'),
      findsOneWidget,
    );
    expect(find.text('Open Settings'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(openedSettings, isTrue);
    expect(manager.notesMap, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera unavailable shows an error without settings action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_nocam');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          mobileImagePicker: true,
          pickCameraPath: () async =>
              throw const NoteCameraUnavailableException(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(
      find.text('Camera is not available on this device.'),
      findsOneWidget,
    );
    expect(find.text('Open Settings'), findsNothing);
    expect(manager.notesMap, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('replacing an annotated image confirms before picking', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_annot_rep');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    final seeded = await _seedImageNote(
      manager,
      imageBytes: _pngBytes(),
      annotated: true,
      widthFactor: 0.5,
    );
    final newBytes = _pngBytes();
    final newPath = p.join(tempDir.path, 'new.png');
    File(newPath).writeAsBytesSync(newBytes, flush: true);
    var pickerCalls = 0;

    await tester.pumpWidget(
      _app(
        NoteEditorPage(
          profileManager: manager,
          note: seeded.note,
          pickImagePath: () async {
            pickerCalls++;
            return newPath;
          },
          readImagePathBytes: (path) async => newBytes,
          imageProcessor: (input) async => ProcessedNoteImage(
            bytes: Uint8List.fromList(input),
            extension: 'png',
            mimeType: 'image/png',
            width: 8,
            height: 8,
            sha256: 'e' * 64,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder blockMenu() =>
        find.byWidgetPredicate((widget) => widget is PopupMenuButton<String>);
    await tester.tap(blockMenu());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace image'));
    await tester.pumpAndSettle();
    expect(
      find.text('Replacing this image will remove its annotation.'),
      findsOneWidget,
    );
    expect(pickerCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(pickerCalls, 0);
    expect(manager.attachments[seeded.attachment.id]!.hasAnnotation, isTrue);

    await tester.tap(blockMenu());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(pickerCalls, 1);
    final doc = manager.documents[1]!;
    expect(doc.blocks.single.kind, NoteBlockKind.image);
    expect(doc.blocks.single.widthFactor, 0.5);
    expect(doc.blocks.single.attachmentId, isNot(seeded.attachment.id));
    expect(manager.attachments.containsKey(seeded.attachment.id), isFalse);
    expect(manager.attachments.values.single.hasAnnotation, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing an annotated image asks for confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_annot_rm');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    final seeded = await _seedImageNote(
      manager,
      imageBytes: _pngBytes(),
      annotated: true,
    );
    await tester.pumpWidget(
      _app(NoteEditorPage(profileManager: manager, note: seeded.note)),
    );
    await tester.pumpAndSettle();
    Finder blockMenu() =>
        find.byWidgetPredicate((widget) => widget is PopupMenuButton<String>);

    await tester.tap(blockMenu());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove annotated image?'), findsOneWidget);
    expect(
      find.text('The image and its annotation will be removed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(manager.attachments.containsKey(seeded.attachment.id), isTrue);

    await tester.tap(blockMenu());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(manager.attachments, isEmpty);
    expect(
      manager.documents[1]!.blocks.any((b) => b.kind == NoteBlockKind.image),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'annotates an image, saves vector strokes and removes annotation',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final tempDir = Directory.systemTemp.createTempSync('dnd_note_annotate');
      addTearDown(() {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
      final seeded = await _seedImageNote(manager, imageBytes: _pngBytes());
      await tester.pumpWidget(
        _app(NoteEditorPage(profileManager: manager, note: seeded.note)),
      );
      await tester.pumpAndSettle();

      Finder blockMenu() =>
          find.byWidgetPredicate((widget) => widget is PopupMenuButton<String>);
      await tester.tap(blockMenu());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Annotate image'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('note-annotation-surface')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('note-annotation-hint')),
        findsOneWidget,
      );

      final surface = find.byKey(const ValueKey('note-annotation-surface'));
      final rect = tester.getRect(surface);
      final gesture = await tester.startGesture(
        rect.center - const Offset(20, 10),
      );
      await gesture.moveBy(const Offset(15, 8));
      await tester.pump();
      await gesture.moveBy(const Offset(15, 8));
      await tester.pump();
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      var attachment = manager.attachments[seeded.attachment.id]!;
      expect(attachment.hasAnnotation, isTrue);
      expect(attachment.drawing!.strokes, hasLength(1));
      expect(attachment.drawing!.canvasWidth, 8);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Edit annotation'), findsOneWidget);

      await tester.tap(blockMenu());
      await tester.pumpAndSettle();
      expect(find.text('Edit annotation'), findsWidgets);
      await tester.tap(find.text('Remove annotation'));
      await tester.pumpAndSettle();
      expect(find.text('Remove annotation?'), findsOneWidget);
      await tester.tap(find.text('Remove annotation'));
      await tester.pumpAndSettle();
      expect(manager.attachments[seeded.attachment.id]!.hasAnnotation, isFalse);
      expect(find.byTooltip('Edit annotation'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('viewer annotate returns to the refreshed viewer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync(
      'dnd_note_viewer_annot',
    );
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    final seeded = await _seedImageNote(manager, imageBytes: _pngBytes());
    await tester.pumpWidget(
      _app(NoteEditorPage(profileManager: manager, note: seeded.note)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NoteImageView));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('note-viewer-annotate')), findsOneWidget);
    expect(find.text('Annotate image'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('note-viewer-annotate')));
    await tester.pumpAndSettle();
    final surface = find.byKey(const ValueKey('note-annotation-surface'));
    final rect = tester.getRect(surface);
    final gesture = await tester.startGesture(
      rect.center - const Offset(20, 5),
    );
    await gesture.moveBy(const Offset(20, 10));
    await tester.pump();
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('note-viewer-annotate')), findsOneWidget);
    expect(find.text('Edit annotation'), findsOneWidget);
    expect(manager.attachments[seeded.attachment.id]!.hasAnnotation, isTrue);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('note-viewer-annotate')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'annotation pinch zooms, cancels stroke, draws and remembers hint',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final tempDir = Directory.systemTemp.createTempSync(
        'dnd_note_annot_gest',
      );
      addTearDown(() {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
      final seeded = await _seedImageNote(manager, imageBytes: _pngBytes());
      final attachment = seeded.attachment;
      Widget editor() => _app(
        NoteDrawingEditorPage(
          profileManager: manager,
          noteId: 1,
          attachmentId: attachment.id,
          initialDocument: attachment.drawing,
          annotationImagePath: attachment.localPath!,
          annotationImageWidth: attachment.width,
          annotationImageHeight: attachment.height,
        ),
      );

      await tester.pumpWidget(editor());
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('note-annotation-hint')),
        findsOneWidget,
      );
      final surface = find.byKey(const ValueKey('note-annotation-surface'));
      final before = tester.getRect(surface);
      final center = before.center;

      final first = await tester.startGesture(
        center - const Offset(25, 0),
        pointer: 1,
      );
      await tester.pump();
      await first.moveBy(const Offset(10, 0));
      await tester.pump();
      final second = await tester.startGesture(
        center + const Offset(25, 0),
        pointer: 2,
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('note-annotation-hint')), findsNothing);
      await first.moveBy(const Offset(-35, 0));
      await second.moveBy(const Offset(35, 0));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pump();
      final after = tester.getRect(surface);
      expect(after.width, greaterThan(before.width));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments[attachment.id]!.hasAnnotation, isFalse);

      final draw = await tester.startGesture(
        tester.getRect(surface).center - const Offset(20, 5),
        pointer: 3,
      );
      await draw.moveBy(const Offset(25, 12));
      await tester.pump();
      await draw.up();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments[attachment.id]!.hasAnnotation, isTrue);

      await tester.tap(find.byTooltip('Clear annotations'));
      await tester.pumpAndSettle();
      expect(
        find.text('Clear the whole canvas? This cannot be undone.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Clear canvas').last);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(manager.attachments[attachment.id]!.hasAnnotation, isFalse);

      await tester.pumpWidget(editor());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('note-annotation-hint')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mouse wheel zooms the annotation canvas around the pointer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_annot_wheel');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    final seeded = await _seedImageNote(manager, imageBytes: _pngBytes());
    await tester.pumpWidget(
      _app(
        NoteDrawingEditorPage(
          profileManager: manager,
          noteId: 1,
          attachmentId: seeded.attachment.id,
          annotationImagePath: seeded.attachment.localPath!,
          annotationImageWidth: seeded.attachment.width,
          annotationImageHeight: seeded.attachment.height,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final surface = find.byKey(const ValueKey('note-annotation-surface'));
    final before = tester.getRect(surface);
    final mouse = TestPointer(7, ui.PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(before.center));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -180)));
    await tester.pump();
    final after = tester.getRect(surface);
    expect(after.width, greaterThan(before.width));
    expect(after.height, greaterThan(before.height));
    expect(after.center.dx, closeTo(before.center.dx, 1));
    expect(manager.attachments[seeded.attachment.id]!.hasAnnotation, isFalse);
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

  testWidgets('concurrent debounce and back saves create one new note', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_race');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    final gate = Completer<void>();
    manager.saveGate = gate;

    await tester.pumpWidget(_app(NoteEditorPage(profileManager: manager)));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Slow note',
    );
    await tester.pump(const Duration(milliseconds: 600));
    // First debounced save is now blocked on the storage gate.
    expect(manager.saveNoteDocumentCalls, 1);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    gate.complete();
    await tester.pumpAndSettle();

    expect(manager.notesMap, hasLength(1));
    expect(manager.notesMap.values.single.title, 'Slow note');
  });

  testWidgets('load failure does not overwrite media blocks on back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_loadfail');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    Directory(manager.mediaRoot).createSync(recursive: true);
    final seeded = await _seedImageNote(manager, imageBytes: _pngBytes());
    final originalBlocks = manager.documents[1]!.blocks.length;
    final savesBefore = manager.saveNoteDocumentCalls;
    manager.failLoadDocument = true;

    await tester.pumpWidget(
      _app(NoteEditorPage(profileManager: manager, note: seeded.note)),
    );
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load this note"), findsOneWidget);
    expect(manager.saveNoteDocumentCalls, savesBefore);

    await tester.tap(find.text('Continue read-only'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('note-title-field')), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(manager.saveNoteDocumentCalls, savesBefore);
    expect(manager.documents[1]!.blocks, hasLength(originalBlocks));
    expect(manager.documents[1]!.blocks.single.kind, NoteBlockKind.image);
  });

  testWidgets('removing an unsaved text block asks for confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_confirm');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    await tester.pumpWidget(_app(NoteEditorPage(profileManager: manager)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'Keep me',
    );
    await tester.pump();
    await tester.tap(find.byTooltip('More actions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Remove this block?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Keep me'), findsOneWidget);
  });

  testWidgets('deleting a note states how much media is removed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync(
      'dnd_note_media_confirm',
    );
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    Directory(manager.mediaRoot).createSync(recursive: true);
    final seeded = await _seedImageNote(manager, imageBytes: _pngBytes());
    await tester.pumpWidget(
      _app(NoteEditorPage(profileManager: manager, note: seeded.note)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete Note'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Delete "Map Note" with 1 image(s) and 0 drawing(s)? This cannot be undone.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('first image retry succeeds after placeholder save failure', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync(
      'dnd_note_image_retry',
    );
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
    manager.failSaveAttempts = 1;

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
            sha256: 'e' * 64,
          ),
          readImagePathBytes: (path) async => Uint8List.fromList(bytes),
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
    expect(manager.notesMap, isEmpty);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(manager.notesMap, hasLength(1));
    expect(manager.attachments, hasLength(1));
    expect(
      manager.documents.values.single.blocks.any(
        (block) => block.kind == NoteBlockKind.image,
      ),
      isTrue,
    );
    expect(find.text('Could not insert image.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-only notes hide edit controls and never save', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync(
      'dnd_note_readonly',
    );
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    Directory(manager.mediaRoot).createSync(recursive: true);
    final id = await manager.saveNoteDocument(
      title: 'Read only',
      content: 'Body',
      blocks: const [
        NoteBlock(position: 0, kind: NoteBlockKind.text, text: 'Body'),
      ],
    );
    manager.readOnly = true;
    final savesBefore = manager.saveNoteDocumentCalls;

    await tester.pumpWidget(
      _app(NoteEditorPage(profileManager: manager, note: manager.notesMap[id])),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('note-readonly-banner')), findsOneWidget);
    expect(
      find.text('Read-only — changes are not saved.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Pin'), findsNothing);
    expect(find.byTooltip('Delete Note'), findsNothing);
    expect(find.text('Text'), findsNothing);
    expect(find.text('Image'), findsNothing);
    expect(find.text('Drawing'), findsNothing);
    expect(find.byTooltip('More actions'), findsNothing);
    expect(find.byKey(const ValueKey('note-category-field')), findsNothing);
    expect(
      find.byKey(const ValueKey('note-category-readonly')),
      findsOneWidget,
    );
    final titleField = tester.widget<TextField>(
      find.byKey(const ValueKey('note-title-field')),
    );
    expect(titleField.readOnly, isTrue);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(manager.saveNoteDocumentCalls, savesBefore);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed back save offers discard instead of trapping editor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_saveexit');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    manager.failNoteSaves = true;

    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => NoteEditorPage(profileManager: manager),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Will fail',
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Your latest changes could not be saved. If you leave now, they will be lost.',
      ),
      findsOneWidget,
    );
    expect(find.text('Keep editing'), findsOneWidget);
    expect(find.text('Discard'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('note-title-field')), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open editor'), findsOneWidget);
    expect(manager.notesMap, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('untitled note stores empty title and shows localized fallback', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_untitled');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    await tester.pumpWidget(_app(NoteEditorPage(profileManager: manager)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'Content without a title',
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(manager.notesMap.values.single.title, isEmpty);
    await tester.pumpWidget(
      _app(
        Scaffold(body: CharacterNotesTab(profileManager: manager)),
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unbenannte Notiz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('note card footer stays within narrow large-text layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final tempDir = Directory.systemTemp.createTempSync('dnd_note_footer');
    addTearDown(() {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });
    final manager = _FakeNoteManager(p.join(tempDir.path, 'media'));
    await manager.saveNoteDocument(
      title: 'Session Prep',
      content: 'The party meets at dawn.',
      category: NoteCategories.misc,
      blocks: const [
        NoteBlock(
          position: 0,
          kind: NoteBlockKind.text,
          text: 'The party meets at dawn.',
        ),
      ],
    );
    await tester.pumpWidget(
      _app(
        Scaffold(body: CharacterNotesTab(profileManager: manager)),
        locale: const Locale('de'),
        textScale: 1.8,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sonstiges'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
