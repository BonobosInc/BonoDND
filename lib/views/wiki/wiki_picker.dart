import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_picker.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_category_view.dart';
import 'package:dnd/views/wiki/wiki_navigation.dart';

typedef WikiPickerLabelBuilder = String Function(
  int count,
  AppLocalizations loc,
);

/// Opens a direct new-wiki category browser in multi-select mode.
///
/// Returns the selected entries in selection order, or null when cancelled.
Future<List<T>?> pushWikiMultiPicker<T>({
  required BuildContext context,
  required WikiParser parser,
  required WikiCategory category,
  required String title,
  String? iconAsset,
  Widget? banner,
  WikiPickerLabelBuilder? confirmLabel,
  int? minSelection,
  int? maxSelection,
  bool weaponPicker = false,
  bool Function(dynamic entry)? entryFilter,
  Iterable<dynamic> initialSelection = const [],
}) async {
  final catalog = WikiCatalog(parser);
  final userState = WikiUserState();
  final session = WikiPickerSession(
    mode: WikiPickerMode.multi,
    category: category,
    entryFilter: entryFilter,
    minSelection: minSelection,
    maxSelection: maxSelection,
    initialSelection: initialSelection,
  );
  try {
    final result = await DndNavigator.push<List<dynamic>>(
      context,
      (_) => WikiCategoryPage(
        category: category,
        catalog: catalog,
        userState: userState,
        callbacks: WikiEntryCallbacks(catalog: catalog, picker: session),
        pickerTitle: title,
        pickerIconAsset: iconAsset,
        pickerBanner: banner,
        pickerConfirmLabel: confirmLabel,
        weaponPicker: weaponPicker,
      ),
    );
    if (result == null) return null;
    return result.whereType<T>().toList();
  } finally {
    session.dispose();
    catalog.dispose();
    userState.dispose();
  }
}

/// Opens a direct new-wiki category browser in single-select mode.
///
/// Returns the selected entry, or null when cancelled.
Future<T?> pushWikiSinglePicker<T>({
  required BuildContext context,
  required WikiParser parser,
  required WikiCategory category,
  required String title,
  String? iconAsset,
  Widget? banner,
  bool Function(dynamic entry)? entryFilter,
}) async {
  final catalog = WikiCatalog(parser);
  final userState = WikiUserState();
  final session = WikiPickerSession(
    mode: WikiPickerMode.single,
    category: category,
    entryFilter: entryFilter,
  );
  try {
    final result = await DndNavigator.push<dynamic>(
      context,
      (_) => WikiCategoryPage(
        category: category,
        catalog: catalog,
        userState: userState,
        callbacks: WikiEntryCallbacks(catalog: catalog, picker: session),
        pickerTitle: title,
        pickerIconAsset: iconAsset,
        pickerBanner: banner,
      ),
    );
    return result is T ? result : null;
  } finally {
    session.dispose();
    catalog.dispose();
    userState.dispose();
  }
}

/// Context banner used by constrained pickers such as creator spell selection.
class WikiPickerBanner extends StatelessWidget {
  final String message;
  final IconData icon;

  const WikiPickerBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          p.gold.withValues(alpha: p.isDark ? 0.12 : 0.08),
          p.surfaceAlt,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: p.gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
