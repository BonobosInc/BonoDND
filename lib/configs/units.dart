import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Display/input unit system. Stored values always stay canonical imperial.
enum UnitSystem { imperial, metric }

const String unitSystemPrefKey = 'unit_system';

final ValueNotifier<UnitSystem> appUnits = ValueNotifier(UnitSystem.imperial);

Future<void> loadUnitsPreference() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(unitSystemPrefKey);
    appUnits.value = raw == 'metric' ? UnitSystem.metric : UnitSystem.imperial;
  } catch (_) {
    appUnits.value = UnitSystem.imperial;
  }
}

Future<void> saveUnitsPreference(UnitSystem units) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    unitSystemPrefKey,
    units == UnitSystem.metric ? 'metric' : 'imperial',
  );
}

const double feetToMeters = 0.3048;
const double poundsToKilograms = 0.45359237;
const double centimetersPerInch = 2.54;

String trimDecimal(double value, {int decimals = 2}) {
  var text = value.toStringAsFixed(decimals);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    text = text.replaceFirst(RegExp(r'\.$'), '');
  }
  if (text == '-0') text = '0';
  return text;
}

double? _parseNumber(String raw) =>
    double.tryParse(raw.trim().replaceAll(',', '.'));

final RegExp _weightPattern = RegExp(
  r'^([0-9]+(?:[.,][0-9]+)?)\s*(kg|kilograms?|lb|lbs?|pounds?)?$',
  caseSensitive: false,
);

final RegExp _singleLengthPattern = RegExp(
  r'''^([0-9]+(?:[.,][0-9]+)?)\s*(ft\.?|feet|foot|'|m|meters?|metres?)?$''',
  caseSensitive: false,
);

final RegExp _feetTokenPattern = RegExp(
  r'''([0-9]+(?:[.,][0-9]+)?)\s*(?:ft\.?|feet|foot|')''',
  caseSensitive: false,
);

final RegExp _meterTokenPattern = RegExp(
  r'([0-9]+(?:[.,][0-9]+)?)\s*(?:m|meters?|metres?)(?![A-Za-z])',
  caseSensitive: false,
);

/// Returns the display unit symbol for weights.
String weightUnitSymbol([UnitSystem? units]) =>
    (units ?? appUnits.value) == UnitSystem.metric ? 'kg' : 'lb';

/// Returns the display unit symbol for lengths/speeds.
String lengthUnitSymbol([UnitSystem? units]) =>
    (units ?? appUnits.value) == UnitSystem.metric ? 'm' : 'ft';

double? _poundsFromStoredWeight(String raw) {
  final match = _weightPattern.firstMatch(raw.trim());
  if (match == null) return null;
  final number = _parseNumber(match.group(1)!);
  if (number == null) return null;
  final unit = (match.group(2) ?? '').toLowerCase();
  final isMetric = unit == 'kg' || unit.startsWith('kilogram');
  return isMetric ? number / poundsToKilograms : number;
}

/// Formats a stored pound value for display, converting to kg when metric.
/// Non-numeric text (for example "varies") is preserved verbatim.
String? formatDndWeight(String? raw, {UnitSystem? units}) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  final pounds = _poundsFromStoredWeight(value);
  if (pounds == null) return value;
  final system = units ?? appUnits.value;
  if (system == UnitSystem.metric) {
    return '${trimDecimal(pounds * poundsToKilograms, decimals: 1)} kg';
  }
  return '${trimDecimal(pounds, decimals: 2)} lb';
}

/// Converts a stored pound value into the editable numeric string for the
/// active unit system (without the unit symbol).
String weightInputValue(String? raw, {UnitSystem? units}) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return '';
  final pounds = _poundsFromStoredWeight(value);
  if (pounds == null) return value;
  final system = units ?? appUnits.value;
  if (system == UnitSystem.metric) {
    return trimDecimal(pounds * poundsToKilograms, decimals: 1);
  }
  return trimDecimal(pounds, decimals: 2);
}

