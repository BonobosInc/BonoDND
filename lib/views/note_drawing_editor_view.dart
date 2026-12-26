import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dnd/classes/character_data_source.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/note_drawing_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NoteDrawingEditorResult {
  final NoteAttachment? attachment;
  final NoteDrawingDocument document;

  const NoteDrawingEditorResult({
    required this.attachment,
    required this.document,
  });
}

class NoteDrawingEditorPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final int noteId;
  final int? attachmentId;
  final NoteDrawingDocument? initialDocument;

  /// When set, the editor annotates this image instead of a parchment drawing.
  final String? annotationImagePath;
  final int annotationImageWidth;
  final int annotationImageHeight;

  const NoteDrawingEditorPage({
    super.key,
    required this.profileManager,
    required this.noteId,
    this.attachmentId,
    this.initialDocument,
    this.annotationImagePath,
    this.annotationImageWidth = 0,
    this.annotationImageHeight = 0,
  });

  @override
  State<NoteDrawingEditorPage> createState() => _NoteDrawingEditorPageState();
}

enum _DrawingTool { pen, eraser }

const List<int> _drawingPalette = [
  0xFF201A15, // ink
  0xFF5C6670, // slate
  0xFFB33A3A, // red
  0xFFD9772A, // orange
  0xFFC5A45B, // gold
  0xFF3E7D4C, // green
  0xFF2F7E86, // teal
  0xFF3B6FB6, // blue
  0xFF7048A8, // purple
  0xFF8A5A3C, // brown
  0xFFF7F1E3, // light cream / white
];

const List<double> _penSizes = [0.004, 0.008, 0.016, 0.026];
const String _annotationHintSeenKey = 'note_annotation_hint_seen_v1';

