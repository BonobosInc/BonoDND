import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/character_note.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';

class NoteEditorPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final CharacterNote? note;

  const NoteEditorPage({
    super.key,
    required this.profileManager,
    this.note,
  });

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage>
    with WidgetsBindingObserver {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  final DndSaveController _saveController = DndSaveController();

  CharacterNote? _note;
  bool _created = false;
  bool _deleted = false;
  bool _dirty = false;
  bool _popping = false;
  int _generation = 0;
  String? _category;
  bool _pinned = false;
  Timer? _debounce;

  bool get _readOnly => widget.profileManager.isReadOnly;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _note = widget.note;
    _created = widget.note != null;
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController =
        TextEditingController(text: widget.note?.content ?? '');
    _category = widget.note?.category ?? NoteCategories.general;
    _pinned = widget.note?.pinned ?? false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    _titleController.dispose();
    _contentController.dispose();
    _saveController.dispose();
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

  void _onChanged() {
    _generation++;
    _dirty = true;
    _debounce?.cancel();
    if (!_created &&
        _titleController.text.trim().isEmpty &&
        _contentController.text.trim().isEmpty) {
      _saveController.reset();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 550), () {
      if (mounted) {
        unawaited(_saveNow());
      }
    });
    setState(() {});
  }

  Future<bool> _saveNow() async {
    _debounce?.cancel();
    _debounce = null;
    if (_deleted || _readOnly) return true;

    final loc = AppLocalizations.of(context)!;
    final rawTitle = _titleController.text;
    final content = _contentController.text;
    final hasContent = rawTitle.trim().isNotEmpty || content.trim().isNotEmpty;

    if (!_created && !hasContent) {
      _saveController.reset();
      return true;
    }

    final savedGeneration = _generation;
    final title =
        rawTitle.trim().isEmpty ? loc.untitledNote : rawTitle.trim();
    bool failed = false;

    await _saveController.save(() async {
      try {
        final now = DateTime.now().toUtc();
        if (!_created) {
          final id = await widget.profileManager.addNote(
            title: title,
            content: content,
            category: _category,
            pinned: _pinned,
            createdAt: now,
            updatedAt: now,
          );
          if (id <= 0) {
            throw StateError('Could not create note');
          }
          _note = CharacterNote(
            id: id,
            title: title,
            content: content,
            category: _category,
            pinned: _pinned,
            createdAt: now,
            updatedAt: now,
          );
          _created = true;
        } else if (_note?.id != null) {
          await widget.profileManager.updateNote(
            id: _note!.id!,
            title: title,
            content: content,
            category: _category,
            updatedAt: now,
          );
          _note = _note!.copyWith(
            title: title,
            content: content,
            category: _category,
            pinned: _pinned,
            updatedAt: now,
          );
        }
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

  Future<void> _handleBack() async {
    if (_popping) return;
    _popping = true;
    final saved = await _saveNow();
    if (!mounted) return;
    if (!saved) {
      _popping = false;
      showDndErrorSnackBar(
        context,
        AppLocalizations.of(context)!.operationFailed,
      );
      return;
    }
    Navigator.of(context).pop(_created);
  }

  Future<void> _togglePin() async {
    final next = !_pinned;
    setState(() => _pinned = next);
    if (!_created || _note?.id == null) return;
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
    if (!_created || _note?.id == null) return;
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deleteNote,
      message: loc.deleteNoteConfirm,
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

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final items = <DropdownMenuItem<String>>[
      DropdownMenuItem<String>(
        value: '',
        child: Text(loc.noCategory),
      ),
      for (final category in NoteCategories.all)
        DropdownMenuItem<String>(
          value: category,
          child: Text(_categoryLabel(loc, category)),
        ),
    ];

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
              onPressed: _readOnly ? null : _togglePin,
            ),
            if (_created)
              IconButton(
                tooltip: loc.deleteNote,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: p.error,
                ),
                onPressed: _readOnly ? null : _deleteNote,
              ),
          ],
        ),
        body: DndBackdrop(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  children: [
                    TextField(
                      key: const ValueKey('note-title-field'),
                      controller: _titleController,
                      enabled: !_readOnly,
                      onChanged: (_) => _onChanged(),
                      textInputAction: TextInputAction.next,
                      style: Theme.of(context).textTheme.titleLarge,
                      decoration: InputDecoration(
                        hintText: loc.noteTitleHint,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(DndRadius.md),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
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
                          borderRadius: BorderRadius.circular(DndRadius.md),
                        ),
                      ),
                      items: items,
                      onChanged: _readOnly
                          ? null
                          : (value) {
                              setState(() {
                                _category =
                                    value == null || value.isEmpty ? null : value;
                              });
                              _onChanged();
                            },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('note-content-field'),
                        controller: _contentController,
                        enabled: !_readOnly,
                        onChanged: (_) => _onChanged(),
                        maxLines: null,
                        minLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        keyboardType: TextInputType.multiline,
                        decoration: InputDecoration(
                          hintText: loc.noteContentHint,
                          alignLabelWithHint: true,
                          contentPadding: const EdgeInsets.all(14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(DndRadius.md),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
