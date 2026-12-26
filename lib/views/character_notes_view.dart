import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/character_note.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/note_editor_view.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';

enum _NoteSort { modifiedNewest, modifiedOldest, createdNewest, createdOldest }

const String _noCategoryFilter = '__none__';

/// Standalone Notes page opened from the More menu.
class CharacterNotesPage extends StatelessWidget {
  final CharacterDataSource profileManager;

  const CharacterNotesPage({super.key, required this.profileManager});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: DndAppBar(title: loc.notes, iconAsset: DndIcons.note),
      body: DndBackdrop(
        child: CharacterNotesTab(profileManager: profileManager),
      ),
    );
  }
}

class CharacterNotesTab extends StatefulWidget {
  final CharacterDataSource profileManager;

  const CharacterNotesTab({super.key, required this.profileManager});

  @override
  State<CharacterNotesTab> createState() => _CharacterNotesTabState();
}

class _CharacterNotesTabState extends State<CharacterNotesTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  List<CharacterNote> _notes = [];
  bool _loading = true;
  bool _hasLoaded = false;
  String? _error;
  String _query = '';
  String? _categoryFilter;
  _NoteSort _sort = _NoteSort.modifiedNewest;

  @override
  bool get wantKeepAlive => true;

  bool get _readOnly => widget.profileManager.isReadOnly;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final notes = await widget.profileManager.getNotes();
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _loading = false;
        _hasLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasLoaded = true;
        _error = 'load_failed';
      });
    }
  }

  List<CharacterNote> get _filteredNotes {
    final query = _query.trim().toLowerCase();
    final filtered = _notes.where((note) {
      if (_categoryFilter == _noCategoryFilter) {
        if (note.category != null && note.category!.isNotEmpty) return false;
      } else if (_categoryFilter != null && note.category != _categoryFilter) {
        return false;
      }
      if (query.isEmpty) return true;
      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      int result;
      switch (_sort) {
        case _NoteSort.modifiedNewest:
          result = b.updatedAt.compareTo(a.updatedAt);
          break;
        case _NoteSort.modifiedOldest:
          result = a.updatedAt.compareTo(b.updatedAt);
          break;
        case _NoteSort.createdNewest:
          result = b.createdAt.compareTo(a.createdAt);
          break;
        case _NoteSort.createdOldest:
          result = a.createdAt.compareTo(b.createdAt);
          break;
      }
      if (result != 0) return result;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return filtered;
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _categoryFilter = null;
    });
  }

  Future<void> _handleEditorResult(
    bool? result, {
    required bool existing,
  }) async {
    if (!mounted) return;
    if (result == true || existing) {
      await _loadNotes();
    }
  }

  Future<void> _openEditor([CharacterNote? note]) async {
    final result = await DndNavigator.push<bool>(
      context,
      (_) => NoteEditorPage(profileManager: widget.profileManager, note: note),
      useRootNavigator: true,
    );
    await _handleEditorResult(result, existing: note != null);
  }

  Future<void> _togglePin(CharacterNote note) async {
    if (_readOnly || note.id == null) return;
    final next = !note.pinned;
    try {
      await widget.profileManager.setNotePinned(id: note.id!, pinned: next);
      if (!mounted) return;
      setState(() {
        _notes = _notes
            .map((n) => n.id == note.id ? n.copyWith(pinned: next) : n)
            .toList();
      });
    } catch (_) {
      if (!mounted) return;
      showDndErrorSnackBar(
        context,
        AppLocalizations.of(context)!.operationFailed,
      );
    }
  }

  Future<void> _deleteNote(CharacterNote note) async {
    if (_readOnly || note.id == null) return;
    final loc = AppLocalizations.of(context)!;
    final rawTitle = note.title.trim();
    final title = rawTitle.isEmpty ? loc.untitledNote : rawTitle;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deleteNote,
      message: note.imageCount == 0 && note.drawingCount == 0
          ? loc.deleteNoteConfirm
          : loc.deleteNoteMediaConfirm(
              title,
              note.imageCount,
              note.drawingCount,
            ),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.profileManager.deleteNote(note.id!);
      if (!mounted) return;
      setState(() {
        _notes = _notes.where((n) => n.id != note.id).toList();
      });
      showDndSnackBar(context, loc.deleted);
    } catch (_) {
      if (!mounted) return;
      showDndErrorSnackBar(context, loc.operationFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 700;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: !wide && !_readOnly && _hasLoaded && _error == null
          ? FloatingActionButton(
              onPressed: () => _openEditor(),
              tooltip: loc.newNote,
              child: const Icon(Icons.add_rounded),
            )
          : null,
      body: DndStateSwitcher(child: _buildBody(context, loc, p, wide)),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
    bool wide,
  ) {
    if (_loading && _notes.isEmpty) {
      return const Center(
        key: ValueKey('notes-loading'),
        child: DndLoadingState(),
      );
    }
    if (_error != null && _notes.isEmpty) {
      return Center(
        key: const ValueKey('notes-load-error'),
        child: DndEmptyState(
          iconAsset: DndIcons.hazard,
          title: loc.notesLoadError,
          message: loc.operationFailed,
          actionLabel: loc.retry,
          onAction: _loadNotes,
        ),
      );
    }

    final filtered = _filteredNotes;
    final hasFilters = _query.trim().isNotEmpty || _categoryFilter != null;
    final filterOptions = <String?>[
      null,
      ...NoteCategories.all,
      _noCategoryFilter,
    ];

    return LayoutBuilder(
      key: const ValueKey('notes-content'),
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth > 960
            ? 960.0
            : constraints.maxWidth;
        final columns = contentWidth >= 720 ? 2 : 1;
        final horizontalPadding = contentWidth >= 960 ? 24.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            16,
            horizontalPadding,
            96,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          decoration: InputDecoration(
                            hintText: loc.searchNotes,
                            isDense: true,
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(12),
                              child: DndIcon(
                                DndIcons.search,
                                size: 18,
                                color: p.textMuted,
                              ),
                            ),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: loc.clearSearch,
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: p.textSecondary,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                  ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(DndRadius.md),
                            ),
                          ),
                        ),
                      ),
                      if (wide && !_readOnly) ...[
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: () => _openEditor(),
                          icon: const Icon(Icons.add_rounded, size: 19),
                          label: Text(loc.newNote),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final option in filterOptions) ...[
                                FilterChip(
                                  label: Text(
                                    option == null
                                        ? loc.allCategories
                                        : option == _noCategoryFilter
                                        ? loc.noCategory
                                        : _categoryLabel(loc, option),
                                  ),
                                  selected: _categoryFilter == option,
                                  onSelected: (_) =>
                                      setState(() => _categoryFilter = option),
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      PopupMenuButton<_NoteSort>(
                        popUpAnimationStyle: DndMotion.menuAnimationStyle(
                          context,
                        ),
                        tooltip: loc.noteSort,
                        icon: Icon(
                          Icons.sort_rounded,
                          color: p.textSecondary,
                          size: 22,
                        ),
                        color: p.cardElevated,
                        onSelected: (value) => setState(() => _sort = value),
                        itemBuilder: (context) => [
                          for (final option in _NoteSort.values)
                            PopupMenuItem<_NoteSort>(
                              value: option,
                              child: Row(
                                children: [
                                  Icon(
                                    _sort == option
                                        ? Icons.radio_button_checked_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 18,
                                    color: _sort == option
                                        ? p.gold
                                        : p.textMuted,
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      _sortLabel(loc, option),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DndStateSwitcher(
                    child: _notes.isEmpty
                        ? Padding(
                            key: const ValueKey('notes-empty'),
                            padding: const EdgeInsets.only(top: 32),
                            child: DndEmptyState(
                              iconAsset: DndIcons.note,
                              title: loc.notes,
                              message: loc.noNotesYet,
                              actionLabel: _readOnly ? null : loc.newNote,
                              onAction: _readOnly ? null : () => _openEditor(),
                            ),
                          )
                        : filtered.isEmpty
                        ? Padding(
                            key: const ValueKey('notes-no-results'),
                            padding: const EdgeInsets.only(top: 32),
                            child: DndEmptyState(
                              iconAsset: DndIcons.search,
                              title: loc.noNotesFound,
                              message: loc.noSearchResultsHint,
                              actionLabel: hasFilters ? loc.clearFilters : null,
                              onAction: hasFilters ? _clearFilters : null,
                            ),
                          )
                        : KeyedSubtree(
                            key: const ValueKey('notes-list'),
                            child: LayoutBuilder(
                              builder: (context, listConstraints) {
                                const spacing = 12.0;
                                final cardWidth = columns == 1
                                    ? listConstraints.maxWidth
                                    : (listConstraints.maxWidth -
                                              spacing * (columns - 1)) /
                                          columns;
                                return DndAnimatedListSize(
                                  child: Wrap(
                                    spacing: spacing,
                                    runSpacing: spacing,
                                    children: [
                                      for (final note in filtered)
                                        DndEntrance(
                                          key: ValueKey(
                                            'note-item-${note.id ?? note.createdAt.millisecondsSinceEpoch}',
                                          ),
                                          travel: 6,
                                          child: SizedBox(
                                            width: cardWidth,
                                            child: _buildNoteCard(
                                              context,
                                              loc,
                                              p,
                                              note,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _mediaIndicator(
    BuildContext context,
    DndPalette p,
    IconData icon,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(DndRadius.sm),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: p.textMuted),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard(
    BuildContext context,
    AppLocalizations loc,
    DndPalette p,
    CharacterNote note,
  ) {
    final hasText = note.content.trim().isNotEmpty;
    final hasMedia = note.imageCount > 0 || note.drawingCount > 0;
    final preview = hasText ? note.content.trim() : loc.noteNoContent;
    final category = note.category;
    final accent = category == null
        ? p.textSecondary
        : _categoryColor(p, category);

    final card = DndCard(
      key: ValueKey(
        'note-card-${note.id ?? note.createdAt.millisecondsSinceEpoch}',
      ),
      accentColor: note.pinned ? p.gold : null,
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  note.title.trim().isEmpty ? loc.untitledNote : note.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              if (note.pinned)
                Padding(
                  padding: const EdgeInsets.only(left: 6, top: 1),
                  child: Icon(Icons.push_pin_rounded, size: 15, color: p.gold),
                ),
              if (!_readOnly)
                Builder(
                  builder: (menuContext) => PopupMenuButton<String>(
                    popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                    padding: EdgeInsets.zero,
                    tooltip: loc.moreActions,
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 19,
                      color: p.textSecondary,
                    ),
                    color: p.cardElevated,
                    onSelected: (value) {
                      if (value == 'pin') {
                        _togglePin(note);
                      } else if (value == 'delete') {
                        _deleteNote(note);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem<String>(
                        value: 'pin',
                        child: Row(
                          children: [
                            Icon(
                              note.pinned
                                  ? Icons.push_pin_outlined
                                  : Icons.push_pin_rounded,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                note.pinned ? loc.unpinNote : loc.pinNote,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: p.error,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                loc.deleteNote,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (hasText)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 2),
              child: Text(
                preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.4,
                  color: p.textSecondary,
                ),
              ),
            )
          else if (!hasMedia)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 2),
              child: Text(
                preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  height: 1.4,
                  fontStyle: FontStyle.italic,
                  color: p.textMuted,
                ),
              ),
            ),
          if (hasMedia)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (note.imageCount > 0)
                    _mediaIndicator(
                      context,
                      p,
                      Icons.image_outlined,
                      '${note.imageCount} ${note.imageCount == 1 ? loc.noteImage : loc.noteImages}',
                    ),
                  if (note.drawingCount > 0)
                    _mediaIndicator(
                      context,
                      p,
                      Icons.brush_rounded,
                      '${note.drawingCount} ${note.drawingCount == 1 ? loc.noteDrawing : loc.noteDrawings}',
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: category != null && category.isNotEmpty
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(DndRadius.sm),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _categoryIcon(category),
                                  size: 12,
                                  color: accent,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    _categoryLabel(loc, category),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _formatShortDate(context, note.updatedAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return DndOpenContainer<bool>(
      radius: DndRadius.lg,
      useRootNavigator: true,
      openBuilder: (_) =>
          NoteEditorPage(profileManager: widget.profileManager, note: note),
      onClosed: (result) => _handleEditorResult(result, existing: true),
      closedChild: card,
    );
  }
}

String _formatShortDate(BuildContext context, DateTime value) {
  final local = value.toLocal();
  final material = MaterialLocalizations.of(context);
  final date = material.formatShortDate(local);
  final time = material.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '$date, $time';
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

IconData _categoryIcon(String category) {
  switch (category) {
    case NoteCategories.general:
      return Icons.notes_rounded;
    case NoteCategories.quest:
      return Icons.flag_outlined;
    case NoteCategories.npc:
      return Icons.person_outline_rounded;
    case NoteCategories.location:
      return Icons.place_outlined;
    case NoteCategories.lore:
      return Icons.menu_book_outlined;
    case NoteCategories.session:
      return Icons.groups_outlined;
    case NoteCategories.items:
      return Icons.inventory_2_outlined;
    case NoteCategories.misc:
    default:
      return Icons.label_outline_rounded;
  }
}

Color _categoryColor(DndPalette p, String category) {
  switch (category) {
    case NoteCategories.quest:
      return p.accentOrange;
    case NoteCategories.npc:
      return p.accentCyan;
    case NoteCategories.location:
      return p.accentTeal;
    case NoteCategories.lore:
      return p.accentPurple;
    case NoteCategories.session:
      return p.accentPink;
    case NoteCategories.items:
      return p.gold;
    case NoteCategories.general:
    case NoteCategories.misc:
    default:
      return p.textSecondary;
  }
}

String _sortLabel(AppLocalizations loc, _NoteSort sort) {
  switch (sort) {
    case _NoteSort.modifiedNewest:
      return loc.noteSortModifiedNewest;
    case _NoteSort.modifiedOldest:
      return loc.noteSortModifiedOldest;
    case _NoteSort.createdNewest:
      return loc.noteSortCreatedNewest;
    case _NoteSort.createdOldest:
      return loc.noteSortCreatedOldest;
  }
}
