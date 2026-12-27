import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/note_drawing_editor_view.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/note_drawing_view.dart';
import 'package:dnd/widgets/note_image_view.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

enum _NoteImagePickChoice { gallery, camera }

class NoteCameraPermissionDeniedException implements Exception {
  const NoteCameraPermissionDeniedException();
}

class NoteCameraUnavailableException implements Exception {
  const NoteCameraUnavailableException();
}

class NoteEditorPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final CharacterNote? note;

  /// Test/DI hook for selecting an image path from the gallery/file picker.
  /// Defaults to image_picker on mobile and file_picker on desktop.
  final Future<String?> Function()? pickImagePath;

  /// Test/DI hook for taking a photo. Defaults to the system camera through
  /// image_picker after requesting camera permission.
  final Future<String?> Function()? pickCameraPath;

  /// Test/DI hook to force the mobile gallery/camera chooser sheet.
  final bool? mobileImagePicker;

  /// Test/DI hook for opening OS app settings after camera denial.
  final Future<void> Function()? openSettings;

  /// Test/DI hook for image processing. Defaults to [processNoteImage].
  final Future<ProcessedNoteImage> Function(List<int> bytes)? imageProcessor;

  /// Test/DI hook for reading selected image bytes.
  final Future<Uint8List> Function(String path)? readImagePathBytes;

  const NoteEditorPage({
    super.key,
    required this.profileManager,
    this.note,
    this.pickImagePath,
    this.pickCameraPath,
    this.mobileImagePicker,
    this.openSettings,
    this.imageProcessor,
    this.readImagePathBytes,
  });

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _BlockEntry {
  final String key;
  NoteBlockKind kind;
  String text;
  int? attachmentId;
  NoteAttachment? attachment;
  double widthFactor;
  TextEditingController? controller;
  FocusNode? focusNode;
  Uint8List? pendingBytes;
  String? pendingFileName;
  bool processing;
  bool imageFailed = false;
  bool replacing = false;

  _BlockEntry({
    required this.key,
    required this.kind,
    this.text = '',
    this.attachmentId,
    this.attachment,
    this.widthFactor = 1.0,
    this.controller,
    this.focusNode,
    this.pendingBytes,
    this.pendingFileName,
    this.processing = false,
  });

  bool get isText => kind == NoteBlockKind.text;
  bool get isImage => kind == NoteBlockKind.image;
  bool get isDrawing => kind == NoteBlockKind.drawing;

  void dispose() {
    controller?.dispose();
    focusNode?.dispose();
  }
}

class _InsertionPoint {
  final String? textKey;
  final int? offset;

  const _InsertionPoint({this.textKey, this.offset});
}

