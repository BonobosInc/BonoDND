import 'package:dnd/classes/creator/creator_mechanics.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/l10n/app_localizations.dart';

const Map<String, String> _abilityShortNames = {
  'STR': 'STR',
  'DEX': 'DEX',
  'CON': 'CON',
  'INT': 'INT',
  'WIS': 'WIS',
  'CHA': 'CHA',
};

String wikiAbilityKeyFromRaw(String raw) {
  final normalized = raw.trim().toLowerCase();
  return abilityNamesToKeys[normalized] ?? raw.trim().toUpperCase();
}

String wikiAbilityDisplayName(AppLocalizations loc, String raw) {
  switch (wikiAbilityKeyFromRaw(raw)) {
    case 'STR':
      return loc.strength;
    case 'DEX':
      return loc.dexterity;
    case 'CON':
      return loc.constitution;
    case 'INT':
      return loc.intelligence;
    case 'WIS':
      return loc.wisdom;
    case 'CHA':
      return loc.charisma;
    default:
      return raw.trim();
  }
}

String wikiAbilityShortName(String raw) {
  final key = wikiAbilityKeyFromRaw(raw);
  return _abilityShortNames[key] ?? raw.trim();
}

const Set<String> _smallWords = {
  'a',
  'an',
  'and',
  'as',
  'at',
  'by',
  'for',
  'from',
  'in',
  'of',
  'on',
  'or',
  'the',
  'to',
  'with',
};

/// Converts data keys such as `skill:sleight_of_hand` into readable labels.
String humanizeWikiToken(String raw) {
  var value = raw.trim();
  if (value.contains(':')) {
    value = value.split(':').sublist(1).join(':').trim();
  }
  value = value.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (value.isEmpty) return '';
  final words = value.split(' ');
  final result = <String>[];
  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    final lower = word.toLowerCase();
    if (i > 0 && _smallWords.contains(lower)) {
      result.add(lower);
      continue;
    }
    // Preserve intentional capitalisation such as "GP" or acronyms.
    if (word == word.toUpperCase() && word.length <= 3) {
      result.add(word);
      continue;
    }
    result.add(lower.isEmpty ? lower : '${lower[0].toUpperCase()}${lower.substring(1)}');
  }
  return result.join(' ');
}

String formatWikiAbilityRules(CreatorAbilityRules? rules) {
  if (rules == null || rules.isEmpty) return '';
  final parts = <String>[];
  if (rules.fixed.isNotEmpty) {
    final entries = rules.fixed.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    parts.add(
      entries
          .map(
            (entry) =>
                '${wikiAbilityShortName(entry.key)} +${entry.value}',
          )
          .join(', '),
    );
  }
  for (final choice in rules.choices) {
    if (choice.from.isEmpty) continue;
    final from = choice.from.map(wikiAbilityShortName).join('/');
    final amounts = choice.amounts.map((amount) => '+$amount').join('/');
    parts.add('$from $amounts');
  }
  return parts.join('  •  ');
}

String formatWikiProficiencyGrant(CreatorProficiencyGrant grant) {
  final parts = <String>[];
  for (final option in grant.fixed) {
    final label = humanizeWikiToken(option);
    if (label.isNotEmpty) parts.add(label);
  }
  for (final choice in grant.choices) {
    final options = choice.from
        .map(humanizeWikiToken)
        .where((value) => value.isNotEmpty)
        .join(', ');
    if (options.isEmpty) continue;
    parts.add('Choose ${choice.count} from $options');
  }
  return parts.join(', ');
}

Map<String, List<String>> groupWikiProficiencyGrants(
  List<CreatorProficiencyGrant> grants,
) {
  final grouped = <String, List<String>>{};
  for (final grant in grants) {
    final text = formatWikiProficiencyGrant(grant);
    if (text.trim().isEmpty) continue;
    final kind = grant.kind.trim().toLowerCase().isEmpty
        ? 'skill'
        : grant.kind.trim().toLowerCase();
    grouped.putIfAbsent(kind, () => []).add(text);
  }
  return grouped;
}

String wikiProficiencyLabel(AppLocalizations loc, String kind) {
  switch (kind) {
    case 'skill':
      return loc.skills;
    case 'tool':
      return loc.tools;
    case 'language':
      return loc.languages;
    case 'save':
      return loc.savingThrows;
    case 'armor':
      return loc.armors;
    case 'weapon':
      return loc.weapons;
    case 'expertise':
      return loc.proficiency;
    default:
      return humanizeWikiToken(kind);
  }
}

String formatWikiEquipmentOption(EquipmentOption option) {
  final parts = <String>[];
  for (final item in option.items) {
    final rawName = (item.displayName ?? item.name).trim();
    if (rawName.isEmpty) continue;
    final name = rawName.contains('_') ? humanizeWikiToken(rawName) : rawName;
    parts.add(item.quantity > 1 ? '$name ×${item.quantity}' : name);
  }
  for (final flex in option.flexible) {
    final label = humanizeWikiToken(flex.label);
    if (label.isEmpty) continue;
    parts.add(flex.count > 1 ? '${flex.count} × $label' : label);
  }
  final currency = <String>[];
  if (option.currency.gp > 0) currency.add('${option.currency.gp} GP');
  if (option.currency.sp > 0) currency.add('${option.currency.sp} SP');
  if (option.currency.cp > 0) currency.add('${option.currency.cp} CP');
  if (currency.isNotEmpty) parts.add(currency.join(', '));
  return parts.join(', ');
}

