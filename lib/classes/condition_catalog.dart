import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class ConditionOption {
  final String key;
  final String Function(AppLocalizations loc) label;
  final String iconAsset;

  const ConditionOption({
    required this.key,
    required this.label,
    required this.iconAsset,
  });
}

/// Canonical selectable conditions shared by the condition picker and icon
/// lookups. Stored condition values remain localized labels.
class ConditionCatalog {
  const ConditionCatalog._();

  static final List<ConditionOption> options = List.unmodifiable([
    _option('blinded', (loc) => loc.conditionBlind),
    _option('restrained', (loc) => loc.conditionRestrained),
    _option('stunned', (loc) => loc.conditionStunned),
    _option('paralyzed', (loc) => loc.conditionParalyzed),
    _option('exhaustion', (loc) => loc.conditionExhaustion),
    _option('poisoned', (loc) => loc.conditionPoisoned),
    _option('frightened', (loc) => loc.conditionFrightened),
    _option('grappled', (loc) => loc.conditionGrappled),
    _option('petrified', (loc) => loc.conditionPetrified),
    _option('charmed', (loc) => loc.conditionCharmed),
    _option('deafened', (loc) => loc.conditionDeafened),
    _option('unconscious', (loc) => loc.conditionUnconscious),
    _option('prone', (loc) => loc.conditionProne),
    _option('incapacitated', (loc) => loc.conditionIncapacitated),
    _option('invisible', (loc) => loc.conditionInvisible),
    _option('silenced', (loc) => loc.conditionSilenced),
    _option('sleep', (loc) => loc.conditionSleep),
  ]);

  static ConditionOption _option(
    String key,
    String Function(AppLocalizations loc) label,
  ) {
    return ConditionOption(
      key: key,
      label: label,
      iconAsset: DndIcons.conditionIcon(key),
    );
  }

  static String _normalize(String? value) =>
      (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Resolves a stored condition value (canonical key, English or German
  /// localized label) to its picker option, if known.
  static ConditionOption? optionFor(String? condition, AppLocalizations loc) {
    final normalized = _normalize(condition);
    if (normalized.isEmpty) return null;
    for (final option in options) {
      if (normalized == option.key ||
          normalized == _normalize(option.label(loc))) {
        return option;
      }
    }
    final resolvedAsset = DndIcons.conditionIcon(condition);
    for (final option in options) {
      if (resolvedAsset == option.iconAsset) return option;
    }
    return null;
  }
}