/// Converts user weight input in the active unit system back to canonical
/// pounds for storage. Free text is kept as-is.
String canonicalWeightFromInput(String input, {UnitSystem? units}) {
  final value = input.trim();
  if (value.isEmpty) return '';
  final system = units ?? appUnits.value;
  final match = _weightPattern.firstMatch(value);
  if (match == null) return value;
  final number = _parseNumber(match.group(1)!);
  if (number == null) return value;
  final unit = (match.group(2) ?? '').toLowerCase();
  final hasExplicitUnit = unit.isNotEmpty;
  final isMetric = unit == 'kg' || unit.startsWith('kilogram');
  if (system == UnitSystem.imperial && hasExplicitUnit && !isMetric) {
    return value;
  }
  final pounds = hasExplicitUnit
      ? (isMetric ? number / poundsToKilograms : number)
      : (system == UnitSystem.metric ? number / poundsToKilograms : number);
  return trimDecimal(pounds, decimals: 2);
}

/// Formats a stored feet value (or text such as reach) for display.
/// Supports pure numbers, `ft`/`feet`, and metric `m`/`meter` values.
String formatDndLength(String? raw, {UnitSystem? units}) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return value;
  final system = units ?? appUnits.value;
  final single = _singleLengthPattern.firstMatch(value);
  if (single != null) {
    final number = _parseNumber(single.group(1)!);
    if (number != null) {
      final unit = (single.group(2) ?? '').toLowerCase();
      final isMetricUnit = unit.startsWith('m');
      final feet = isMetricUnit ? number / feetToMeters : number;
      if (system == UnitSystem.metric) {
        return '${trimDecimal(feet * feetToMeters, decimals: 1)} m';
      }
      if (isMetricUnit) {
        return '${trimDecimal(feet, decimals: 1)} ft';
      }
      if (unit.isEmpty) {
        return '${trimDecimal(feet, decimals: 2)} ft';
      }
      // Preserve authored imperial strings such as "150 feet".
      return value;
    }
  }
  if (system == UnitSystem.metric) {
    return value.replaceAllMapped(_feetTokenPattern, (match) {
      final number = _parseNumber(match.group(1)!) ?? 0;
      return '${trimDecimal(number * feetToMeters, decimals: 1)} m';
    });
  }
  return value.replaceAllMapped(_meterTokenPattern, (match) {
    final number = _parseNumber(match.group(1)!) ?? 0;
    return '${trimDecimal(number / feetToMeters, decimals: 1)} ft';
  });
}

/// Converts editor input for length fields back to canonical feet text.
String canonicalLengthFromInput(String input, {UnitSystem? units}) {
  final value = input.trim();
  if (value.isEmpty) return '';
  final system = units ?? appUnits.value;
  final single = _singleLengthPattern.firstMatch(value);
  if (single != null) {
    final number = _parseNumber(single.group(1)!);
    if (number != null) {
      final unit = (single.group(2) ?? '').toLowerCase();
      final isMetricUnit = unit.startsWith('m');
      final isFeetUnit =
          unit.startsWith('ft') ||
          unit.startsWith('feet') ||
          unit.startsWith('foot') ||
          unit == "'";
      if (system == UnitSystem.metric || isMetricUnit) {
        final feet = isFeetUnit
            ? number
            : (isMetricUnit || unit.isEmpty ? number / feetToMeters : number);
        if (system == UnitSystem.metric) {
          return '${trimDecimal(feet, decimals: 1)} ft';
        }
      }
      return '${trimDecimal(isFeetUnit ? number : number / feetToMeters, decimals: 1)} ft';
    }
  }
  if (system == UnitSystem.metric) {
    return value.replaceAllMapped(_meterTokenPattern, (match) {
      final number = _parseNumber(match.group(1)!) ?? 0;
      return '${trimDecimal(number / feetToMeters, decimals: 1)} ft';
    });
  }
  return value;
}

