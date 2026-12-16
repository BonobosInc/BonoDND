import 'dart:async';
import 'dart:ui' as ui;

import 'package:dnd/classes/character_data_source.dart';
import 'package:flutter/gestures.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/widgets/note_drawing_view.dart';
import 'package:material_ui/material_ui.dart';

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

  const NoteDrawingEditorPage({
    super.key,
    required this.profileManager,
    required this.noteId,
    this.attachmentId,
    this.initialDocument,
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
];

const List<double> _penSizes = [0.004, 0.008, 0.016, 0.026];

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attachmentId = widget.attachmentId;
    _document = widget.initialDocument;
    if (_document != null && _document!.strokes.isNotEmpty) {
      _hasSavedOnce = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    super.dispose();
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
    if (doc.isEmpty && _attachmentId == null) {
      _dirty = false;
      return true;
    }
    if (!_dirty && _attachmentId != null && _hasSavedOnce) {
      return true;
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
      showDndErrorSnackBar(
        context,
        AppLocalizations.of(context)!.noteDrawingSaveFailed,
      );
      return;
    }
    final doc = _document;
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

  void _onPointerDown(
    PointerDownEvent event,
    Size canvasSize,
    NoteDrawingDocument doc,
  ) {
    if (_activePointer != null) return;
    if (event.kind == ui.PointerDeviceKind.mouse &&
        event.buttons != kPrimaryMouseButton) {
      return;
    }
    if (_saveInFlight != null) {
      // Strokes stay in memory and are queued for the next autosave.
    }
    final point = _toCanvasPoint(event.localPosition, canvasSize, doc);
    setState(() {
      _activePointer = event.pointer;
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
    NoteDrawingDocument doc,
  ) {
    if (_activePointer != event.pointer || _activeStroke == null) return;
    final point = _toCanvasPoint(event.localPosition, canvasSize, doc);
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
    });
    _markDirtyAndScheduleSave();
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
    });
    _markDirtyAndScheduleSave();
  }

  void _clearCanvas() {
    final doc = _document;
    if (doc == null || doc.strokes.isEmpty) return;
    setState(() {
      _undoStack.add(List<NoteStroke>.of(doc.strokes));
      if (_undoStack.length > 60) _undoStack.removeAt(0);
      _redoStack.clear();
      _document = doc.copyWith(strokes: const []);
      _activeStroke = null;
      _activePointer = null;
    });
    _markDirtyAndScheduleSave();
  }

  Future<void> _pickCustomColor() async {
    final loc = AppLocalizations.of(context)!;
    var hsv = HSVColor.fromColor(Color(_color));
    final result = await showDialog<Color>(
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
                          width: 32,
                          child: Text(
                            'H',
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: hsv.hue.clamp(0, 360).toDouble(),
                            min: 0,
                            max: 360,
                            onChanged: (v) => setDialogState(() {
                              hsv = hsv.withHue(v);
                            }),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: 32,
                          child: Text(
                            'S',
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: hsv.saturation.clamp(0, 1).toDouble(),
                            min: 0,
                            max: 1,
                            onChanged: (v) => setDialogState(() {
                              hsv = hsv.withSaturation(v);
                            }),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        SizedBox(
                          width: 32,
                          child: Text(
                            'V',
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: hsv.value.clamp(0.05, 1).toDouble(),
                            min: 0.05,
                            max: 1,
                            onChanged: (v) => setDialogState(() {
                              hsv = hsv.withValue(v);
                            }),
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
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(
              icon,
              size: 20,
              color: selected ? p.gold : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _paletteSwatch(int color, {bool selected = false}) {
    final p = DndPalette.of(context);
    return Tooltip(
      message: AppLocalizations.of(context)!.noteDrawingColor,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          setState(() {
            _color = color;
            _tool = _DrawingTool.pen;
          });
        },
        child: Container(
          width: 32,
          height: 32,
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
    );
  }

  Widget _sizeDot(double factor, {required bool selected}) {
    final p = DndPalette.of(context);
    const visualSizes = [5.0, 9.0, 14.0, 20.0];
    final index = _penSizes.indexOf(factor);
    final dotSize = visualSizes[index.clamp(0, visualSizes.length - 1)];
    return Tooltip(
      message: AppLocalizations.of(context)!.noteDrawingPenSize,
      child: InkWell(
        borderRadius: BorderRadius.circular(DndRadius.md),
        onTap: () => setState(() => _strokeWidth = factor),
        child: Container(
          width: 38,
          height: 38,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final doc = _document;
    final activeStrokes = doc == null
        ? const <NoteStroke>[]
        : [...doc.strokes, ?_activeStroke];
    final previewDoc = doc?.copyWith(strokes: activeStrokes);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleBack());
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: loc.noteDrawingTitle,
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
              tooltip: loc.noteDrawingClear,
              onPressed:
                  (doc == null || doc.strokes.isEmpty) && _activeStroke == null
                  ? null
                  : _clearCanvas,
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
                          loc.noteDrawingSaveFailed,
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
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      _ensureDocument(constraints.biggest);
                      final currentDoc = _document!;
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
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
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
                                    onPointerDown: (event) => _onPointerDown(
                                      event,
                                      canvasSize,
                                      currentDoc,
                                    ),
                                    onPointerMove: (event) => _onPointerMove(
                                      event,
                                      canvasSize,
                                      currentDoc,
                                    ),
                                    onPointerUp: (event) =>
                                        _finishStroke(event.pointer),
                                    onPointerCancel: (event) =>
                                        _finishStroke(event.pointer),
                                    child: RepaintBoundary(
                                      child: CustomPaint(
                                        painter: NoteDrawingPainter(
                                          previewDoc ?? currentDoc,
                                        ),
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
                  ),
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
                          height: 36,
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
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: _pickCustomColor,
                                  child: Container(
                                    width: 32,
                                    height: 32,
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
