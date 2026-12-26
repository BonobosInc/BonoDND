import 'package:material_ui/material_ui.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

enum DndSaveState { idle, saving, saved, error }

/// Tracks async auto-save writes and exposes a single user-facing state.
///
/// Writes still happen immediately on every edit (no debounce that could lose
/// data on navigation); this controller only aggregates progress and errors.
class DndSaveController extends ChangeNotifier {
  DndSaveState _state = DndSaveState.idle;
  int _pending = 0;
  Future<void> Function()? _lastFailedWrite;

  DndSaveState get state => _state;
  bool get canRetry => _state == DndSaveState.error && _lastFailedWrite != null;

  Future<void> save(Future<void> Function() write) async {
    _pending++;
    _state = DndSaveState.saving;
    notifyListeners();
    try {
      await write();
      _lastFailedWrite = null;
      _pending--;
      if (_pending <= 0) {
        _pending = 0;
        _state = DndSaveState.saved;
        notifyListeners();
      }
    } catch (_) {
      _lastFailedWrite = write;
      _pending = 0;
      _state = DndSaveState.error;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    final write = _lastFailedWrite;
    if (write == null) return;
    await save(write);
  }

  void reset() {
    _pending = 0;
    _lastFailedWrite = null;
    _state = DndSaveState.idle;
    notifyListeners();
  }
}

/// Subtle inline status for auto-saving sections: Saving / Saved / Error.
class DndAutoSaveIndicator extends StatelessWidget {
  final DndSaveController controller;

  const DndAutoSaveIndicator({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.state;
        if (state == DndSaveState.idle) return const SizedBox.shrink();

        final Widget leading;
        final String label;
        final Color color;
        switch (state) {
          case DndSaveState.saving:
            leading = DndCircularProgressIndicator(
              size: DndSpinnerSize.compact,
              color: p.textSecondary,
            );
            label = loc.saving;
            color = p.textSecondary;
            break;
          case DndSaveState.saved:
            leading = DndIcon(
              DndIcons.proficiencyProficient,
              size: 14,
              color: p.success,
            );
            label = loc.saved;
            color = p.success;
            break;
          case DndSaveState.error:
            leading = DndIcon(DndIcons.hazard, size: 14, color: p.error);
            label = loc.saveFailed;
            color = p.error;
            break;
          case DndSaveState.idle:
            return const SizedBox.shrink();
        }

        final reduceMotion = DndMotion.reduceMotion(context);
        final row = Row(
          key: ValueKey(state),
          mainAxisSize: MainAxisSize.min,
          children: [
            leading,
            const SizedBox(width: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        );
        final content = state == DndSaveState.error && controller.canRetry
            ? InkWell(
                borderRadius: BorderRadius.circular(DndRadius.sm),
                onTap: controller.retry,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 2,
                  ),
                  child: row,
                ),
              )
            : row;
        return Tooltip(
          message: state == DndSaveState.error
              ? '${loc.saveFailed} · ${loc.retry}'
              : label,
          child: reduceMotion
              ? content
              : AnimatedSwitcher(
                  duration: DndMotion.short,
                  switchInCurve: DndMotion.standardCurve,
                  switchOutCurve: DndMotion.emphasizedCurve,
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: content,
                ),
        );
      },
    );
  }
}

/// Consistent non-blocking feedback for saves, deletes and errors.
void showDndSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  String? iconAsset,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final p = DndPalette.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: isError
          ? Color.alphaBlend(
              p.error.withValues(alpha: p.isDark ? 0.22 : 0.12),
              p.cardElevated,
            )
          : p.cardElevated,
      action: actionLabel != null && onAction != null
          ? SnackBarAction(
              label: actionLabel,
              textColor: p.gold,
              onPressed: onAction,
            )
          : null,
      content: Row(
        children: [
          DndIcon(
            iconAsset ??
                (isError ? DndIcons.hazard : DndIcons.proficiencyProficient),
            size: 18,
            color: isError ? p.error : p.success,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                height: 1.35,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void showDndErrorSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  showDndSnackBar(
    context,
    message,
    isError: true,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}