List<String> formatWikiEquipmentGroups(List<EquipmentGroup> groups) {
  final lines = <String>[];
  for (final group in groups) {
    final options = <String>[];
    for (final option in group.options) {
      final summary = formatWikiEquipmentOption(option);
      if (summary.isEmpty) continue;
      final label = option.label.trim().isNotEmpty
          ? option.label.trim()
          : option.key.trim().toUpperCase();
      options.add(
        group.options.length > 1 && label.isNotEmpty
            ? '$label: $summary'
            : summary,
      );
    }
    if (options.isNotEmpty) lines.add(options.join('  •  '));
  }
  return lines;
}

/// Splits a legacy class proficiency line into saving throws and remaining
/// skill choices. Exporter-authored payloads provide richer skill grants, but
/// the raw first entries are consistently the saving-throw abilities.
({String savingThrows, String remainingProficiencies})
    splitClassProficiency(String raw) {
  final parts = raw
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return (savingThrows: '', remainingProficiencies: '');
  final saves = <String>[];
  final remaining = <String>[];
  var stillSaves = true;
  for (final part in parts) {
    final key = abilityNamesToKeys[part.toLowerCase()];
    if (stillSaves && key != null) {
      saves.add(part);
    } else {
      stillSaves = false;
      remaining.add(part);
    }
  }
  return (
    savingThrows: saves.join(', '),
    remainingProficiencies: remaining.join(', '),
  );
}

String formatClassSkillChoices(ClassData cls, AppLocalizations loc) {
  final mechanics = CreatorMechanics.forClass(cls);
  final skillGrantParts = <String>[];
  for (final grant in mechanics.proficiencyGrants) {
    if (grant.kind.trim().toLowerCase() != 'skill') continue;
    final text = formatWikiProficiencyGrant(grant);
    if (text.isNotEmpty) skillGrantParts.add(text);
  }
  if (skillGrantParts.isNotEmpty) {
    final count = cls.numSkills.trim();
    return count.isEmpty ? skillGrantParts.join(', ') : skillGrantParts.join(', ');
  }
  final raw = splitClassProficiency(cls.proficiency);
  if (raw.remainingProficiencies.isEmpty) return '';
  final count = cls.numSkills.trim();
  return count.isEmpty
      ? raw.remainingProficiencies
      : '${loc.numskills} $count: ${raw.remainingProficiencies}';
}

String formatWikiSpellcastingAbility(
  AppLocalizations loc,
  String rawAbility,
) {
  final trimmed = rawAbility.trim();
  if (trimmed.isEmpty) return '';
  return wikiAbilityDisplayName(loc, trimmed);
}

String wikiModifierLabel(int score) {
  final mod = ((score - 10) / 2).floor();
  return mod >= 0 ? '+$mod' : '$mod';
}

/// Converts legacy list strings that still contain Python-style map fragments
/// (for example `cold, fire, {'resist': ['piercing'], 'note': '...'}`) into
/// a readable list. Plain strings are returned unchanged.
String humanizeWikiLegacyList(String raw) {
  final trimmed = raw.trim();
  final brace = trimmed.indexOf('{');
  if (brace < 0) return trimmed;
  final prefix = trimmed
      .substring(0, brace)
      .trim()
      .replaceAll(RegExp(r',\s*$'), '')
      .trim();
  final tail = trimmed.substring(brace);
  final values = <String>[];
  final listPattern = RegExp(
    r"'[^']+'\s*:\s*\[([^\]]*)\]",
    dotAll: true,
  );
  for (final match in listPattern.allMatches(tail)) {
    final content = match.group(1) ?? '';
    for (final item in RegExp(r"'([^']*)'").allMatches(content)) {
      final value = item.group(1)?.trim() ?? '';
      if (value.isNotEmpty) values.add(value);
    }
  }
  final noteMatch = RegExp(r"'note'\s*:\s*'([^']*)'").firstMatch(tail);
  final note = noteMatch?.group(1)?.trim() ?? '';
  final parts = <String>[
    if (prefix.isNotEmpty) prefix,
    ...values,
  ];
  final joined = parts.join(', ');
  if (note.isEmpty) return joined;
  if (joined.isEmpty) return note;
  if (note.startsWith('(') && note.endsWith(')')) {
    return '$joined $note';
  }
  return '$joined ($note)';
}

/// Removes a synthetic "Source" trait that older imports stored separately
/// from the entry's provenance metadata.
List<Trait> visibleCreatureTraits(Creature creature, WikiEntryMeta? meta) {
  if (meta == null) return creature.traits;
  return creature.traits
      .where((trait) => trait.name.trim().toLowerCase() != 'source')
      .toList();
}
