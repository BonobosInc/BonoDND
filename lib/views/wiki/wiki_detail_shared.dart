import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_links.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Context shared by every category detail page.
class WikiDetailScope extends InheritedWidget {
  final WikiCategory category;
  final dynamic entry;
  final WikiCatalog? catalog;
  final WikiUserState? userState;
  final WikiPickerSession? picker;
  final void Function(WikiCategory category, dynamic entry)? onOpenEntry;
  final void Function(dynamic entry)? onSwitchEntry;

  const WikiDetailScope({
    super.key,
    required this.category,
    required this.entry,
    required this.catalog,
    required this.userState,
    this.picker,
    required this.onOpenEntry,
    required this.onSwitchEntry,
    required super.child,
  });

  static WikiDetailScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WikiDetailScope>();
  }

  static WikiDetailScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'WikiDetailScope missing');
    return scope!;
  }

  @override
  bool updateShouldNotify(WikiDetailScope oldWidget) {
    return oldWidget.entry != entry ||
        oldWidget.category != category ||
        oldWidget.catalog != catalog ||
        oldWidget.userState != userState ||
        oldWidget.picker != picker;
  }
}

/// Opens an editor without closing the detail page and applies the updated
/// entry when the editor saves. Cancelling leaves the current detail intact.
Future<void> runWikiEdit<T>(
  BuildContext context,
  Future<dynamic> Function(T)? onEdit,
  T entry,
) async {
  if (onEdit == null) return;
  final updated = await onEdit(entry);
  if (!context.mounted || updated == null) return;
  WikiDetailScope.maybeOf(context)?.onSwitchEntry?.call(updated);
}

/// Runs a detail-page delete and closes the detail only when deletion actually
/// succeeded, so failures remain visible and retryable.
Future<void> runWikiDelete(
  BuildContext context,
  Future<bool> Function(String)? onDelete,
  String name,
) async {
  if (onDelete == null) return;
  final deleted = await onDelete(name);
  if (deleted && context.mounted) {
    Navigator.of(context).pop();
  }
}

/// Bottom action bar for picker detail pages. Returns null outside pickers or
/// when the entry is not eligible for the active picker (for example a linked
/// non-weapon item opened from a weapon detail page).
Widget? buildWikiPickerBottomBar(BuildContext context) {
  final scope = WikiDetailScope.maybeOf(context);
  final session = scope?.picker;
  if (scope == null || session == null || !session.acceptsEntry(scope.entry)) {
    return null;
  }
  return _WikiPickerDetailBar(scope: scope, session: session);
}

class _WikiPickerDetailBar extends StatelessWidget {
  final WikiDetailScope scope;
  final WikiPickerSession session;

  const _WikiPickerDetailBar({required this.scope, required this.session});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final entry = scope.entry;
    final selected =
        session.mode == WikiPickerMode.multi && session.isSelected(entry);
    final buttonStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(46)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    final Widget action;
    if (session.mode == WikiPickerMode.single) {
      action = FilledButton.icon(
        key: const ValueKey('wiki-picker-detail-action'),
        style: buttonStyle,
        onPressed: () => Navigator.of(context).pop(entry),
        icon: const Icon(Icons.check_rounded, size: 19),
        label: Text(loc.wikiSelect),
      );
    } else if (selected) {
      action = OutlinedButton.icon(
        key: const ValueKey('wiki-picker-detail-action'),
        style: buttonStyle,
        onPressed: () {
          session.setSelected(entry, false);
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.check_circle_rounded, size: 19),
        label: Text(loc.wikiSelected),
      );
    } else {
      action = FilledButton.icon(
        key: const ValueKey('wiki-picker-detail-action'),
        style: buttonStyle,
        onPressed: () {
          session.setSelected(entry, true);
          Navigator.of(context).pop();
        },
        icon: const Icon(Icons.add_rounded, size: 19),
        label: Text(loc.wikiSelect),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: SizedBox(width: double.infinity, child: action),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wraps a secondary route (e.g. trait/feature detail) in the surrounding
/// detail scope so inline links still resolve when navigated from a wiki entry.
Widget wrapWithWikiDetailScope(BuildContext context, Widget child) {
  final scope = WikiDetailScope.maybeOf(context);
  if (scope == null) return child;
  return WikiDetailScope(
    category: scope.category,
    entry: scope.entry,
    catalog: scope.catalog,
    userState: scope.userState,
    picker: scope.picker,
    onOpenEntry: scope.onOpenEntry,
    onSwitchEntry: scope.onSwitchEntry,
    child: child,
  );
}

/// Renders description text with conservative inline auto-links to unique
/// entries. Links prefer the same source as the current entry.
class WikiLinkedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final List<InlineSpan> leadingSpans;
  final int? maxLines;
  final TextOverflow? overflow;

  const WikiLinkedText(
    this.text, {
    super.key,
    this.style,
    this.leadingSpans = const [],
    this.maxLines,
    this.overflow,
  });

  @override
  State<WikiLinkedText> createState() => _WikiLinkedTextState();
}

class _WikiLinkedTextState extends State<WikiLinkedText> {
  final List<TapGestureRecognizer> _recognizers = [];
  WikiLinkIndex? _index;
  WikiCatalog? _loadingCatalog;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final catalog = WikiDetailScope.maybeOf(context)?.catalog;
    if (catalog == null ||
        identical(catalog, _loadingCatalog) ||
        _index != null) {
      return;
    }
    _loadingCatalog = catalog;
    catalog
        .allEntries()
        .then((entries) {
          if (!mounted) return;
          setState(() {
            _index = WikiLinkIndex.fromEntries(entries);
          });
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    final scope = WikiDetailScope.maybeOf(context);
    final baseStyle =
        widget.style ??
        TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          height: 1.45,
          color: p.textPrimary,
        );
    final index = _index;
    if (index == null || scope == null || widget.text.isEmpty) {
      if (widget.leadingSpans.isEmpty) {
        return Text(
          widget.text,
          style: baseStyle,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
        );
      }
      return Text.rich(
        TextSpan(
          style: baseStyle,
          children: [
            ...widget.leadingSpans,
            TextSpan(text: widget.text),
          ],
        ),
        maxLines: widget.maxLines,
        overflow: widget.overflow,
      );
    }
    final parts = index.tokenize(widget.text, currentEntry: scope.entry);
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    final spans = <InlineSpan>[...widget.leadingSpans];
    for (final part in parts) {
      if (!part.isLink) {
        spans.add(TextSpan(text: part.text));
        continue;
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () {
          if (!mounted) return;
          scope.onOpenEntry?.call(part.category!, part.entry);
        };
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(
          text: part.text,
          recognizer: recognizer,
          style: TextStyle(
            color: p.gold,
            decoration: TextDecoration.underline,
            decorationColor: p.gold.withValues(alpha: 0.6),
          ),
        ),
      );
    }
    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}
