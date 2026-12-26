import 'package:material_ui/material_ui.dart';

import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

/// Asks the user before throwing away unsaved editor input.
Future<bool> confirmDiscardUnsavedChanges(BuildContext context) async {
  final loc = AppLocalizations.of(context)!;
  final confirmed = await showDndConfirmDialog(
    context,
    title: loc.discardChangesTitle,
    message: loc.discardChangesMessage,
    confirmLabel: loc.discard,
    cancelLabel: loc.keepEditing,
    iconAsset: DndIcons.hazard,
    destructive: true,
  );
  return confirmed;
}

/// Close an editor, asking first when [isDirty] reports unsaved input.
Future<void> closeDndEditor(
  BuildContext context,
  bool Function() isDirty,
) async {
  final navigator = Navigator.of(context);
  if (!isDirty() || await confirmDiscardUnsavedChanges(context)) {
    navigator.pop();
  }
}

/// Blocks back navigation on a dirty editor and confirms before discarding.
///
/// [isDirty] is evaluated when a pop is attempted, so callers do not need to
/// rebuild the guard as fields change.
class DndUnsavedGuard extends StatelessWidget {
  final bool Function() isDirty;
  final Widget child;

  const DndUnsavedGuard({
    super.key,
    required this.isDirty,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (!isDirty()) {
          navigator.pop();
          return;
        }
        final discard = await confirmDiscardUnsavedChanges(context);
        if (discard) navigator.pop();
      },
      child: child,
    );
  }
}
