/// Canonical weapon property codes used by the wiki XML exporter.
const Map<String, String> weaponPropertyLabelsByCode = {
  '2H': 'Two-Handed',
  'A': 'Ammunition',
  'AF': 'Ammunition',
  'BF': 'Burst Fire',
  'F': 'Finesse',
  'H': 'Heavy',
  'L': 'Light',
  'LD': 'Loading',
  'R': 'Reach',
  'RLD': 'Reload',
  'S': 'Special',
  'T': 'Thrown',
  'V': 'Versatile',
  'VST': 'Vestige',
};

String? weaponPropertyLabelForCode(String code) =>
    weaponPropertyLabelsByCode[code.trim().toUpperCase()];

/// Normalizes source-qualified wiki tokens such as `F|XPHB` into readable
/// labels. Custom property text without a known code is left unchanged.
String normalizeWeaponPropertyToken(String token) {
  final trimmed = token.trim();
  if (trimmed.isEmpty) return '';
  final separator = trimmed.indexOf('|');
  if (separator > 0) {
    final code = trimmed.substring(0, separator).trim();
    final label = weaponPropertyLabelForCode(code);
    if (label != null) return label;
  }
  return trimmed;
}