final RegExp _cmPattern = RegExp(
  r'^([0-9]+(?:[.,][0-9]+)?)\s*(cm|centimeters?|centimetres?)$',
  caseSensitive: false,
);
final RegExp _metersOnlyPattern = RegExp(
  r'^([0-9]+(?:[.,][0-9]+)?)\s*(m|meters?|metres?)$',
  caseSensitive: false,
);
final RegExp _feetInchesPattern = RegExp(
  r'''^([0-9]+(?:\.[0-9]+)?)\s*(?:ft|feet|foot|')\s*(?:([0-9]+(?:\.[0-9]+)?)\s*(?:in|inch|inches|")?)?$''',
  caseSensitive: false,
);

double? _centimetersFromHeight(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return null;
  final cm = _cmPattern.firstMatch(value);
  if (cm != null) return _parseNumber(cm.group(1)!);
  final m = _metersOnlyPattern.firstMatch(value);
  if (m != null) {
    final number = _parseNumber(m.group(1)!);
    return number == null ? null : number * 100;
  }
  final ftIn = _feetInchesPattern.firstMatch(value);
  if (ftIn != null) {
    final feet = _parseNumber(ftIn.group(1)!) ?? 0;
    final inches = ftIn.group(2) != null
        ? (_parseNumber(ftIn.group(2)!) ?? 0)
        : 0;
    return (feet * 12 + inches) * centimetersPerInch;
  }
  return null;
}

/// Formats a stored height for display. Numeric values with explicit units
/// convert between metric centimetres and imperial feet/inches.
String formatProfileHeight(String raw, {UnitSystem? units}) {
  final value = raw.trim();
  if (value.isEmpty) return value;
  final system = units ?? appUnits.value;
  final centimeters = _centimetersFromHeight(value);
  if (centimeters == null) return value;
  if (system == UnitSystem.metric) {
    return '${trimDecimal(centimeters, decimals: 1)} cm';
  }
  final totalInches = centimeters / centimetersPerInch;
  final feet = totalInches ~/ 12;
  final inches = (totalInches - feet * 12).round();
  final normalizedFeet = inches == 12 ? feet + 1 : feet;
  final normalizedInches = inches == 12 ? 0 : inches;
  return "$normalizedFeet' $normalizedInches\"";
}

/// Converts profile height input in the active unit system to a canonical
/// stored string. Explicit units are respected; free text is preserved.
String canonicalHeightFromInput(String input, {UnitSystem? units}) {
  final value = input.trim();
  if (value.isEmpty) return '';
  final system = units ?? appUnits.value;
  final isFeetInput = _feetInchesPattern.hasMatch(value);
  final isMetricInputValue =
      cmPatternMatches(value) || metersPatternMatches(value);
  if (system == UnitSystem.imperial) {
    if (isFeetInput) return value;
    if (isMetricInputValue) {
      final cm = _centimetersFromHeight(value);
      if (cm == null) return value;
      return formatProfileHeight(
        '${trimDecimal(cm, decimals: 1)} cm',
        units: UnitSystem.imperial,
      );
    }
    final numeric = _parseNumber(value);
    if (numeric == null) return value;
    return _formatFeetFromInches(numeric * 12);
  }
  if (isMetricInputValue || isFeetInput) {
    final cm = _centimetersFromHeight(value);
    if (cm == null) return value;
    return '${trimDecimal(cm, decimals: 1)} cm';
  }
  final numeric = _parseNumber(value);
  if (numeric == null) return value;
  return '${trimDecimal(numeric, decimals: 1)} cm';
}

bool cmPatternMatches(String value) => _cmPattern.hasMatch(value);
bool metersPatternMatches(String value) => _metersOnlyPattern.hasMatch(value);

String _formatFeetFromInches(double totalInches) {
  final feet = totalInches ~/ 12;
  final inches = (totalInches - feet * 12).round();
  final normalizedFeet = inches == 12 ? feet + 1 : feet;
  final normalizedInches = inches == 12 ? 0 : inches;
  return "$normalizedFeet' $normalizedInches\"";
}

/// Converts a creature/race speed value to a human-readable display string.
String? formatDndSpeed(String? raw, {UnitSystem? units}) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  final formatted = formatDndLength(value, units: units);
  return formatted.isEmpty ? null : formatted;
}