class _NoteDrawingEditorPageState extends State<NoteDrawingEditorPage>
    with WidgetsBindingObserver {
  NoteDrawingDocument? _document;
  int? _attachmentId;
  NoteAttachment? _lastSavedAttachment;
  final List<List<NoteStroke>> _undoStack = [];
  final List<List<NoteStroke>> _redoStack = [];
  _DrawingTool _tool = _DrawingTool.pen;
  int _color = noteDrawingInkColor.toARGB32();
  double _strokeWidth = _penSizes[1];
  NoteStroke? _activeStroke;
  int? _activePointer;
  Timer? _saveTimer;
  Future<bool>? _saveInFlight;
  bool _dirty = false;
  bool _popping = false;
  bool _saveError = false;
  bool _hasSavedOnce = false;

  // Annotation viewport transform and gestures.
  double _zoom = 1.0;
  Offset _pan = Offset.zero;
  final Map<int, Offset> _touchPoints = {};
  int? _pinchFirstId;
  int? _pinchSecondId;
  double _pinchStartDistance = 1;
  double _pinchStartZoom = 1;
  Offset _pinchStartPan = Offset.zero;
  Offset _pinchStartFocal = Offset.zero;
  bool _suppressTouchDrawing = false;
  int? _panPointer;
  Offset _lastPanLocal = Offset.zero;
  int? _trackpadPointer;
  double _trackpadLastScale = 1;
  ui.PointerDeviceKind? _activePointerKind;

  // First-run gesture hint.
  bool _showHint = false;
  Timer? _hintTimer;

  bool get _isAnnotation => widget.annotationImagePath != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attachmentId = widget.attachmentId;
    _document = widget.initialDocument;
    if (_document != null && _document!.strokes.isNotEmpty) {
      _hasSavedOnce = true;
    }
    if (_isAnnotation) {
      unawaited(_maybeShowAnnotationHint());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _hintTimer?.cancel();
    super.dispose();
  }

  Future<void> _maybeShowAnnotationHint() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_annotationHintSeenKey) == true) return;
      await prefs.setBool(_annotationHintSeenKey, true);
      if (!mounted) return;
      setState(() => _showHint = true);
      _hintTimer = Timer(const Duration(seconds: 6), _dismissHint);
    } catch (_) {
      // Missing preferences storage should never prevent annotating.
    }
  }

  void _dismissHint() {
    _hintTimer?.cancel();
    _hintTimer = null;
    if (_showHint && mounted) {
      setState(() => _showHint = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_dirty) {
        unawaited(_saveNow());
      }
    }
  }

  void _markDirtyAndScheduleSave() {
    _dirty = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 450), () {
      if (mounted) unawaited(_saveNow());
    });
  }

  Future<bool> _saveNow() async {
    _saveTimer?.cancel();
    _saveTimer = null;
    if (_saveInFlight != null) {
      await _saveInFlight;
      if (!_dirty) return !_saveError;
      return _saveNow();
    }
    final doc = _document;
    if (doc == null) return true;
    if (_isAnnotation) {
      if (doc.isEmpty && !_hasSavedOnce) {
        _dirty = false;
        return true;
      }
      if (!_dirty) return true;
    } else {
      if (doc.isEmpty && _attachmentId == null) {
        _dirty = false;
        return true;
      }
      if (!_dirty && _attachmentId != null && _hasSavedOnce) {
        return true;
      }
    }
    final future = _persistDocument(doc);
    _saveInFlight = future;
    try {
      return await future;
    } finally {
      _saveInFlight = null;
    }
  }

  Future<bool> _persistDocument(NoteDrawingDocument doc) async {
    try {
      if (_isAnnotation) {
        final annotationId = _attachmentId;
        if (annotationId == null) {
          throw StateError('Image attachment missing');
        }
        final annotation = doc.isEmpty ? null : doc;
        final attachment = await widget.profileManager.saveImageAnnotation(
          noteId: widget.noteId,
          attachmentId: annotationId,
          document: annotation,
        );
        _lastSavedAttachment = attachment;
        _hasSavedOnce = annotation != null;
        _dirty = false;
        _saveError = false;
        if (mounted) setState(() {});
        return true;
      }
      final attachment = await widget.profileManager.saveDrawingAttachment(
        noteId: widget.noteId,
        attachmentId: _attachmentId,
        document: doc,
      );
      _attachmentId = attachment.id ?? _attachmentId;
      _lastSavedAttachment = attachment;
      _hasSavedOnce = true;
      _dirty = false;
      _saveError = false;
      if (mounted) setState(() {});
      return true;
    } catch (_) {
      _saveError = true;
      if (mounted) setState(() {});
      return false;
    }
  }

  Future<void> _handleBack() async {
    if (_popping) return;
    _popping = true;
    final ok = await _saveNow();
    if (!mounted) return;
    if (!ok) {
      _popping = false;
      final loc = AppLocalizations.of(context)!;
      showDndErrorSnackBar(
        context,
        _isAnnotation
            ? loc.noteAnnotationSaveFailed
            : loc.noteDrawingSaveFailed,
      );
      return;
    }
    final doc = _document;
    if (_isAnnotation) {
      final attachment = _lastSavedAttachment;
      if (doc == null || attachment == null) {
        Navigator.of(context).pop<NoteDrawingEditorResult?>(null);
        return;
      }
      Navigator.of(context).pop<NoteDrawingEditorResult?>(
        NoteDrawingEditorResult(attachment: attachment, document: doc),
      );
      return;
    }
    if (doc == null) {
      Navigator.of(context).pop<NoteDrawingEditorResult?>(null);
      return;
    }
    if (doc.isEmpty && _attachmentId == null) {
      Navigator.of(context).pop<NoteDrawingEditorResult?>(null);
      return;
    }
    Navigator.of(context).pop<NoteDrawingEditorResult?>(
      NoteDrawingEditorResult(attachment: _lastSavedAttachment, document: doc),
    );
  }

  void _ensureDocument(Size size) {
    if (_document != null) return;
    if (_isAnnotation) {
      final width = widget.annotationImageWidth > 0
          ? widget.annotationImageWidth.toDouble()
          : 1200.0;
      final height = widget.annotationImageHeight > 0
          ? widget.annotationImageHeight.toDouble()
          : 900.0;
      _document = NoteDrawingDocument(canvasWidth: width, canvasHeight: height);
      return;
    }
    _document = NoteDrawingDocument.forViewport(
      SizeLike(size.width, size.height),
    );
  }

  NoteDrawingPoint _toCanvasPoint(
    Offset local,
    Size canvasSize,
    NoteDrawingDocument doc,
  ) {
    final x = (local.dx / canvasSize.width) * doc.canvasWidth;
    final y = (local.dy / canvasSize.height) * doc.canvasHeight;
    return NoteDrawingPoint(
      x.clamp(0.0, doc.canvasWidth).toDouble(),
      y.clamp(0.0, doc.canvasHeight).toDouble(),
    );
  }

  Size _fitSize(Size viewport, NoteDrawingDocument doc) {
    if (viewport.width <= 0 ||
        viewport.height <= 0 ||
        doc.canvasWidth <= 0 ||
        doc.canvasHeight <= 0) {
      return Size.zero;
    }
    final fit = math.min(
      viewport.width / doc.canvasWidth,
      viewport.height / doc.canvasHeight,
    );
    return Size(doc.canvasWidth * fit, doc.canvasHeight * fit);
  }

  Offset _clampAnnotationPan(
    Size viewport,
    NoteDrawingDocument doc,
    double zoom,
    Offset pan,
  ) {
    final fit = _fitSize(viewport, doc);
    final maxX = math.max(0.0, (fit.width * zoom - viewport.width) / 2);
    final maxY = math.max(0.0, (fit.height * zoom - viewport.height) / 2);
    return Offset(
      pan.dx.clamp(-maxX, maxX).toDouble(),
      pan.dy.clamp(-maxY, maxY).toDouble(),
    );
  }

  Rect _annotationCanvasRect(Size viewport, NoteDrawingDocument doc) {
    final fit = _fitSize(viewport, doc);
    final width = fit.width * _zoom;
    final height = fit.height * _zoom;
    final pan = _clampAnnotationPan(viewport, doc, _zoom, _pan);
    final left = (viewport.width - width) / 2 + pan.dx;
    final top = (viewport.height - height) / 2 + pan.dy;
    return Rect.fromLTWH(left, top, width, height);
  }

  NoteDrawingPoint? _pointerDownPoint(
    Offset local,
    Size canvasSize,
    NoteDrawingDocument doc, {
    Size? viewport,
  }) {
    if (viewport != null) {
      final rect = _annotationCanvasRect(viewport, doc);
      if (rect.width <= 0 || rect.height <= 0 || !rect.contains(local)) {
        return null;
      }
      return _toCanvasPoint(local - rect.topLeft, rect.size, doc);
    }
    return _toCanvasPoint(local, canvasSize, doc);
  }

  NoteDrawingPoint _pointerMovePoint(
    Offset local,
    Size canvasSize,
    NoteDrawingDocument doc, {
    Size? viewport,
  }) {
    if (viewport != null) {
      final rect = _annotationCanvasRect(viewport, doc);
      return _toCanvasPoint(local - rect.topLeft, rect.size, doc);
    }
    return _toCanvasPoint(local, canvasSize, doc);
  }

  void _onPointerDown(
    PointerDownEvent event,
    Size canvasSize,
    NoteDrawingDocument doc, {
    Size? viewport,
  }) {
    if (_activePointer != null) return;
    if (event.kind == ui.PointerDeviceKind.mouse &&
        event.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_saveInFlight != null) {
      // Strokes stay in memory and are queued for the next autosave.
    }
    final point = _pointerDownPoint(
      event.localPosition,
      canvasSize,
      doc,
      viewport: viewport,
    );
    if (point == null) return;
    setState(() {
      _activePointer = event.pointer;
      _activePointerKind = event.kind;
      _activeStroke = NoteStroke(
        width: NoteDrawingDocument.clampWidth(_strokeWidth),
        color: _tool == _DrawingTool.eraser
            ? noteDrawingInkColor.toARGB32()
            : _color,
        erase: _tool == _DrawingTool.eraser,
        points: [point],
      );
    });
  }

  void _onPointerMove(
    PointerMoveEvent event,
    Size canvasSize,
    NoteDrawingDocument doc, {
    Size? viewport,
  }) {
    if (_activePointer != event.pointer || _activeStroke == null) return;
    final point = _pointerMovePoint(
      event.localPosition,
      canvasSize,
      doc,
      viewport: viewport,
    );
    final points = _activeStroke!.points;
    final last = points.last;
    final minDistance = doc.canvasWidth * 0.0015;
    final distance = NoteDrawingDocument.normalizedDistance(
      last.x,
      last.y,
      point.x,
      point.y,
    );
    if (distance < minDistance) return;
    setState(() {
      _activeStroke = NoteStroke(
        width: _activeStroke!.width,
        color: _activeStroke!.color,
        erase: _activeStroke!.erase,
        points: [...points, point],
      );
    });
  }

  void _finishStroke(int pointer) {
    if (_activePointer != pointer) return;
    final stroke = _activeStroke;
    final doc = _document;
    if (stroke == null || doc == null || stroke.points.isEmpty || !mounted) {
      setState(() {
        _activePointer = null;
        _activePointerKind = null;
        _activeStroke = null;
      });
      return;
    }
    setState(() {
      _undoStack.add(List<NoteStroke>.of(doc.strokes));
      if (_undoStack.length > 60) _undoStack.removeAt(0);
      _redoStack.clear();
      _document = doc.copyWith(strokes: [...doc.strokes, stroke]);
      _activeStroke = null;
      _activePointer = null;
      _activePointerKind = null;
    });
    _markDirtyAndScheduleSave();
  }

  void _cancelActiveStroke() {
    if (_activePointer == null && _activeStroke == null) return;
    if (!mounted) return;
    setState(() {
      _activePointer = null;
      _activePointerKind = null;
      _activeStroke = null;
    });
  }

  bool _isStylusKind(ui.PointerDeviceKind kind) =>
      kind == ui.PointerDeviceKind.stylus ||
      kind == ui.PointerDeviceKind.invertedStylus;

  void _zoomAnnotationAt(
    Offset focal,
    double factor,
    Size viewport,
    NoteDrawingDocument doc,
  ) {
    final newZoom = (_zoom * factor).clamp(1.0, 5.0).toDouble();
    if ((newZoom - _zoom).abs() < 0.0001) return;
    final rect = _annotationCanvasRect(viewport, doc);
    if (rect.width <= 0 || rect.height <= 0) return;
    final nx = (focal.dx - rect.left) / rect.width;
    final ny = (focal.dy - rect.top) / rect.height;
    final fit = _fitSize(viewport, doc);
    final newWidth = fit.width * newZoom;
    final newHeight = fit.height * newZoom;
    final desiredPan = Offset(
      focal.dx - nx * newWidth - (viewport.width - newWidth) / 2,
      focal.dy - ny * newHeight - (viewport.height - newHeight) / 2,
    );
    setState(() {
      _zoom = newZoom;
      _pan = _clampAnnotationPan(viewport, doc, newZoom, desiredPan);
    });
    _dismissHint();
  }

  void _panAnnotationBy(Offset delta, Size viewport, NoteDrawingDocument doc) {
    if (delta == Offset.zero) return;
    final next = _clampAnnotationPan(viewport, doc, _zoom, _pan + delta);
    if (next == _pan) return;
    setState(() => _pan = next);
    _dismissHint();
  }

  void _beginPinch(Size viewport, NoteDrawingDocument doc) {
    final ids = _touchPoints.keys.toList();
    if (ids.length < 2) return;
    final first = ids[0];
    final second = ids[1];
    final p1 = _touchPoints[first]!;
    final p2 = _touchPoints[second]!;
    _pinchFirstId = first;
    _pinchSecondId = second;
    _pinchStartDistance = math.max((p2 - p1).distance, 1e-3);
    _pinchStartFocal = (p1 + p2) / 2;
    _pinchStartZoom = _zoom;
    _pinchStartPan = _pan;
  }

  void _updatePinch(Size viewport, NoteDrawingDocument doc) {
    final first = _pinchFirstId;
    final second = _pinchSecondId;
    if (first == null || second == null) return;
    final p1 = _touchPoints[first];
    final p2 = _touchPoints[second];
    if (p1 == null || p2 == null) return;
    final distance = math.max((p2 - p1).distance, 1e-3);
    final focal = (p1 + p2) / 2;
    final newZoom = (_pinchStartZoom * distance / _pinchStartDistance)
        .clamp(1.0, 5.0)
        .toDouble();
    final fit = _fitSize(viewport, doc);
    if (fit.width <= 0 || fit.height <= 0) return;
    final startWidth = fit.width * _pinchStartZoom;
    final startHeight = fit.height * _pinchStartZoom;
    final startLeft = (viewport.width - startWidth) / 2 + _pinchStartPan.dx;
    final startTop = (viewport.height - startHeight) / 2 + _pinchStartPan.dy;
    final nx = (_pinchStartFocal.dx - startLeft) / startWidth;
    final ny = (_pinchStartFocal.dy - startTop) / startHeight;
    final newWidth = fit.width * newZoom;
    final newHeight = fit.height * newZoom;
    final desiredPan = Offset(
      focal.dx - nx * newWidth - (viewport.width - newWidth) / 2,
      focal.dy - ny * newHeight - (viewport.height - newHeight) / 2,
    );
    setState(() {
      _zoom = newZoom;
      _pan = _clampAnnotationPan(viewport, doc, newZoom, desiredPan);
    });
    _dismissHint();
  }

  void _endPinch() {
    _pinchFirstId = null;
    _pinchSecondId = null;
  }

  void _startAnnotationStroke(
    PointerDownEvent event,
    Size viewport,
    NoteDrawingDocument doc,
  ) {
    _dismissHint();
    _onPointerDown(event, Size.zero, doc, viewport: viewport);
  }

  void _onAnnotationPointerDown(
    PointerDownEvent event,
    Size viewport,
    NoteDrawingDocument doc,
  ) {
    final kind = event.kind;
    if (kind == ui.PointerDeviceKind.touch) {
      if (_activePointer != null &&
          _activePointerKind != ui.PointerDeviceKind.touch) {
        // Stylus/mouse drawing in progress: ignore touches for palm rejection.
        return;
      }
      _touchPoints[event.pointer] = event.localPosition;
      if (_touchPoints.length == 1) {
        if (_suppressTouchDrawing || _panPointer != null) return;
        _startAnnotationStroke(event, viewport, doc);
      } else if (_touchPoints.length == 2) {
        _cancelActiveStroke();
        _beginPinch(viewport, doc);
        _dismissHint();
      }
      return;
    }
    if (_isStylusKind(kind)) {
      if (_panPointer != null) return;
      if (_activePointer != null) {
        if (_activePointerKind == ui.PointerDeviceKind.touch) {
          // A palm touch arrived just before the stylus: discard its stroke.
          _cancelActiveStroke();
          _touchPoints.clear();
          _endPinch();
        } else {
          return;
        }
      }
      _startAnnotationStroke(event, viewport, doc);
      return;
    }
    if (kind == ui.PointerDeviceKind.mouse) {
      if (_activePointer != null || _panPointer != null) return;
      final isPrimary = (event.buttons & kPrimaryMouseButton) != 0;
      final isMiddle = (event.buttons & kMiddleMouseButton) != 0;
      final spaceHeld = HardwareKeyboard.instance.logicalKeysPressed.contains(
        LogicalKeyboardKey.space,
      );
      if (isMiddle || (isPrimary && spaceHeld)) {
        _panPointer = event.pointer;
        _lastPanLocal = event.localPosition;
        _dismissHint();
        return;
      }
      if (isPrimary) {
        _startAnnotationStroke(event, viewport, doc);
      }
    }
  }

  void _onAnnotationPointerMove(
    PointerMoveEvent event,
    Size viewport,
    NoteDrawingDocument doc,
  ) {
    final kind = event.kind;
    if (kind == ui.PointerDeviceKind.touch) {
      if (!_touchPoints.containsKey(event.pointer)) return;
      _touchPoints[event.pointer] = event.localPosition;
      if (_pinchFirstId != null && _pinchSecondId != null) {
        _updatePinch(viewport, doc);
        return;
      }
      if (_activePointer == event.pointer) {
        _onPointerMove(event, Size.zero, doc, viewport: viewport);
      }
      return;
    }
    if (_panPointer == event.pointer) {
      final delta = event.localPosition - _lastPanLocal;
      _lastPanLocal = event.localPosition;
      _panAnnotationBy(delta, viewport, doc);
      return;
    }
    if (_activePointer == event.pointer) {
      _onPointerMove(event, Size.zero, doc, viewport: viewport);
    }
  }

  void _onAnnotationPointerUp(PointerUpEvent event) {
    if (event.kind == ui.PointerDeviceKind.touch) {
      _touchPoints.remove(event.pointer);
      if (event.pointer == _pinchFirstId || event.pointer == _pinchSecondId) {
        _endPinch();
        _suppressTouchDrawing = _touchPoints.isNotEmpty;
      }
      if (_touchPoints.isEmpty) {
        _endPinch();
        _suppressTouchDrawing = false;
      }
      if (_activePointer == event.pointer) {
        _finishStroke(event.pointer);
      }
      return;
    }
    if (_panPointer == event.pointer) {
      _panPointer = null;
      return;
    }
    if (_activePointer == event.pointer) {
      _finishStroke(event.pointer);
    }
  }

  void _onAnnotationPointerCancel(PointerCancelEvent event) {
    if (event.kind == ui.PointerDeviceKind.touch) {
      _touchPoints.remove(event.pointer);
      if (event.pointer == _pinchFirstId || event.pointer == _pinchSecondId) {
        _endPinch();
      }
      if (_touchPoints.isEmpty) {
        _endPinch();
        _suppressTouchDrawing = false;
      }
    }
    if (_panPointer == event.pointer) _panPointer = null;
    if (_activePointer == event.pointer) {
      _finishStroke(event.pointer);
    }
  }

  void _onAnnotationPointerSignal(
    PointerSignalEvent event,
    Size viewport,
    NoteDrawingDocument doc,
  ) {
    if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
      final factor = math.exp(-event.scrollDelta.dy * 0.0015);
      _zoomAnnotationAt(event.localPosition, factor, viewport, doc);
    }
  }

  void _onTrackpadStart(PointerPanZoomStartEvent event) {
    _trackpadPointer = event.pointer;
    _trackpadLastScale = 1;
    _dismissHint();
  }

  void _onTrackpadUpdate(
    PointerPanZoomUpdateEvent event,
    Size viewport,
    NoteDrawingDocument doc,
  ) {
    if (_trackpadPointer != event.pointer) return;
    if (event.scale > 0 && (event.scale - _trackpadLastScale).abs() > 1e-4) {
      final factor = event.scale / _trackpadLastScale;
      _trackpadLastScale = event.scale;
      _zoomAnnotationAt(event.localPosition, factor, viewport, doc);
    }
    if (event.panDelta != Offset.zero) {
      _panAnnotationBy(event.panDelta, viewport, doc);
    }
  }

  void _onTrackpadEnd(PointerPanZoomEndEvent event) {
    if (_trackpadPointer == event.pointer) {
      _trackpadPointer = null;
    }
  }

  void _undo() {
    final doc = _document;
    if (doc == null || _undoStack.isEmpty) return;
    setState(() {
      _redoStack.add(List<NoteStroke>.of(doc.strokes));
      final previous = _undoStack.removeLast();
      _document = doc.copyWith(strokes: previous);
      _activeStroke = null;
      _activePointer = null;
      _activePointerKind = null;
    });
    _markDirtyAndScheduleSave();
  }

  void _redo() {
    final doc = _document;
    if (doc == null || _redoStack.isEmpty) return;
    setState(() {
      _undoStack.add(List<NoteStroke>.of(doc.strokes));
      final next = _redoStack.removeLast();
      _document = doc.copyWith(strokes: next);
      _activeStroke = null;
      _activePointer = null;
      _activePointerKind = null;
    });
    _markDirtyAndScheduleSave();
  }

  Future<void> _clearCanvas() async {
    final doc = _document;
    if (doc == null) return;
    final hasStrokes = doc.strokes.isNotEmpty;
    if (!hasStrokes && _activeStroke == null) return;
    if (hasStrokes) {
      final loc = AppLocalizations.of(context)!;
      final confirmed = await showDndConfirmDialog(
        context,
        title: _isAnnotation ? loc.noteClearAnnotations : loc.noteDrawingClear,
        message: loc.noteCanvasClearConfirm,
        confirmLabel: loc.noteDrawingClear,
        cancelLabel: loc.abort,
        destructive: true,
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      if (hasStrokes) {
        _undoStack.add(List<NoteStroke>.of(doc.strokes));
        if (_undoStack.length > 60) _undoStack.removeAt(0);
        _redoStack.clear();
      }
      _document = doc.copyWith(strokes: const []);
      _activeStroke = null;
      _activePointer = null;
      _activePointerKind = null;
    });
    _markDirtyAndScheduleSave();
  }

  Future<void> _pickCustomColor() async {
    final loc = AppLocalizations.of(context)!;
    var hsv = HSVColor.fromColor(Color(_color));
    final result = await showDndDialog<Color>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(loc.noteDrawingCustomColor),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: hsv.toColor(),
                        borderRadius: BorderRadius.circular(DndRadius.md),
                        border: Border.all(
                          color: DndPalette.of(context).border,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          width: 118,
                          child: Text(
                            '${loc.noteDrawingHue} ${hsv.hue.round()}',
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                        Expanded(
                          child: Semantics(
                            label: loc.noteDrawingHue,
                            value: '${hsv.hue.round()}',
                            child: Slider(
                              value: hsv.hue.clamp(0, 360).toDouble(),
                              min: 0,
                              max: 360,
                              onChanged: (v) => setDialogState(() {
                                hsv = hsv.withHue(v);
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: 118,
                          child: Text(
                            '${loc.noteDrawingSaturation} ${(hsv.saturation * 100).round()}%',
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                        Expanded(
                          child: Semantics(
                            label: loc.noteDrawingSaturation,
                            value: '${(hsv.saturation * 100).round()}%',
                            child: Slider(
                              value: hsv.saturation.clamp(0, 1).toDouble(),
                              min: 0,
                              max: 1,
                              onChanged: (v) => setDialogState(() {
                                hsv = hsv.withSaturation(v);
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: 118,
                          child: Text(
                            '${loc.noteDrawingValue} ${(hsv.value * 100).round()}%',
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                        Expanded(
                          child: Semantics(
                            label: loc.noteDrawingValue,
                            value: '${(hsv.value * 100).round()}%',
                            child: Slider(
                              value: hsv.value.clamp(0.05, 1).toDouble(),
                              min: 0.05,
                              max: 1,
                              onChanged: (v) => setDialogState(() {
                                hsv = hsv.withValue(v);
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(loc.abort),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(hsv.toColor()),
                  child: Text(loc.ok),
                ),
              ],
            );
          },
        );
      },
    );
    if (result != null && mounted) {
      setState(() {
        _color = result.toARGB32();
        _tool = _DrawingTool.pen;
      });
    }
  }

  Widget _toolButton({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    final p = DndPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected
            ? p.gold.withValues(alpha: p.isDark ? 0.2 : 0.14)
            : p.surfaceAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.md),
          side: BorderSide(color: selected ? p.gold : p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Semantics(
            button: true,
            selected: selected,
            label: tooltip,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                icon,
                size: 20,
                color: selected ? p.gold : p.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paletteSwatch(int color, {bool selected = false}) {
    final p = DndPalette.of(context);
    final loc = AppLocalizations.of(context)!;
    final hex = color
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2)
        .toUpperCase();
    final label = '${loc.noteDrawingColor} #$hex';
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            setState(() {
              _color = color;
              _tool = _DrawingTool.pen;
            });
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Color(color),
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? p.gold : p.border,
                width: selected ? 3 : 1,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sizeDot(double factor, {required bool selected}) {
    final p = DndPalette.of(context);
    const visualSizes = [5.0, 9.0, 14.0, 20.0];
    final index = _penSizes.indexOf(factor);
    final dotSize = visualSizes[index.clamp(0, visualSizes.length - 1)];
    final loc = AppLocalizations.of(context)!;
    final label =
        '${loc.noteDrawingPenSize} ${index.clamp(0, visualSizes.length - 1) + 1}/${visualSizes.length}';
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(DndRadius.md),
          onTap: () => setState(() => _strokeWidth = factor),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected
                  ? p.gold.withValues(alpha: p.isDark ? 0.2 : 0.14)
                  : p.surfaceAlt,
              borderRadius: BorderRadius.circular(DndRadius.md),
              border: Border.all(color: selected ? p.gold : p.border),
            ),
            child: Center(
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: _tool == _DrawingTool.eraser
                      ? p.textSecondary
                      : Color(_color),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaperCanvas(AppLocalizations loc, DndPalette p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _ensureDocument(constraints.biggest);
        final currentDoc = _document!;
        final activeStrokes = [...currentDoc.strokes, ?_activeStroke];
        final previewDoc = currentDoc.copyWith(strokes: activeStrokes);
        return Center(
          child: AspectRatio(
            aspectRatio: currentDoc.aspectRatio,
            child: LayoutBuilder(
              builder: (context, canvasConstraints) {
                final canvasSize = canvasConstraints.biggest;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Listener(
                      key: const ValueKey('note-drawing-canvas'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) =>
                          _onPointerDown(event, canvasSize, currentDoc),
                      onPointerMove: (event) =>
                          _onPointerMove(event, canvasSize, currentDoc),
                      onPointerUp: (event) => _finishStroke(event.pointer),
                      onPointerCancel: (event) => _finishStroke(event.pointer),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: NoteDrawingPainter(previewDoc),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnnotationCanvas(AppLocalizations loc, DndPalette p) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        _ensureDocument(viewport);
        final currentDoc = _document!;
        final activeStrokes = [...currentDoc.strokes, ?_activeStroke];
        final previewDoc = currentDoc.copyWith(strokes: activeStrokes);
        final rect = _annotationCanvasRect(viewport, currentDoc);
        final imagePath = widget.annotationImagePath!;
        return ClipRect(
          child: Listener(
            key: const ValueKey('note-drawing-canvas'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) =>
                _onAnnotationPointerDown(event, viewport, currentDoc),
            onPointerMove: (event) =>
                _onAnnotationPointerMove(event, viewport, currentDoc),
            onPointerUp: _onAnnotationPointerUp,
            onPointerCancel: _onAnnotationPointerCancel,
            onPointerSignal: (event) =>
                _onAnnotationPointerSignal(event, viewport, currentDoc),
            onPointerPanZoomStart: _onTrackpadStart,
            onPointerPanZoomUpdate: (event) =>
                _onTrackpadUpdate(event, viewport, currentDoc),
            onPointerPanZoomEnd: _onTrackpadEnd,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  child: DecoratedBox(
                    key: const ValueKey('note-annotation-surface'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(imagePath),
                            fit: BoxFit.fill,
                            errorBuilder: (_, _, _) => ColoredBox(
                              color: p.surfaceAlt,
                              child: Center(
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: p.textMuted,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),
                          RepaintBoundary(
                            child: CustomPaint(
                              painter: NoteDrawingPainter(
                                previewDoc,
                                paintPaper: false,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_showHint)
                  Positioned(
                    top: 8,
                    left: 8,
                    right: 8,
                    child: Center(child: _buildAnnotationHint(loc, p)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnnotationHint(AppLocalizations loc, DndPalette p) {
    final isMobile = Platform.isAndroid || Platform.isIOS;
    return ConstrainedBox(
      key: const ValueKey('note-annotation-hint'),
      constraints: const BoxConstraints(maxWidth: 480),
      child: Material(
        color: p.cardElevated,
        elevation: 4,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.only(left: 12, right: 2, top: 2, bottom: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.gesture_rounded, size: 16, color: p.gold),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isMobile
                      ? loc.noteAnnotationHintTouch
                      : loc.noteAnnotationHintDesktop,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.3,
                    color: p.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: loc.close,
                visualDensity: VisualDensity.compact,
                iconSize: 16,
                icon: Icon(Icons.close_rounded, color: p.textSecondary),
                onPressed: _dismissHint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final doc = _document;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack());
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: _isAnnotation ? loc.noteAnnotateTitle : loc.noteDrawingTitle,
          iconAsset: DndIcons.map,
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(Icons.arrow_back_rounded, color: p.gold),
            onPressed: _handleBack,
          ),
          actions: [
            IconButton(
              tooltip: loc.noteDrawingUndo,
              onPressed: _undoStack.isEmpty ? null : _undo,
              icon: Icon(
                Icons.undo_rounded,
                color: _undoStack.isEmpty ? p.textMuted : p.gold,
              ),
            ),
            IconButton(
              tooltip: loc.noteDrawingRedo,
              onPressed: _redoStack.isEmpty ? null : _redo,
              icon: Icon(
                Icons.redo_rounded,
                color: _redoStack.isEmpty ? p.textMuted : p.gold,
              ),
            ),
            IconButton(
              tooltip: _isAnnotation
                  ? loc.noteClearAnnotations
                  : loc.noteDrawingClear,
              onPressed:
                  (doc == null || doc.strokes.isEmpty) && _activeStroke == null
                  ? null
                  : () {
                      _clearCanvas();
                    },
              icon: Icon(
                Icons.delete_sweep_rounded,
                color:
                    (doc == null || doc.strokes.isEmpty) &&
                        _activeStroke == null
                    ? p.textMuted
                    : p.error,
              ),
            ),
          ],
        ),
        body: DndBackdrop(
          child: Column(
            children: [
              if (_saveError)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: p.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(DndRadius.md),
                    border: Border.all(color: p.error.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: p.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isAnnotation
                              ? loc.noteAnnotationSaveFailed
                              : loc.noteDrawingSaveFailed,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => unawaited(_saveNow()),
                        child: Text(loc.retry),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: _isAnnotation
                      ? _buildAnnotationCanvas(loc, p)
                      : _buildPaperCanvas(loc, p),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(top: BorderSide(color: p.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            _toolButton(
                              icon: Icons.brush_rounded,
                              tooltip: loc.noteDrawingToolPen,
                              selected: _tool == _DrawingTool.pen,
                              onTap: () =>
                                  setState(() => _tool = _DrawingTool.pen),
                            ),
                            const SizedBox(width: 8),
                            _toolButton(
                              icon: Icons.backspace_outlined,
                              tooltip: loc.noteDrawingToolEraser,
                              selected: _tool == _DrawingTool.eraser,
                              onTap: () =>
                                  setState(() => _tool = _DrawingTool.eraser),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final factor in _penSizes) ...[
                                      _sizeDot(
                                        factor,
                                        selected:
                                            (_strokeWidth - factor).abs() <
                                            0.0001,
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (final color in _drawingPalette) ...[
                                _paletteSwatch(
                                  color,
                                  selected:
                                      _tool == _DrawingTool.pen &&
                                      _color == color,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Tooltip(
                                message: loc.noteDrawingCustomColor,
                                child: Semantics(
                                  button: true,
                                  label: loc.noteDrawingCustomColor,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: _pickCustomColor,
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: p.border),
                                        gradient: const SweepGradient(
                                          colors: [
                                            Colors.red,
                                            Colors.orange,
                                            Colors.yellow,
                                            Colors.green,
                                            Colors.cyan,
                                            Colors.blue,
                                            Colors.purple,
                                            Colors.red,
                                          ],
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.colorize_rounded,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