class _NoteEditorPageState extends State<NoteEditorPage>
    with WidgetsBindingObserver {
  late final TextEditingController _titleController;
  final DndSaveController _saveController = DndSaveController();
  final List<_BlockEntry> _blocks = [];
  int _nextBlockKey = 1;

  CharacterNote? _note;
  bool _created = false;
  bool _deleted = false;
  bool _dirty = false;
  bool _popping = false;
  bool _loadingDocument = false;
  bool _documentLoaded = true;
  bool _documentLoadFailed = false;
  bool _documentRecoveryReadOnly = false;
  Future<bool>? _saveQueue;
  bool _noteCreatedForMedia = false;
  int _generation = 0;
  String? _category;
  bool _pinned = false;
  Timer? _debounce;
  String? _activeTextKey;
  int _activeTextOffset = 0;

  bool get _readOnly =>
      widget.profileManager.isReadOnly || _documentRecoveryReadOnly;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _note = widget.note;
    _created = widget.note != null;
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _category = widget.note?.category ?? NoteCategories.general;
    _pinned = widget.note?.pinned ?? false;
    if (widget.note != null) {
      _loadingDocument = true;
      _documentLoaded = false;
      _loadNoteDocument();
    } else {
      _blocks.add(_newTextBlock(''));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _titleController.dispose();
    _saveController.dispose();
    for (final block in _blocks) {
      block.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_dirty && !_deleted) {
        unawaited(_saveNow());
      }
    }
  }

  Future<void> _loadNoteDocument() async {
    final note = widget.note;
    if (note == null) return;
    try {
      final document = await widget.profileManager.loadNoteDocument(note);
      if (!mounted) return;
      final entries = <_BlockEntry>[];
      final sorted = [...document.blocks]
        ..sort((a, b) => a.position.compareTo(b.position));
      for (final block in sorted) {
        if (block.kind == NoteBlockKind.text) {
          entries.add(_newTextBlock(block.text));
        } else {
          final attachment = block.attachmentId == null
              ? null
              : document.attachments[block.attachmentId!];
          entries.add(
            _BlockEntry(
              key: _nextKey(),
              kind: block.kind,
              attachmentId: block.attachmentId,
              attachment: attachment,
              widthFactor: block.widthFactor,
            ),
          );
        }
      }
      if (entries.isEmpty) entries.add(_newTextBlock(note.content));
      setState(() {
        for (final block in _blocks) {
          block.dispose();
        }
        _blocks
          ..clear()
          ..addAll(entries);
        _loadingDocument = false;
        _documentLoaded = true;
        _documentLoadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      // Never synthesize a plain-text document from a failed load: the next
      // save would replace all media blocks with that fallback.
      setState(() {
        _loadingDocument = false;
        _documentLoaded = false;
        _documentLoadFailed = true;
      });
    }
  }

  void _retryLoadDocument() {
    if (_loadingDocument) return;
    setState(() {
      _loadingDocument = true;
      _documentLoadFailed = false;
      _documentRecoveryReadOnly = false;
    });
    _loadNoteDocument();
  }

  void _continueDocumentReadOnly() {
    final note = widget.note;
    if (note == null) return;
    setState(() {
      for (final block in _blocks) {
        block.dispose();
      }
      _blocks
        ..clear()
        ..add(_newTextBlock(note.content));
      _loadingDocument = false;
      _documentLoadFailed = false;
      _documentRecoveryReadOnly = true;
    });
  }

  String _nextKey() => 'block_${_nextBlockKey++}';

  _BlockEntry _newTextBlock(String text) {
    final key = _nextKey();
    final entry = _BlockEntry(
      key: key,
      kind: NoteBlockKind.text,
      text: text,
      controller: TextEditingController(text: text),
      focusNode: FocusNode(),
    );
    entry.focusNode!.addListener(() {
      if (entry.focusNode!.hasFocus) {
        _activeTextKey = entry.key;
        final sel = entry.controller!.selection;
        _activeTextOffset = sel.isValid ? sel.extentOffset : entry.text.length;
      }
    });
    entry.controller!.addListener(() {
      if (entry.focusNode!.hasFocus) {
        _activeTextKey = entry.key;
        final sel = entry.controller!.selection;
        _activeTextOffset = sel.isValid ? sel.extentOffset : entry.text.length;
      }
    });
    return entry;
  }

  void _setTextController(_BlockEntry entry, String text) {
    entry.text = text;
    final controller = entry.controller;
    if (controller == null) return;
    if (controller.text == text) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  String _derivedPlainText() {
    final blocks = <NoteBlock>[];
    for (var i = 0; i < _blocks.length; i++) {
      final block = _blocks[i];
      if (!block.isText) continue;
      blocks.add(
        NoteBlock(position: i, kind: NoteBlockKind.text, text: block.text),
      );
    }
    return deriveNotePlainText(blocks);
  }

  List<NoteBlock> _persistableBlocks() {
    final result = <NoteBlock>[];
    for (final entry in _blocks) {
      if (entry.isText) {
        result.add(
          NoteBlock(
            position: result.length,
            kind: NoteBlockKind.text,
            text: entry.text,
          ),
        );
      } else if (entry.attachmentId != null) {
        result.add(
          NoteBlock(
            position: result.length,
            kind: entry.kind,
            attachmentId: entry.attachmentId,
            widthFactor: entry.widthFactor,
          ),
        );
      }
    }
    return result;
  }

  void _onChanged() {
    _generation++;
    _dirty = true;
    _debounce?.cancel();
    final hasContent =
        _titleController.text.trim().isNotEmpty ||
        _derivedPlainText().trim().isNotEmpty ||
        _blocks.any((block) => !block.isText);
    if (!_created && !hasContent) {
      _saveController.reset();
      if (mounted) setState(() {});
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 550), () {
      if (mounted) {
        unawaited(_saveNow());
      }
    });
    if (mounted) setState(() {});
  }

  Future<bool> _saveNow({bool forceCreate = false}) {
    // Serialize saves so the debounce timer and Back can never insert the
    // same new note twice. Each call waits for the previous save to finish.
    final previous = _saveQueue;
    final next = () async {
      if (previous != null) {
        await previous;
      }
      return _performSave(forceCreate: forceCreate);
    }();
    _saveQueue = next;
    next.whenComplete(() {
      if (identical(_saveQueue, next)) _saveQueue = null;
    });
    return next;
  }

  Future<bool> _performSave({bool forceCreate = false}) async {
    _debounce?.cancel();
    _debounce = null;
    if (_deleted || _readOnly) return true;
    if (_loadingDocument || !_documentLoaded || _documentLoadFailed) {
      return true;
    }

    final rawTitle = _titleController.text;
    final content = _derivedPlainText();
    final hasMedia = _blocks.any((block) => !block.isText);
    final hasContent =
        rawTitle.trim().isNotEmpty || content.trim().isNotEmpty || hasMedia;
    if (!_created && !hasContent && !forceCreate) {
      _saveController.reset();
      return true;
    }

    final savedGeneration = _generation;
    // Keep untitled notes stored with an empty title so the localized fallback
    // follows the current locale instead of baking in one language.
    final title = rawTitle.trim();
    bool failed = false;

    await _saveController.save(() async {
      try {
        final now = DateTime.now().toUtc();
        final noteId = await widget.profileManager.saveNoteDocument(
          noteId: _note?.id,
          title: title,
          content: content,
          category: _category,
          pinned: _pinned,
          createdAt: _note?.createdAt ?? now,
          updatedAt: now,
          blocks: _persistableBlocks(),
        );
        if (noteId <= 0) {
          throw StateError('Could not save note');
        }
        _note = CharacterNote(
          id: noteId,
          charId: _note?.charId,
          title: title,
          content: content,
          category: _category,
          pinned: _pinned,
          createdAt: _note?.createdAt ?? now,
          updatedAt: now,
          imageCount: _blocks
              .where((b) => b.isImage && b.attachmentId != null)
              .length,
          drawingCount: _blocks
              .where((b) => b.isDrawing && b.attachmentId != null)
              .length,
        );
        _created = true;
      } catch (_) {
        failed = true;
        rethrow;
      }
    });

    if (!mounted) return !failed;
    if (!failed && _generation == savedGeneration) {
      _dirty = false;
    } else if (!failed && _dirty) {
      _debounce = Timer(const Duration(milliseconds: 550), () {
        if (mounted) unawaited(_saveNow());
      });
    }
    setState(() {});
    return !failed && _saveController.state != DndSaveState.error;
  }

  bool _isEmptyForPlaceholderCleanup() {
    if (_titleController.text.trim().isNotEmpty) return false;
    if (_derivedPlainText().trim().isNotEmpty) return false;
    for (final block in _blocks) {
      if (block.isText) continue;
      if (block.attachmentId != null) return false;
    }
    return true;
  }

  Future<void> _cleanupPlaceholderNoteIfEmpty() async {
    if (!_noteCreatedForMedia) return;
    if (!_isEmptyForPlaceholderCleanup()) return;
    final id = _note?.id;
    if (id == null) return;
    try {
      await widget.profileManager.deleteNote(id);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _note = null;
      _created = false;
      _noteCreatedForMedia = false;
      _dirty = false;
      _saveController.reset();
      if (_blocks.isEmpty) {
        _blocks.add(_newTextBlock(''));
      }
    });
  }

  Future<bool> _ensureNoteForMedia() async {
    if (_note?.id != null) return true;
    final wasCreated = _created;
    final ok = await _saveNow(forceCreate: true);
    if (!ok || _note?.id == null) return false;
    if (!wasCreated || !_created) {
      // A note was created just to host the media.
      _noteCreatedForMedia = true;
    }
    return true;
  }

  _InsertionPoint _captureInsertionPoint() {
    final key = _activeTextKey;
    if (key == null) return const _InsertionPoint();
    final index = _blocks.indexWhere((b) => b.key == key);
    if (index < 0 || !_blocks[index].isText) return const _InsertionPoint();
    final entry = _blocks[index];
    final offset = _activeTextOffset.clamp(0, entry.text.length);
    return _InsertionPoint(textKey: key, offset: offset);
  }

  void _focusAfterFrame(FocusNode? node) {
    if (node == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) node.requestFocus();
    });
  }

  void _insertMediaBlock(
    _BlockEntry media,
    _InsertionPoint point, {
    bool focusTrailingText = true,
  }) {
    final trailing = _newTextBlock('');
    int? focusIndex;
    if (point.textKey != null) {
      final index = _blocks.indexWhere((b) => b.key == point.textKey);
      if (index >= 0 && _blocks[index].isText) {
        final textEntry = _blocks[index];
        final offset = (point.offset ?? textEntry.text.length).clamp(
          0,
          textEntry.text.length,
        );
        if (textEntry.text.isEmpty) {
          _blocks.replaceRange(index, index + 1, [media, trailing]);
          focusIndex = index + 1;
          textEntry.dispose();
        } else if (offset <= 0) {
          _blocks.insert(index, media);
        } else if (offset >= textEntry.text.length) {
          _blocks.insertAll(index + 1, [media, trailing]);
          focusIndex = index + 2;
        } else {
          final before = textEntry.text.substring(0, offset);
          final after = textEntry.text.substring(offset);
          _setTextController(textEntry, before);
          final afterEntry = _newTextBlock(after);
          _blocks.insertAll(index + 1, [media, afterEntry]);
          focusIndex = index + 1;
        }
        if (focusIndex != null && focusTrailingText) {
          final targetIndex = focusIndex;
          setState(() {});
          if (trailing.controller != null && targetIndex < _blocks.length) {
            _focusAfterFrame(_blocks[targetIndex].focusNode);
          }
          return;
        }
        setState(() {});
        return;
      }
    }
    _blocks.add(media);
    _blocks.add(trailing);
    setState(() {});
    if (focusTrailingText) {
      _focusAfterFrame(trailing.focusNode);
    } else {
      trailing.dispose();
      if (_blocks.remove(trailing)) {
        // Keep the structure valid.
      }
    }
  }

  void _appendTextBlock() {
    final entry = _newTextBlock('');
    int insertAt = _blocks.length;
    if (_activeTextKey != null) {
      final activeIndex = _blocks.indexWhere((b) => b.key == _activeTextKey);
      if (activeIndex >= 0) insertAt = activeIndex + 1;
    }
    setState(() {
      _blocks.insert(insertAt, entry);
    });
    _activeTextKey = entry.key;
    _activeTextOffset = 0;
    _focusAfterFrame(entry.focusNode);
    _onChanged();
  }

  bool get _usesMobileImageChooser =>
      widget.mobileImagePicker ?? (Platform.isAndroid || Platform.isIOS);

  Future<String?> _pickGalleryImagePath() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    return picked?.path;
  }

  Future<String?> _pickDesktopImagePath() async {
    final picked = await FilePicker.pickFile(type: FileType.image);
    return picked?.path;
  }

  Future<String?> _pickCameraImagePath() async {
    try {
      var status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }
      if (!status.isGranted) {
        throw const NoteCameraPermissionDeniedException();
      }
      final picked = await ImagePicker().pickImage(source: ImageSource.camera);
      return picked?.path;
    } on NoteCameraPermissionDeniedException {
      rethrow;
    } catch (error) {
      if (error is PlatformException) {
        final code = error.code.toLowerCase();
        if (code.contains('permission') ||
            code.contains('camera_access_denied') ||
            code.contains('photo_access_denied')) {
          throw const NoteCameraPermissionDeniedException();
        }
      }
      throw const NoteCameraUnavailableException();
    }
  }

  Future<_NoteImagePickChoice?> _showImageSourceSheet() {
    return showModalBottomSheet<_NoteImagePickChoice>(
      context: context,
      sheetAnimationStyle: DndMotion.sheetAnimationStyle(context),
      showDragHandle: true,
      builder: (sheetContext) {
        final loc = AppLocalizations.of(sheetContext)!;
        final p = DndPalette.of(sheetContext);
        Widget option({
          required IconData icon,
          required String label,
          required _NoteImagePickChoice choice,
        }) {
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.gold.withValues(alpha: p.isDark ? 0.16 : 0.12),
                borderRadius: BorderRadius.circular(DndRadius.md),
              ),
              child: Icon(icon, color: p.gold, size: 22),
            ),
            title: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            onTap: () => Navigator.of(sheetContext).pop(choice),
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  loc.noteImageSourceTitle,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                option(
                  icon: Icons.photo_library_outlined,
                  label: loc.noteChooseFromGallery,
                  choice: _NoteImagePickChoice.gallery,
                ),
                const SizedBox(height: 4),
                option(
                  icon: Icons.photo_camera_outlined,
                  label: loc.noteTakePhoto,
                  choice: _NoteImagePickChoice.camera,
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(loc.abort),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _chooseImagePath() async {
    if (!_usesMobileImageChooser) {
      return await (widget.pickImagePath?.call() ?? _pickDesktopImagePath());
    }
    final choice = await _showImageSourceSheet();
    if (!mounted || choice == null) return null;
    switch (choice) {
      case _NoteImagePickChoice.gallery:
        return await (widget.pickImagePath?.call() ?? _pickGalleryImagePath());
      case _NoteImagePickChoice.camera:
        // The system camera backgrounds the app; make sure pending edits are
        // on disk before handing off. A failed save aborts the capture.
        final saved = await _saveNow();
        if (!mounted) return null;
        if (!saved) {
          showDndErrorSnackBar(
            context,
            AppLocalizations.of(context)!.operationFailed,
          );
          return null;
        }
        return await (widget.pickCameraPath?.call() ?? _pickCameraImagePath());
    }
  }

  Future<String?> _pickImagePathInteractively() async {
    try {
      return await _chooseImagePath();
    } on NoteCameraPermissionDeniedException {
      if (mounted) _showCameraIssue(permissionDenied: true);
      return null;
    } on NoteCameraUnavailableException {
      if (mounted) _showCameraIssue(permissionDenied: false);
      return null;
    } catch (_) {
      return null;
    }
  }

  void _showCameraIssue({required bool permissionDenied}) {
    final loc = AppLocalizations.of(context)!;
    if (permissionDenied) {
      showDndErrorSnackBar(
        context,
        loc.noteCameraPermissionDenied,
        actionLabel: loc.openSettings,
        onAction: () {
          unawaited(widget.openSettings?.call() ?? openAppSettings());
        },
      );
      return;
    }
    showDndErrorSnackBar(context, loc.noteCameraUnavailable);
  }

  bool _hasAnnotation(_BlockEntry entry) =>
      entry.isImage && entry.attachment?.hasAnnotation == true;

  Future<void> _addImage() async {
    if (_readOnly) return;
    final point = _captureInsertionPoint();
    final path = await _pickImagePathInteractively();
    if (!mounted) return;
    if (path == null || path.isEmpty) {
      return;
    }
    Uint8List bytes;
    try {
      bytes =
          await (widget.readImagePathBytes?.call(path) ??
              File(path).readAsBytes());
    } catch (_) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          AppLocalizations.of(context)!.noteImageInsertFailed,
        );
      }
      return;
    }
    if (!mounted) return;
    final fileName = path.replaceAll('\\', '/').split('/').last;
    final entry = _BlockEntry(
      key: _nextKey(),
      kind: NoteBlockKind.image,
      widthFactor: 1.0,
      pendingBytes: bytes,
      pendingFileName: fileName,
      processing: true,
    );
    _insertMediaBlock(entry, point);
    final ok = await _ensureNoteForMedia();
    if (!ok) {
      if (!mounted) return;
      setState(() {
        entry.processing = false;
        entry.imageFailed = true;
      });
      return;
    }
    unawaited(_processPendingImage(entry));
  }

  Future<void> _processPendingImage(_BlockEntry entry) async {
    final bytes = entry.pendingBytes;
    if (bytes == null) return;
    if (mounted) {
      setState(() {
        entry.processing = true;
        entry.imageFailed = false;
      });
    }
    try {
      // A retry after the first placeholder save failed still needs a real
      // note id before the attachment can be created.
      var noteId = _note?.id;
      if (noteId == null) {
        final ensured = await _ensureNoteForMedia();
        if (!mounted) return;
        if (!ensured) throw StateError('Note missing');
        if (!_blocks.contains(entry)) {
          await _cleanupPlaceholderNoteIfEmpty();
          return;
        }
        noteId = _note?.id;
        if (noteId == null) throw StateError('Note missing');
      }
      final processed = await (widget.imageProcessor ?? processNoteImage)(
        bytes,
      );
      if (!mounted) return;
      if (!_blocks.contains(entry)) return;
      final attachment = await widget.profileManager.addImageAttachment(
        noteId: noteId,
        image: processed,
        fileName: entry.pendingFileName ?? '',
      );
      if (!mounted) return;
      if (!_blocks.contains(entry)) {
        if (attachment.id != null) {
          await widget.profileManager.deleteUnusedAttachment(attachment.id!);
        }
        return;
      }
      setState(() {
        entry.attachmentId = attachment.id;
        entry.attachment = attachment;
        entry.pendingBytes = null;
        entry.pendingFileName = null;
        entry.processing = false;
        entry.imageFailed = false;
        entry.replacing = false;
      });
      _onChanged();
      await _saveNow();
    } catch (_) {
      if (!mounted) return;
      if (_blocks.contains(entry)) {
        setState(() {
          entry.processing = false;
          entry.imageFailed = true;
          entry.replacing = false;
        });
      }
    }
  }

  Future<void> _replaceImage(_BlockEntry entry) async {
    if (_readOnly) return;
    if (_hasAnnotation(entry)) {
      final loc = AppLocalizations.of(context)!;
      final confirmed = await showDndConfirmDialog(
        context,
        title: loc.noteReplaceImage,
        message: loc.noteReplaceAnnotatedImageConfirm,
        confirmLabel: loc.noteReplaceAction,
        cancelLabel: loc.abort,
        destructive: true,
      );
      if (confirmed != true || !mounted) return;
    }
    final path = await _pickImagePathInteractively();
    if (!mounted || path == null || path.isEmpty) return;
    Uint8List bytes;
    try {
      bytes =
          await (widget.readImagePathBytes?.call(path) ??
              File(path).readAsBytes());
    } catch (_) {
      if (mounted) {
        showDndErrorSnackBar(
          context,
          AppLocalizations.of(context)!.noteImageInsertFailed,
        );
      }
      return;
    }
    final oldAttachmentId = entry.attachmentId;
    final fileName = path.replaceAll('\\', '/').split('/').last;
    setState(() {
      entry.replacing = true;
      entry.processing = true;
      entry.pendingBytes = bytes;
      entry.pendingFileName = fileName;
    });
    try {
      final processed = await (widget.imageProcessor ?? processNoteImage)(
        bytes,
      );
      if (!mounted || !_blocks.contains(entry)) return;
      final noteId = _note?.id;
      if (noteId == null) throw StateError('Note missing');
      final attachment = await widget.profileManager.addImageAttachment(
        noteId: noteId,
        image: processed,
        fileName: fileName,
      );
      if (!mounted) return;
      setState(() {
        entry.attachmentId = attachment.id;
        entry.attachment = attachment;
        entry.widthFactor = entry.widthFactor.clamp(0.5, 1.0);
        entry.pendingBytes = null;
        entry.pendingFileName = null;
        entry.processing = false;
        entry.replacing = false;
        entry.imageFailed = false;
      });
      _onChanged();
      final saved = await _saveNow();
      if (saved && oldAttachmentId != null) {
        await widget.profileManager.deleteUnusedAttachment(oldAttachmentId);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        entry.processing = false;
        entry.replacing = false;
        entry.pendingBytes = null;
        entry.pendingFileName = null;
      });
      showDndErrorSnackBar(
        context,
        AppLocalizations.of(context)!.noteImageInsertFailed,
      );
    }
  }

  Future<void> _addDrawing() async {
    if (_readOnly) return;
    final point = _captureInsertionPoint();
    final ok = await _ensureNoteForMedia();
    if (!ok || !mounted) return;
    final noteId = _note?.id;
    if (noteId == null) return;
    final result = await DndNavigator.push<NoteDrawingEditorResult?>(
      context,
      (_) => NoteDrawingEditorPage(
        profileManager: widget.profileManager,
        noteId: noteId,
      ),
    );
    if (!mounted) return;
    if (result == null || result.attachment == null) {
      await _cleanupPlaceholderNoteIfEmpty();
      return;
    }
    final entry = _BlockEntry(
      key: _nextKey(),
      kind: NoteBlockKind.drawing,
      attachmentId: result.attachment!.id,
      attachment: result.attachment,
    );
    _insertMediaBlock(entry, point);
    _onChanged();
    await _saveNow();
  }

  Future<void> _editDrawing(_BlockEntry entry) async {
    if (_readOnly) return;
    final noteId = _note?.id;
    if (noteId == null) return;
    final result = await DndNavigator.push<NoteDrawingEditorResult?>(
      context,
      (_) => NoteDrawingEditorPage(
        profileManager: widget.profileManager,
        noteId: noteId,
        attachmentId: entry.attachmentId,
        initialDocument: entry.attachment?.drawing,
      ),
    );
    if (!mounted) return;
    if (result != null && result.attachment != null) {
      if (result.document.isEmpty) {
        await _removeBlock(entry);
        return;
      }
      setState(() {
        entry.attachmentId = result.attachment!.id;
        entry.attachment = result.attachment;
      });
      _onChanged();
      await _saveNow();
    }
  }

  bool _canAnnotateImage(_BlockEntry entry) =>
      entry.isImage &&
      !entry.processing &&
      !entry.imageFailed &&
      entry.attachment?.id != null &&
      entry.attachment?.localPath != null;

  Future<void> _annotateImage(
    _BlockEntry entry, {
    BuildContext? fromContext,
  }) async {
    if (_readOnly) return;
    final noteId = _note?.id;
    final attachment = entry.attachment;
    final path = attachment?.localPath;
    final attachmentId = attachment?.id;
    if (noteId == null ||
        attachment == null ||
        attachmentId == null ||
        path == null) {
      return;
    }
    final result = await DndNavigator.push<NoteDrawingEditorResult?>(
      fromContext ?? context,
      (_) => NoteDrawingEditorPage(
        profileManager: widget.profileManager,
        noteId: noteId,
        attachmentId: attachmentId,
        initialDocument: attachment.drawing,
        annotationImagePath: path,
        annotationImageWidth: attachment.width,
        annotationImageHeight: attachment.height,
      ),
    );
    if (!mounted || result?.attachment == null) return;
    setState(() {
      entry.attachment = result!.attachment;
    });
  }

  Future<void> _removeImageAnnotation(_BlockEntry entry) async {
    if (_readOnly || !_hasAnnotation(entry)) return;
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.noteRemoveAnnotationTitle,
      message: loc.noteRemoveAnnotationConfirm,
      confirmLabel: loc.noteRemoveAnnotation,
      cancelLabel: loc.abort,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final noteId = _note?.id;
    final attachmentId = entry.attachmentId;
    if (noteId == null || attachmentId == null) return;
    try {
      final updated = await widget.profileManager.saveImageAnnotation(
        noteId: noteId,
        attachmentId: attachmentId,
        document: null,
      );
      if (!mounted) return;
      setState(() {
        entry.attachment = updated;
      });
    } catch (_) {
      if (!mounted) return;
      showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Future<void> _requestRemoveBlock(_BlockEntry entry) async {
    if (_readOnly) return;
    final loc = AppLocalizations.of(context)!;
    if (_hasAnnotation(entry)) {
      final confirmed = await showDndConfirmDialog(
        context,
        title: loc.noteRemoveAnnotatedImageTitle,
        message: loc.noteRemoveAnnotatedImageConfirm,
        confirmLabel: loc.noteRemoveBlock,
        cancelLabel: loc.abort,
        destructive: true,
      );
      if (confirmed != true || !mounted) return;
    } else if (!entry.isText || entry.text.trim().isNotEmpty) {
      // Text blocks, images and drawings are permanently removed.
      final confirmed = await showDndConfirmDialog(
        context,
        title: loc.noteRemoveBlockTitle,
        message: loc.noteRemoveBlockConfirm,
        confirmLabel: loc.noteRemoveBlock,
        cancelLabel: loc.abort,
        destructive: true,
      );
      if (confirmed != true || !mounted) return;
    }
    await _removeBlock(entry);
  }

  Future<void> _removeBlock(_BlockEntry entry) async {
    if (_readOnly) return;
    final index = _blocks.indexOf(entry);
    if (index < 0) return;
    final attachmentId = entry.attachmentId;
    final wasMedia = !entry.isText;
    setState(() {
      _blocks.removeAt(index);
      if (_blocks.isEmpty) {
        _blocks.add(_newTextBlock(''));
      }
    });
    entry.dispose();
    if (attachmentId != null) {
      final saved = await _saveNow();
      if (saved) {
        await widget.profileManager.deleteUnusedAttachment(attachmentId);
      }
    } else {
      _onChanged();
      if (wasMedia) {
        await _cleanupPlaceholderNoteIfEmpty();
      }
    }
  }

  void _viewImage(_BlockEntry entry) {
    final initialPath = entry.attachment?.localPath;
    if (initialPath == null || !File(initialPath).existsSync()) return;
    showDndDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final loc = AppLocalizations.of(context)!;
            final attachment = entry.attachment;
            final path = attachment?.localPath ?? initialPath;
            final width = attachment?.width ?? 0;
            final height = attachment?.height ?? 0;
            final aspect = width > 0 && height > 0
                ? (width / height).clamp(0.2, 5.0).toDouble()
                : 4 / 3;
            final canAnnotate =
                !_readOnly &&
                attachment?.id != null &&
                attachment?.localPath != null &&
                File(path).existsSync() &&
                !entry.processing &&
                !entry.imageFailed;
            final hasAnnotation = attachment?.hasAnnotation == true;
            return GestureDetector(
              onTap: () => Navigator.of(dialogContext).pop(),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SafeArea(
                      top: false,
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 5,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: aspect,
                            child: NoteImageView(
                              path: path,
                              annotation: attachment?.drawing,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white70,
                                  size: 48,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (canAnnotate)
                              TextButton.icon(
                                key: const ValueKey('note-viewer-annotate'),
                                onPressed: () async {
                                  await _annotateImage(
                                    entry,
                                    fromContext: dialogContext,
                                  );
                                  if (context.mounted) {
                                    setDialogState(() {});
                                  }
                                },
                                icon: Icon(
                                  hasAnnotation
                                      ? Icons.edit_rounded
                                      : Icons.brush_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  hasAnnotation
                                      ? loc.noteEditAnnotation
                                      : loc.noteAnnotateImage,
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: Colors.black45,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: loc.close,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black45,
                              ),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                              ),
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _onReorder(int oldIndex, int newIndex) {
    if (_readOnly) return;
    setState(() {
      final entry = _blocks.removeAt(oldIndex);
      _blocks.insert(newIndex, entry);
    });
    _onChanged();
  }

  Future<void> _handleBack() async {
    if (_popping) return;
    _popping = true;
    final saved = await _saveNow();
    if (!mounted) return;
    if (!saved) {
      final loc = AppLocalizations.of(context)!;
      final discard = await showDndConfirmDialog(
        context,
        title: loc.saveFailed,
        message: loc.noteUnsavedChangesMessage,
        confirmLabel: loc.discard,
        cancelLabel: loc.keepEditing,
        destructive: true,
      );
      if (!mounted) return;
      if (discard != true) {
        _popping = false;
        return;
      }
      _debounce?.cancel();
      if (_noteCreatedForMedia && _isEmptyForPlaceholderCleanup()) {
        await _cleanupPlaceholderNoteIfEmpty();
      }
      if (!mounted) return;
      Navigator.of(context).pop(_created && _note != null);
      return;
    }
    if (_noteCreatedForMedia && _isEmptyForPlaceholderCleanup()) {
      await _cleanupPlaceholderNoteIfEmpty();
    }
    if (!mounted) return;
    Navigator.of(context).pop(_created && _note != null);
  }

  Future<void> _togglePin() async {
    final next = !_pinned;
    setState(() => _pinned = next);
    if (!_created || _note?.id == null) {
      if (mounted) setState(() {});
      return;
    }
    try {
      await widget.profileManager.setNotePinned(id: _note!.id!, pinned: next);
      _note = _note!.copyWith(pinned: next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _pinned = !next);
      showDndErrorSnackBar(
        context,
        AppLocalizations.of(context)!.operationFailed,
      );
    }
  }

  Future<void> _deleteNote() async {
    if (!_created || _note?.id == null) {
      if (mounted) Navigator.of(context).pop(_created);
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final images = _blocks
        .where((b) => b.isImage && b.attachmentId != null)
        .length;
    final drawings = _blocks
        .where((b) => b.isDrawing && b.attachmentId != null)
        .length;
    final rawTitle = _note?.title ?? _titleController.text.trim();
    final title = rawTitle.trim().isEmpty ? loc.untitledNote : rawTitle.trim();
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deleteNote,
      message: images == 0 && drawings == 0
          ? loc.deleteNoteConfirm
          : loc.deleteNoteMediaConfirm(title, images, drawings),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    _debounce?.cancel();
    _deleted = true;
    try {
      await widget.profileManager.deleteNote(_note!.id!);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      _deleted = false;
      if (!mounted) return;
      showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  Widget _buildTextBlock(
    BuildContext context,
    _BlockEntry entry,
    int index,
    AppLocalizations loc,
    DndPalette p, {
    required bool isPrimary,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border),
      ),
      child: Stack(
        children: [
          TextField(
            key: ValueKey(
              isPrimary
                  ? 'note-content-field'
                  : 'note-content-field-${entry.key}',
            ),
            controller: entry.controller,
            focusNode: entry.focusNode,
            readOnly: _readOnly,
            onChanged: (value) {
              entry.text = value;
              _activeTextKey = entry.key;
              _activeTextOffset =
                  entry.controller?.selection.extentOffset ?? value.length;
              _onChanged();
            },
            onTap: () {
              _activeTextKey = entry.key;
              final sel = entry.controller?.selection;
              _activeTextOffset = sel != null && sel.isValid
                  ? sel.extentOffset
                  : entry.text.length;
            },
            maxLines: null,
            minLines: 3,
            keyboardType: TextInputType.multiline,
            textAlignVertical: TextAlignVertical.top,
            decoration: InputDecoration(
              hintText: !_readOnly && isPrimary ? loc.noteContentHint : null,
              border: InputBorder.none,
              contentPadding: EdgeInsets.fromLTRB(
                12,
                12,
                _readOnly ? 12 : 64,
                12,
              ),
            ),
          ),
          if (!_readOnly)
            Positioned(
              top: 2,
              right: 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: loc.reorderNoteBlock,
                    child: ReorderableDragStartListener(
                      index: index,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          size: 18,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                    padding: EdgeInsets.zero,
                    tooltip: loc.moreActions,
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      size: 19,
                      color: p.textSecondary,
                    ),
                    onSelected: (value) {
                      if (value == 'remove') {
                        unawaited(_requestRemoveBlock(entry));
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(loc.noteRemoveBlock),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImageContent(
    BuildContext context,
    _BlockEntry entry,
    AppLocalizations loc,
    DndPalette p,
  ) {
    if (entry.processing && entry.pendingBytes != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(entry.pendingBytes!, fit: BoxFit.contain),
          ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DndCircularProgressIndicator(size: DndSpinnerSize.medium),
                const SizedBox(height: 8),
                Text(
                  loc.noteImageLoading,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Inter',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (entry.imageFailed) {
      return Container(
        color: p.surfaceAlt,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.broken_image_outlined, color: p.error, size: 28),
            const SizedBox(height: 6),
            Text(
              loc.noteImageInsertFailed,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            if (!_readOnly)
              Wrap(
                spacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (entry.pendingBytes != null)
                    TextButton(
                      onPressed: () => unawaited(_processPendingImage(entry)),
                      child: Text(loc.retry),
                    ),
                  TextButton(
                    onPressed: () => unawaited(_requestRemoveBlock(entry)),
                    child: Text(loc.noteRemoveBlock),
                  ),
                ],
              ),
          ],
        ),
      );
    }
    final path = entry.attachment?.localPath;
    if (path == null || !File(path).existsSync()) {
      return Container(
        color: p.surfaceAlt,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              color: p.textMuted,
              size: 28,
            ),
            const SizedBox(height: 6),
            Text(
              loc.noteImageUnavailable,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: p.textSecondary,
              ),
            ),
            if (!_readOnly) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => unawaited(_replaceImage(entry)),
                child: Text(loc.noteReplaceImage),
              ),
            ],
          ],
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        NoteImageView(
          path: path,
          annotation: entry.attachment?.drawing,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Container(
            color: p.surfaceAlt,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: p.textMuted,
                size: 28,
              ),
            ),
          ),
        ),
        if (entry.processing)
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.35),
            child: const Center(
              child: DndCircularProgressIndicator(size: DndSpinnerSize.medium),
            ),
          ),
      ],
    );
  }

  Widget _buildMediaBlock(
    BuildContext context,
    _BlockEntry entry,
    int index,
    AppLocalizations loc,
    DndPalette p,
  ) {
    final attachment = entry.attachment;
    final aspect = entry.isImage
        ? ((attachment?.width ?? 4) / (attachment?.height ?? 3)).clamp(0.2, 5.0)
        : (attachment?.drawing?.aspectRatio ?? 4 / 3);
    final preview = entry.isImage
        ? _buildImageContent(context, entry, loc, p)
        : (attachment?.drawing == null
              ? Container(
                  color: p.surfaceAlt,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.broken_image_outlined,
                        color: p.textMuted,
                        size: 28,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        loc.noteDrawingUnavailable,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              : NoteDrawingView(
                  document: attachment!.drawing,
                  showBorder: false,
                ));
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(DndRadius.md),
        border: Border.all(color: p.border),
      ),
      padding: EdgeInsets.fromLTRB(10, _readOnly ? 10 : 4, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_readOnly)
            Row(
              children: [
                Semantics(
                  label: loc.reorderNoteBlock,
                  child: ReorderableDragStartListener(
                    index: index,
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        size: 18,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                if (entry.isDrawing && attachment?.drawing != null)
                  IconButton(
                    tooltip: loc.noteEditDrawing,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.edit_rounded, size: 19, color: p.gold),
                    onPressed: () => unawaited(_editDrawing(entry)),
                  ),
                if (entry.isImage &&
                    attachment?.hasAnnotation == true &&
                    _canAnnotateImage(entry))
                  IconButton(
                    tooltip: loc.noteEditAnnotation,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.edit_rounded, size: 19, color: p.gold),
                    onPressed: () => unawaited(_annotateImage(entry)),
                  ),
                PopupMenuButton<String>(
                  popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                  padding: EdgeInsets.zero,
                  tooltip: loc.moreActions,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    size: 20,
                    color: p.textSecondary,
                  ),
                  onSelected: (value) {
                    if (value == 'replace') {
                      unawaited(_replaceImage(entry));
                    } else if (value == 'annotate') {
                      unawaited(_annotateImage(entry));
                    } else if (value == 'remove_annotation') {
                      unawaited(_removeImageAnnotation(entry));
                    } else if (value == 'remove') {
                      unawaited(_requestRemoveBlock(entry));
                    } else if (value == 'size_0.5') {
                      setState(() => entry.widthFactor = 0.5);
                      _onChanged();
                    } else if (value == 'size_0.75') {
                      setState(() => entry.widthFactor = 0.75);
                      _onChanged();
                    } else if (value == 'size_1.0') {
                      setState(() => entry.widthFactor = 1.0);
                      _onChanged();
                    } else if (value == 'edit') {
                      unawaited(_editDrawing(entry));
                    }
                  },
                  itemBuilder: (context) => [
                    if (entry.isImage) ...[
                      CheckedPopupMenuItem(
                        value: 'size_0.5',
                        checked: (entry.widthFactor - 0.5).abs() < 0.01,
                        child: Text(loc.noteSizeSmall),
                      ),
                      CheckedPopupMenuItem(
                        value: 'size_0.75',
                        checked: (entry.widthFactor - 0.75).abs() < 0.01,
                        child: Text(loc.noteSizeMedium),
                      ),
                      CheckedPopupMenuItem(
                        value: 'size_1.0',
                        checked: (entry.widthFactor - 1.0).abs() < 0.01,
                        child: Text(loc.noteSizeFull),
                      ),
                      const PopupMenuDivider(),
                      if (_canAnnotateImage(entry))
                        PopupMenuItem(
                          value: 'annotate',
                          child: Text(
                            attachment?.hasAnnotation == true
                                ? loc.noteEditAnnotation
                                : loc.noteAnnotateImage,
                          ),
                        ),
                      if (_hasAnnotation(entry))
                        PopupMenuItem(
                          value: 'remove_annotation',
                          child: Text(loc.noteRemoveAnnotation),
                        ),
                      PopupMenuItem(
                        value: 'replace',
                        child: Text(loc.noteReplaceImage),
                      ),
                    ],
                    if (entry.isDrawing)
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(loc.noteEditDrawing),
                      ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text(
                        loc.noteRemoveBlock,
                        style: TextStyle(color: p.error),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth * entry.widthFactor;
              final child = ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AspectRatio(aspectRatio: aspect, child: preview),
              );
              return Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: width,
                  child: GestureDetector(
                    onTap: entry.isImage
                        ? () => _viewImage(entry)
                        : (_readOnly
                              ? null
                              : () => unawaited(_editDrawing(entry))),
                    child: child,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
  ) {
    Widget action({
      required IconData icon,
      required String label,
      required VoidCallback? onTap,
    }) {
      return Expanded(
        child: Tooltip(
          message: label,
          child: TextButton(
            onPressed: _readOnly ? null : onTap,
            style: TextButton.styleFrom(
              foregroundColor: p.gold,
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return DndFooterBar(
      maxWidth: 900,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      color: p.surface,
      borderColor: p.border,
      child: Row(
        children: [
          action(
            icon: Icons.notes_rounded,
            label: loc.noteAddText,
            onTap: _appendTextBlock,
          ),
          action(
            icon: Icons.image_outlined,
            label: loc.noteAddImage,
            onTap: () => unawaited(_addImage()),
          ),
          action(
            icon: Icons.brush_rounded,
            label: loc.noteAddDrawing,
            onTap: () => unawaited(_addDrawing()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem<String>(value: '', child: Text(loc.noCategory)),
      for (final category in NoteCategories.all)
        DropdownMenuItem<String>(
          value: category,
          child: Text(_categoryLabel(loc, category)),
        ),
    ];
    final firstTextKey = _blocks.where((b) => b.isText).isNotEmpty
        ? _blocks.firstWhere((b) => b.isText).key
        : null;
    final showActionBar =
        !_loadingDocument && !_documentLoadFailed && !_readOnly;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack());
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: _created ? loc.editNote : loc.newNote,
          iconAsset: 'assets/icons/entity/book.svg',
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(Icons.arrow_back_rounded, color: p.gold),
            onPressed: _handleBack,
          ),
          actions: [
            if (!_readOnly) ...[
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Center(
                  child: DndAutoSaveIndicator(controller: _saveController),
                ),
              ),
              IconButton(
                tooltip: _pinned ? loc.unpinNote : loc.pinNote,
                icon: Icon(
                  _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  color: _pinned ? p.gold : p.textSecondary,
                ),
                onPressed: _togglePin,
              ),
              if (_created)
                IconButton(
                  tooltip: loc.deleteNote,
                  icon: Icon(Icons.delete_outline_rounded, color: p.error),
                  onPressed: _deleteNote,
                ),
            ],
          ],
        ),
        body: DndBackdrop(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      children: [
                        if (_readOnly)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: Container(
                              key: const ValueKey('note-readonly-banner'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: p.surfaceAlt.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(
                                  DndRadius.md,
                                ),
                                border: Border.all(color: p.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 16,
                                    color: p.gold,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      loc.noteReadOnlyBanner,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12.5,
                                        height: 1.35,
                                        fontWeight: FontWeight.w500,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            _readOnly ? 10 : 14,
                            16,
                            0,
                          ),
                          child: TextField(
                            key: const ValueKey('note-title-field'),
                            controller: _titleController,
                            enabled: !_documentLoadFailed,
                            readOnly: _readOnly,
                            onChanged: _readOnly || _documentLoadFailed
                                ? null
                                : (_) => _onChanged(),
                            textInputAction: TextInputAction.next,
                            style: Theme.of(context).textTheme.titleLarge,
                            decoration: InputDecoration(
                              hintText: _readOnly ? null : loc.noteTitleHint,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  DndRadius.md,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_readOnly)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: InputDecorator(
                              key: const ValueKey('note-category-readonly'),
                              decoration: InputDecoration(
                                labelText: loc.noteCategory,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    DndRadius.md,
                                  ),
                                ),
                              ),
                              child: Text(
                                _category == null
                                    ? loc.noCategory
                                    : _categoryLabel(loc, _category!),
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: DndDropdownButtonFormField<String>(
                              key: const ValueKey('note-category-field'),
                              initialValue: _category ?? '',
                              dropdownColor: p.cardElevated,
                              decoration: InputDecoration(
                                labelText: loc.noteCategory,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    DndRadius.md,
                                  ),
                                ),
                              ),
                              items: items,
                              onChanged: _documentLoadFailed
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _category =
                                            value == null || value.isEmpty
                                            ? null
                                            : value;
                                      });
                                      _onChanged();
                                    },
                            ),
                          ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: _loadingDocument
                              ? const DndLoadingState()
                              : _documentLoadFailed
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        DndIconBadge(
                                          asset: DndIcons.hazard,
                                          size: 64,
                                          iconSize: 32,
                                          color: p.error,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          loc.noteLoadFailedTitle,
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          loc.noteLoadFailedMessage,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 13.5,
                                            height: 1.45,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        DndPrimaryButton(
                                          label: loc.retry,
                                          onPressed: _retryLoadDocument,
                                        ),
                                        const SizedBox(height: 10),
                                        TextButton(
                                          onPressed: _continueDocumentReadOnly,
                                          child: Text(loc.noteLoadReadOnly),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : ReorderableListView.builder(
                                  padding: DndInsets.resolve(
                                    context,
                                    const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                    includeBottom: !showActionBar,
                                  ),
                                  buildDefaultDragHandles: false,
                                  itemCount: _blocks.length,
                                  onReorderItem: _readOnly
                                      ? (_, _) {}
                                      : _onReorder,
                                  itemBuilder: (context, index) {
                                    final entry = _blocks[index];
                                    return Padding(
                                      key: ValueKey(entry.key),
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: entry.isText
                                          ? _buildTextBlock(
                                              context,
                                              entry,
                                              index,
                                              loc,
                                              p,
                                              isPrimary:
                                                  entry.key == firstTextKey,
                                            )
                                          : _buildMediaBlock(
                                              context,
                                              entry,
                                              index,
                                              loc,
                                              p,
                                            ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (showActionBar) _buildActionBar(context, loc, p),
            ],
          ),
        ),
      ),
    );
  }
}

String _categoryLabel(AppLocalizations loc, String category) {
  switch (category) {
    case NoteCategories.general:
      return loc.noteCategoryGeneral;
    case NoteCategories.quest:
      return loc.noteCategoryQuest;
    case NoteCategories.npc:
      return loc.noteCategoryNpc;
    case NoteCategories.location:
      return loc.noteCategoryLocation;
    case NoteCategories.lore:
      return loc.noteCategoryLore;
    case NoteCategories.session:
      return loc.noteCategorySession;
    case NoteCategories.items:
      return loc.noteCategoryItems;
    case NoteCategories.misc:
      return loc.noteCategoryMisc;
    default:
      return loc.noteCategoryMisc;
  }
}
