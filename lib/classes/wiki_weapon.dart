import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';

/// Whether a wiki item entry represents a weapon.
///
/// Exported weapons use item type `M` (melee) or `R` (ranged) and/or carry
/// weapon damage metadata. Legacy fixtures may provide the damage fields
/// without an explicit type code.
bool isWikiWeaponItem(ItemData item) {
  final type = item.type.trim().toUpperCase();
  if (type == 'M' || type == 'R') return true;
  return item.dmg1.trim().isNotEmpty ||
      item.dmg2.trim().isNotEmpty ||
      item.dmgType.trim().isNotEmpty;
}

/// Normalized weapon category code (`M` or `R`) for filtering.
String wikiWeaponTypeCode(ItemData item) {
  final type = item.type.trim().toUpperCase();
  if (type == 'M' || type == 'R') return type;
  if (type.isEmpty) {
    final propertyTokens = item.property
        .split(',')
        .map((part) => part.trim().toUpperCase())
        .where((part) => part.isNotEmpty)
        .toList();
    if (propertyTokens.isNotEmpty && propertyTokens.first == 'R') {
      return 'R';
    }
  }
  return 'M';
}

const Map<String, String> _damageTypeNames = {
  'A': 'Acid',
  'B': 'Bludgeoning',
  'C': 'Cold',
  'F': 'Fire',
  'O': 'Force',
  'L': 'Lightning',
  'N': 'Necrotic',
  'I': 'Poison',
  'P': 'Piercing',
  'Y': 'Psychic',
  'R': 'Radiant',
  'S': 'Slashing',
  'T': 'Thunder',
};

final Map<String, String> _damageTypeNamesByLower = {
  for (final name in _damageTypeNames.values) name.toLowerCase(): name,
};

/// Converts wiki damage type codes (`S`, `P`, `B`, ...) to readable canonical
/// names that [DndIcons.damageIcon] also recognizes.
String wikiWeaponDamageTypeName(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  final tokens = value
      .split(RegExp(r'[,/]'))
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return '';
  final mapped = <String>[];
  for (final token in tokens) {
    final upper = token.toUpperCase();
    final byCode = _damageTypeNames[upper];
    if (byCode != null) {
      if (!mapped.contains(byCode)) mapped.add(byCode);
      continue;
    }
    final byName = _damageTypeNamesByLower[token.toLowerCase()];
    final result = byName ?? token;
    if (!mapped.contains(result)) mapped.add(result);
  }
  return mapped.join(', ');
}

const Map<String, String> _weaponPropertyNames = {
  '2H': 'Two-Handed',
  'A': 'Ammunition',
  'F': 'Finesse',
  'H': 'Heavy',
  'L': 'Light',
  'R': 'Reach',
  'S': 'Special',
  'T': 'Thrown',
  'V': 'Versatile',
};

/// Readable weapon property names, dropping the leading item type code that
/// the exporter prepends (for example `M,V` → `Versatile`).
List<String> wikiWeaponPropertyLabels(ItemData item) {
  final tokens = item.property
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return const [];
  final type = item.type.trim().toUpperCase();
  var start = 0;
  if ((type == 'M' || type == 'R') && tokens.first.toUpperCase() == type) {
    start = 1;
  }
  final labels = <String>[];
  for (final token in tokens.skip(start)) {
    final upper = token.toUpperCase();
    final label = _weaponPropertyNames[upper] ?? token;
    if (!labels.contains(label)) labels.add(label);
  }
  return labels;
}

bool wikiWeaponRequiresAttunement(ItemData item) {
  final detail = item.detail.toLowerCase();
  final text = item.text.toLowerCase();
  return detail.contains('requires attunement') ||
      text.contains('requires attunement');
}

String buildWikiWeaponDescription(ItemData item, AppLocalizations loc) {
  final summary = <String>[];
  if (item.dmg2.trim().isNotEmpty) {
    summary.add('${loc.wikiVersatile}: ${item.dmg2.trim()}');
  }
  final properties = wikiWeaponPropertyLabels(item);
  if (properties.isNotEmpty) {
    summary.add('${loc.wikiProperties}: ${properties.join(', ')}');
  }
  final weightParts = <String>[];
  if (item.weight.trim().isNotEmpty) {
    weightParts.add('${loc.weight}: ${item.weight.trim()} lb');
  }
  if (item.value.trim().isNotEmpty) {
    weightParts.add('${loc.value}: ${item.value.trim()} gp');
  }
  if (weightParts.isNotEmpty) {
    summary.add(weightParts.join(' · '));
  }
  final detail = item.detail.trim();
  if (detail.isNotEmpty) {
    summary.add(detail);
  } else if (item.magic.trim().isNotEmpty) {
    summary.add(loc.wikiMagicItem);
  }
  final body = item.text.trim();
  if (summary.isEmpty) {
    return body.isEmpty ? loc.nodescription : body;
  }
  if (body.isEmpty) return summary.join('\n');
  return '${summary.join('\n')}\n\n$body';
}

class WikiWeaponImportData {
  final String name;
  final String damage;
  final String damageType;
  final String reach;
  final int attunement;
  final String description;

  const WikiWeaponImportData({
    required this.name,
    required this.damage,
    required this.damageType,
    required this.reach,
    required this.attunement,
    required this.description,
  });
}

WikiWeaponImportData mapWikiWeaponItemToCharacter(
  ItemData item,
  AppLocalizations loc,
) {
  return WikiWeaponImportData(
    name: item.name,
    damage: item.dmg1.trim(),
    damageType: wikiWeaponDamageTypeName(item.dmgType),
    reach: item.range.trim(),
    attunement: wikiWeaponRequiresAttunement(item) ? 1 : 0,
    description: buildWikiWeaponDescription(item, loc),
  );
}
