import 'package:material_ui/material_ui.dart';

import 'package:dnd/l10n/app_localizations.dart';

/// Shared save action for wiki editors with a busy indicator and tooltip.
class WikiEditorSaveButton extends StatelessWidget {
  final bool isSaving;
  final VoidCallback? onPressed;

  const WikiEditorSaveButton({
    super.key,
    required this.isSaving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return IconButton(
      tooltip: loc.save,
      onPressed: isSaving ? null : onPressed,
      icon: isSaving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.save),
    );
  }
}

const List<String> canonicalSpellSchoolCodes = [
  'A',
  'C',
  'D',
  'E',
  'V',
  'I',
  'N',
  'T',
];

const Map<String, String> _schoolNameAliases = {
  'abjuration': 'A',
  'bannmagie': 'A',
  'conjuration': 'C',
  'beschw\u00f6rung': 'C',
  'divination': 'D',
  'weissagung': 'D',
  'enchantment': 'E',
  'verzauberung': 'E',
  'verzauberungen': 'E',
  'evocation': 'V',
  'hervorrufungszauber': 'V',
  'illusion': 'I',
  'necromancy': 'N',
  'nekromantie': 'N',
  'nekromantiezauber': 'N',
  'transmutation': 'T',
  'verwandlung': 'T',
  'verwandlungszauber': 'T',
};

/// Normalizes a stored spell school value to a canonical single-letter code.
/// Returns null for empty or unrecognized values so the editor can ask the
/// user to choose instead of storing "No School".
String? normalizeSpellSchoolCode(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  final upper = value.toUpperCase();
  if (upper == 'EN') return 'E';
  if (upper == 'EV') return 'V';
  if (canonicalSpellSchoolCodes.contains(upper)) return upper;
  return _schoolNameAliases[value.toLowerCase()];
}

bool parseSpellRitualFlag(String? raw) {
  final upper = raw?.trim().toUpperCase() ?? '';
  return upper == 'YES' || upper == 'TRUE' || upper == '1';
}
