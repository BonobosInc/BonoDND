import 'dart:convert';

import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:xml/xml.dart' as xml;

class WikiXmlParseResult {
  final Map<String, List<dynamic>> entries;
  final List<String> warnings;

  const WikiXmlParseResult({required this.entries, required this.warnings});
}

List<xml.XmlElement> _children(xml.XmlElement element, String tag) {
  return element.childElements
      .where((child) => child.name.local == tag)
      .toList();
}

String _firstText(xml.XmlElement element, String tag, {String fallback = ''}) {
  final children = _children(element, tag);
  if (children.isEmpty) return fallback;
  return children.first.innerText;
}

String? _creatorJson(xml.XmlElement element) {
  final raw = _firstText(element, 'creator').trim();
  return raw.isEmpty ? null : raw;
}

String _joinedTexts(xml.XmlElement element, {String fallback = ''}) {
  final children = _children(element, 'text');
  if (children.isEmpty) return fallback;
  return children.map((child) => child.innerText).join('\n');
}

int? _tryInt(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  return int.tryParse(trimmed);
}

int _leadingInt(String value) {
  final match = RegExp(r'-?\d+').firstMatch(value);
  return match == null ? 0 : int.tryParse(match.group(0)!) ?? 0;
}

WikiEntryMeta _metaFor(xml.XmlElement element) {
  final attributes = <String, String>{
    for (final attribute in element.attributes)
      attribute.name.local: attribute.value,
  };
  final textValues = <String>[];
  // The exporter stores monster provenance in a trait named "Source" whose
  // text omits the "Source:" prefix used elsewhere.
  for (final trait in _children(element, 'trait')) {
    if (_firstText(trait, 'name').trim().toLowerCase() == 'source') {
      final content = _joinedTexts(trait).trim();
      if (content.isNotEmpty) textValues.add('Source: $content');
    }
  }
  textValues.addAll(
    element.findAllElements('text').map((node) => node.innerText),
  );
  return parseXmlProvenance(attributes, textValues, origin: 'imported');
}

List<ClassData> parseClassesXml(xml.XmlDocument document) {
  final result = <ClassData>[];
  final root = document.rootElement;
  for (final element in _children(root, 'class')) {
    final name = _firstText(element, 'name').trim();
    if (name.isEmpty) throw const FormatException('Class has no name');
    final autolevels = <Autolevel>[];
    for (final levelElement in _children(element, 'autolevel')) {
      final level = levelElement.getAttribute('level') ?? 'N/A';
      final features = <FeatureData>[];
      for (final featureElement in _children(levelElement, 'feature')) {
        final featureName = _firstText(featureElement, 'name').trim();
        final featureText = _joinedTexts(
          featureElement,
          fallback: 'Keine Beschreibung vorhanden.',
        );
        features.add(FeatureData(name: featureName, description: featureText));
      }
      Slots? slots;
      final slotsChildren = _children(levelElement, 'slots');
      if (slotsChildren.isNotEmpty) {
        final slotsText = slotsChildren.first.innerText;
        final values = slotsText
            .split(',')
            .map((slot) => int.tryParse(slot.trim()) ?? 0)
            .toList();
        if (values.isNotEmpty) slots = Slots(slots: values);
      }
      autolevels.add(
        Autolevel(
          level: level,
          features: features.isEmpty ? null : features,
          slots: slots,
        ),
      );
    }
    result.add(
      ClassData(
        name: name,
        hd: _firstText(element, 'hd', fallback: 'N/A'),
        proficiency: _firstText(element, 'proficiency', fallback: 'N/A'),
        spellAbility: _firstText(element, 'spellAbility'),
        numSkills: _firstText(element, 'numSkills', fallback: 'N/A'),
        armor: _firstText(element, 'armor'),
        weapons: _firstText(element, 'weapons'),
        tools: _firstText(element, 'tools'),
        wealth: _firstText(element, 'wealth'),
        creatorJson: _creatorJson(element),
        autolevels: autolevels,
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

List<RaceData> parseRacesXml(xml.XmlDocument document) {
  final result = <RaceData>[];
  final root = document.rootElement;
  for (final element in _children(root, 'race')) {
    final name = _firstText(element, 'name').trim();
    if (name.isEmpty) throw const FormatException('Race has no name');
    final traits = <FeatureData>[];
    for (final traitElement in _children(element, 'trait')) {
      final traitName = _firstText(traitElement, 'name', fallback: 'N/A');
      final traitText = _joinedTexts(
        traitElement,
        fallback: 'Keine Beschreibung vorhanden.',
      );
      traits.add(FeatureData(name: traitName, description: traitText));
    }
    result.add(
      RaceData(
        name: name,
        size: _firstText(element, 'size', fallback: 'N/A'),
        speed: _tryInt(_firstText(element, 'speed')) ?? 0,
        ability: _firstText(element, 'ability', fallback: 'N/A'),
        proficiency: _firstText(element, 'proficiency', fallback: 'Keine'),
        spellAbility: _firstText(element, 'spellAbility', fallback: 'Keine'),
        traits: traits,
        creatorJson: _creatorJson(element),
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

List<BackgroundData> parseBackgroundsXml(xml.XmlDocument document) {
  final result = <BackgroundData>[];
  final root = document.rootElement;
  for (final element in _children(root, 'background')) {
    final name = _firstText(element, 'name').trim();
    if (name.isEmpty) throw const FormatException('Background has no name');
    final traits = <FeatureData>[];
    for (final traitElement in _children(element, 'trait')) {
      final traitName = _firstText(traitElement, 'name', fallback: 'N/A');
      final traitText = _joinedTexts(
        traitElement,
        fallback: 'Keine Beschreibung vorhanden.',
      );
      traits.add(FeatureData(name: traitName, description: traitText));
    }
    result.add(
      BackgroundData(
        name: name,
        proficiency: _firstText(element, 'proficiency', fallback: 'N/A'),
        traits: traits,
        creatorJson: _creatorJson(element),
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

List<FeatData> parseFeatsXml(xml.XmlDocument document) {
  final result = <FeatData>[];
  final root = document.rootElement;
  for (final element in _children(root, 'feat')) {
    final name = _firstText(element, 'name').trim();
    if (name.isEmpty) throw const FormatException('Feat has no name');
    final prerequisiteText = _firstText(element, 'prerequisite');
    final modifiers = <FeatModifier>[];
    for (final modifierElement in _children(element, 'modifier')) {
      modifiers.add(
        FeatModifier(
          text: modifierElement.innerText.trim(),
          category: modifierElement.getAttribute('category') ?? '',
        ),
      );
    }
    result.add(
      FeatData(
        name: name,
        prerequisite: prerequisiteText.isEmpty ? null : prerequisiteText,
        text: _joinedTexts(element, fallback: 'Keine Beschreibung vorhanden.'),
        modifier: modifiers.isNotEmpty ? modifiers.first.text : null,
        modifiers: modifiers,
        proficiency: _firstText(element, 'proficiency'),
        creatorJson: _creatorJson(element),
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

List<SpellData> parseSpellsXml(xml.XmlDocument document) {
  final result = <SpellData>[];
  final root = document.rootElement;
  for (final element in _children(root, 'spell')) {
    final name = _firstText(element, 'name').trim().replaceAll('*', '');
    if (name.isEmpty) throw const FormatException('Spell has no name');
    final classesText = _firstText(element, 'classes');
    final classes = classesText
        .split(',')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    final rolls = _children(element, 'roll')
        .map((roll) => roll.innerText.trim())
        .where((roll) => roll.isNotEmpty)
        .toList();
    result.add(
      SpellData(
        name: name,
        classes: classes,
        level: _firstText(element, 'level', fallback: 'Zaubertrick'),
        school: _firstText(element, 'school', fallback: 'N/A'),
        ritual: _firstText(element, 'ritual', fallback: 'N/A'),
        time: _firstText(element, 'time', fallback: 'N/A'),
        range: _firstText(element, 'range', fallback: 'N/A'),
        components: _firstText(element, 'components', fallback: 'N/A'),
        duration: _firstText(element, 'duration', fallback: 'N/A'),
        text: _joinedTexts(element, fallback: 'Keine Beschreibung vorhanden.'),
        rolls: rolls,
        automation: normalizeRollAutomationJson(
          _firstText(element, 'automation'),
        ),
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

List<Creature> parseCreaturesXml(xml.XmlDocument document) {
  final result = <Creature>[];
  final root = document.rootElement;
  for (final element in _children(root, 'monster')) {
    final name = _firstText(element, 'name').trim();
    if (name.isEmpty) throw const FormatException('Monster has no name');
    final acText = _firstText(element, 'ac');
    final hpText = _firstText(element, 'hp');
    final maxHP = _leadingInt(hpText);
    final traits = <Trait>[];
    for (final traitElement in _children(element, 'trait')) {
      traits.add(
        Trait(
          name: _firstText(traitElement, 'name', fallback: 'N/A'),
          description: _joinedTexts(traitElement),
        ),
      );
    }
    final actions = <CAction>[];
    for (final actionElement in _children(element, 'action')) {
      final attackText = _firstText(actionElement, 'attack');
      actions.add(
        CAction(
          name: _firstText(actionElement, 'name', fallback: 'N/A'),
          description: _joinedTexts(actionElement),
          attack: attackText.isEmpty ? null : attackText,
        ),
      );
    }
    final legendary = <Legendary>[];
    for (final legendaryElement in _children(element, 'legendary')) {
      legendary.add(
        Legendary(
          name: _firstText(legendaryElement, 'name', fallback: 'N/A'),
          description: _joinedTexts(legendaryElement),
        ),
      );
    }
    result.add(
      Creature(
        name: name,
        size: _firstText(element, 'size', fallback: 'N/A'),
        type: _firstText(element, 'type', fallback: 'N/A'),
        alignment: _firstText(element, 'alignment', fallback: 'N/A'),
        ac: _leadingInt(acText),
        acText: acText,
        hpText: hpText,
        maxHP: maxHP,
        currentHP: maxHP,
        speed: _firstText(element, 'speed', fallback: 'N/A'),
        str: _leadingInt(_firstText(element, 'str')),
        dex: _leadingInt(_firstText(element, 'dex')),
        con: _leadingInt(_firstText(element, 'con')),
        intScore: _leadingInt(_firstText(element, 'int')),
        wis: _leadingInt(_firstText(element, 'wis')),
        cha: _leadingInt(_firstText(element, 'cha')),
        saves: _firstText(element, 'save'),
        skills: _firstText(element, 'skill'),
        resistances: _firstText(element, 'resist'),
        vulnerabilities: _firstText(element, 'vulnerable'),
        immunities: _firstText(element, 'immune'),
        conditionImmunities: _firstText(element, 'conditionImmune'),
        senses: _firstText(element, 'senses'),
        passivePerception: _leadingInt(_firstText(element, 'passive')),
        languages: _firstText(element, 'languages'),
        cr: _firstText(element, 'cr'),
        spells: _firstText(element, 'spells'),
        slots: _firstText(element, 'slots'),
        environment: _firstText(element, 'environment'),
        traits: traits,
        actions: actions,
        legendaryActions: legendary,
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

List<ItemData> parseItemsXml(xml.XmlDocument document) {
  final result = <ItemData>[];
  final root = document.rootElement;
  for (final element in _children(root, 'item')) {
    final name = _firstText(element, 'name').trim();
    if (name.isEmpty) throw const FormatException('Item has no name');
    result.add(
      ItemData(
        name: name,
        type: _firstText(element, 'type'),
        weight: _firstText(element, 'weight', fallback: '0'),
        value: _firstText(element, 'value', fallback: '0'),
        text: _joinedTexts(element),
        magic: _firstText(element, 'magic'),
        detail: _firstText(element, 'detail'),
        dmg1: _firstText(element, 'dmg1'),
        dmg2: _firstText(element, 'dmg2'),
        dmgType: _firstText(element, 'dmgType'),
        property: _firstText(element, 'property'),
        range: _firstText(element, 'range'),
        ac: _firstText(element, 'ac'),
        strength: _firstText(element, 'strength'),
        stealth: _firstText(element, 'stealth'),
        automation: normalizeRollAutomationJson(
          _firstText(element, 'automation'),
        ),
        meta: _metaFor(element),
      ),
    );
  }
  return result;
}

WikiXmlParseResult parseCompendiumXml(String xmlData) {
  final document = xml.XmlDocument.parse(xmlData);
  final root = document.rootElement;
  if (root.name.local != 'compendium') {
    throw const FormatException('Not a compendium XML file');
  }
  final entries = <String, List<dynamic>>{
    'classes': <ClassData>[],
    'races': <RaceData>[],
    'backgrounds': <BackgroundData>[],
    'feats': <FeatData>[],
    'spells': <SpellData>[],
    'creatures': <Creature>[],
    'items': <ItemData>[],
  };
  final warnings = <String>[];

  void collect<T>(String rootTag, String category, List<T> parsed) {
    for (final element in _children(root, rootTag)) {
      var name = '';
      try {
        name = _firstText(element, 'name').trim();
      } catch (_) {
        name = '';
      }
      if (name.isEmpty) {
        warnings.add('$category: skipped an entry with no name.');
        continue;
      }
      try {
        // Parse each element individually so one bad entry does not abort the
        // whole import.
        final singleRoot = xml.XmlElement(
          xml.XmlName.parts('entry'),
          const {},
          [element.copy()],
        );
        final doc = xml.XmlDocument([singleRoot]);
        switch (category) {
          case 'classes':
            (entries['classes'] as List).addAll(parseClassesXml(doc));
            break;
          case 'races':
            (entries['races'] as List).addAll(parseRacesXml(doc));
            break;
          case 'backgrounds':
            (entries['backgrounds'] as List).addAll(parseBackgroundsXml(doc));
            break;
          case 'feats':
            (entries['feats'] as List).addAll(parseFeatsXml(doc));
            break;
          case 'spells':
            (entries['spells'] as List).addAll(parseSpellsXml(doc));
            break;
          case 'creatures':
            (entries['creatures'] as List).addAll(parseCreaturesXml(doc));
            break;
          case 'items':
            (entries['items'] as List).addAll(parseItemsXml(doc));
            break;
        }
      } catch (error) {
        warnings.add(
          '$category "$name": skipped (${error.toString().split('\n').first}).',
        );
      }
    }
  }

  collect('class', 'classes', const <ClassData>[]);
  collect('race', 'races', const <RaceData>[]);
  collect('background', 'backgrounds', const <BackgroundData>[]);
  collect('feat', 'feats', const <FeatData>[]);
  collect('spell', 'spells', const <SpellData>[]);
  collect('monster', 'creatures', const <Creature>[]);
  collect('item', 'items', const <ItemData>[]);
  return WikiXmlParseResult(entries: entries, warnings: warnings);
}

// ---------------------------------------------------------------------------
// Export
// ---------------------------------------------------------------------------

Map<String, String> _provenanceAttributes(dynamic entry) {
  final attributes = <String, String>{};
  final meta = wikiEntryMeta(entry);
  if (meta == null) return attributes;
  if (meta.source.trim().isNotEmpty) {
    attributes['source'] = meta.source.trim();
  }
  if (meta.sourceName.trim().isNotEmpty) {
    attributes['sourceName'] = meta.sourceName.trim();
  }
  if (meta.edition.trim().isNotEmpty) {
    attributes['edition'] = meta.edition.trim();
  }
  if (meta.page.trim().isNotEmpty) {
    attributes['page'] = meta.page.trim();
  }
  if (meta.otherSources.isNotEmpty) {
    attributes['otherSources'] = jsonEncode(
      meta.otherSources.map((source) => source.toJson()).toList(),
    );
  }
  if (meta.modified) attributes['modified'] = 'YES';
  return attributes;
}

void _writeTexts(xml.XmlBuilder builder, String value) {
  final parts = value.split('\n');
  for (final part in parts) {
    builder.element('text', nest: part);
  }
}

void _writeClass(xml.XmlBuilder builder, ClassData data) {
  builder.element(
    'class',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      builder.element('hd', nest: data.hd);
      builder.element('proficiency', nest: data.proficiency);
      builder.element('spellAbility', nest: data.spellAbility);
      builder.element('numSkills', nest: data.numSkills);
      if (data.armor.isNotEmpty) builder.element('armor', nest: data.armor);
      if (data.weapons.isNotEmpty) {
        builder.element('weapons', nest: data.weapons);
      }
      if (data.tools.isNotEmpty) builder.element('tools', nest: data.tools);
      if (data.wealth.isNotEmpty) builder.element('wealth', nest: data.wealth);
      for (final level in data.autolevels) {
        builder.element(
          'autolevel',
          attributes: {'level': level.level},
          nest: () {
            for (final feature in level.features ?? const <FeatureData>[]) {
              builder.element(
                'feature',
                nest: () {
                  builder.element('name', nest: feature.name);
                  _writeTexts(builder, feature.description);
                },
              );
            }
            if (level.slots != null && level.slots!.slots.isNotEmpty) {
              builder.element('slots', nest: level.slots!.slots.join(', '));
            }
          },
        );
      }
      _writeCreator(builder, data.creatorJson);
    },
  );
}

void _writeRace(xml.XmlBuilder builder, RaceData data) {
  builder.element(
    'race',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      builder.element('size', nest: data.size);
      builder.element('speed', nest: data.speed.toString());
      builder.element('ability', nest: data.ability);
      builder.element('proficiency', nest: data.proficiency);
      builder.element('spellAbility', nest: data.spellAbility);
      for (final trait in data.traits) {
        builder.element(
          'trait',
          nest: () {
            builder.element('name', nest: trait.name);
            _writeTexts(builder, trait.description);
          },
        );
      }
      _writeCreator(builder, data.creatorJson);
    },
  );
}

void _writeBackground(xml.XmlBuilder builder, BackgroundData data) {
  builder.element(
    'background',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      builder.element('proficiency', nest: data.proficiency);
      for (final trait in data.traits) {
        builder.element(
          'trait',
          nest: () {
            builder.element('name', nest: trait.name);
            _writeTexts(builder, trait.description);
          },
        );
      }
      _writeCreator(builder, data.creatorJson);
    },
  );
}

void _writeFeat(xml.XmlBuilder builder, FeatData data) {
  builder.element(
    'feat',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      if ((data.prerequisite ?? '').isNotEmpty) {
        builder.element('prerequisite', nest: data.prerequisite);
      }
      _writeTexts(builder, data.text);
      if (data.modifiers.isNotEmpty) {
        for (final modifier in data.modifiers) {
          builder.element(
            'modifier',
            attributes: modifier.category.trim().isEmpty
                ? const <String, String>{}
                : {'category': modifier.category},
            nest: modifier.text,
          );
        }
      } else if ((data.modifier ?? '').isNotEmpty) {
        builder.element('modifier', nest: data.modifier);
      }
      if (data.proficiency.isNotEmpty) {
        builder.element('proficiency', nest: data.proficiency);
      }
      _writeCreator(builder, data.creatorJson);
    },
  );
}

void _writeCreator(xml.XmlBuilder builder, String? creatorJson) {
  final raw = (creatorJson ?? '').trim();
  if (raw.isEmpty) return;
  builder.element('creator', nest: raw);
}

void _writeSpell(xml.XmlBuilder builder, SpellData data) {
  builder.element(
    'spell',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      builder.element('level', nest: data.level);
      builder.element('school', nest: data.school);
      builder.element('ritual', nest: data.ritual);
      builder.element('time', nest: data.time);
      builder.element('range', nest: data.range);
      builder.element('components', nest: data.components);
      builder.element('duration', nest: data.duration);
      builder.element('classes', nest: data.classes.join(', '));
      _writeTexts(builder, data.text);
      for (final roll in data.rolls) {
        builder.element('roll', nest: roll);
      }
      if (data.automation.trim().isNotEmpty) {
        builder.element('automation', nest: data.automation);
      }
    },
  );
}

void _writeCreature(xml.XmlBuilder builder, Creature data) {
  builder.element(
    'monster',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      builder.element('size', nest: data.size);
      builder.element('type', nest: data.type);
      builder.element('alignment', nest: data.alignment);
      builder.element(
        'ac',
        nest: data.acText.isNotEmpty ? data.acText : data.ac.toString(),
      );
      builder.element(
        'hp',
        nest: data.hpText.isNotEmpty ? data.hpText : data.maxHP.toString(),
      );
      builder.element('speed', nest: data.speed);
      builder.element('str', nest: data.str.toString());
      builder.element('dex', nest: data.dex.toString());
      builder.element('con', nest: data.con.toString());
      builder.element('int', nest: data.intScore.toString());
      builder.element('wis', nest: data.wis.toString());
      builder.element('cha', nest: data.cha.toString());
      if (data.saves.isNotEmpty) builder.element('save', nest: data.saves);
      if (data.skills.isNotEmpty) builder.element('skill', nest: data.skills);
      if (data.resistances.isNotEmpty) {
        builder.element('resist', nest: data.resistances);
      }
      if (data.vulnerabilities.isNotEmpty) {
        builder.element('vulnerable', nest: data.vulnerabilities);
      }
      if (data.immunities.isNotEmpty) {
        builder.element('immune', nest: data.immunities);
      }
      if (data.conditionImmunities.isNotEmpty) {
        builder.element('conditionImmune', nest: data.conditionImmunities);
      }
      if (data.senses.isNotEmpty) builder.element('senses', nest: data.senses);
      builder.element('passive', nest: data.passivePerception.toString());
      if (data.languages.isNotEmpty) {
        builder.element('languages', nest: data.languages);
      }
      builder.element('cr', nest: data.cr);
      for (final trait in data.traits) {
        builder.element(
          'trait',
          nest: () {
            builder.element('name', nest: trait.name);
            _writeTexts(builder, trait.description);
          },
        );
      }
      for (final action in data.actions) {
        builder.element(
          'action',
          nest: () {
            builder.element('name', nest: action.name);
            _writeTexts(builder, action.description);
            if ((action.attack ?? '').isNotEmpty) {
              builder.element('attack', nest: action.attack);
            }
          },
        );
      }
      for (final legendary in data.legendaryActions) {
        builder.element(
          'legendary',
          nest: () {
            builder.element('name', nest: legendary.name);
            _writeTexts(builder, legendary.description);
          },
        );
      }
      if (data.spells.isNotEmpty) builder.element('spells', nest: data.spells);
      if (data.slots.isNotEmpty) builder.element('slots', nest: data.slots);
      if (data.environment.isNotEmpty) {
        builder.element('environment', nest: data.environment);
      }
    },
  );
}

void _writeItem(xml.XmlBuilder builder, ItemData data) {
  builder.element(
    'item',
    attributes: _provenanceAttributes(data),
    nest: () {
      builder.element('name', nest: data.name);
      builder.element('type', nest: data.type);
      if (data.magic.isNotEmpty) builder.element('magic', nest: data.magic);
      if (data.detail.isNotEmpty) builder.element('detail', nest: data.detail);
      builder.element('weight', nest: data.weight);
      builder.element('value', nest: data.value);
      _writeTexts(builder, data.text);
      if (data.isArmorLike) {
        if (data.ac.isNotEmpty) builder.element('ac', nest: data.ac);
        builder.element('strength', nest: data.strength);
        builder.element('stealth', nest: data.stealth);
      }
      if (data.dmg1.isNotEmpty ||
          data.dmgType.isNotEmpty ||
          data.property.isNotEmpty) {
        if (data.dmg1.isNotEmpty) builder.element('dmg1', nest: data.dmg1);
        if (data.dmg2.isNotEmpty) builder.element('dmg2', nest: data.dmg2);
        if (data.dmgType.isNotEmpty) {
          builder.element('dmgType', nest: data.dmgType);
        }
        if (data.property.isNotEmpty) {
          builder.element('property', nest: data.property);
        }
        builder.element('range', nest: data.range);
      }
      if (data.automation.trim().isNotEmpty) {
        builder.element('automation', nest: data.automation);
      }
    },
  );
}

String buildWikiCompendiumXml(Map<String, List<dynamic>> entries) {
  final builder = xml.XmlBuilder();
  builder.processing('xml', 'version="1.0" encoding="UTF-8"');
  builder.element(
    'compendium',
    attributes: {'version': '5', 'auto_indent': 'NO'},
    nest: () {
      builder.comment(' Items ');
      for (final item in entries['items'] ?? const <ItemData>[]) {
        _writeItem(builder, item);
      }
      builder.comment(' Races ');
      for (final race in entries['races'] ?? const <RaceData>[]) {
        _writeRace(builder, race);
      }
      builder.comment(' Classes ');
      for (final cls in entries['classes'] ?? const <ClassData>[]) {
        _writeClass(builder, cls);
      }
      builder.comment(' Feats ');
      for (final feat in entries['feats'] ?? const <FeatData>[]) {
        _writeFeat(builder, feat);
      }
      builder.comment(' Backgrounds ');
      for (final background
          in entries['backgrounds'] ?? const <BackgroundData>[]) {
        _writeBackground(builder, background);
      }
      builder.comment(' Spells ');
      for (final spell in entries['spells'] ?? const <SpellData>[]) {
        _writeSpell(builder, spell);
      }
      builder.comment(' Monsters ');
      for (final creature in entries['creatures'] ?? const <Creature>[]) {
        _writeCreature(builder, creature);
      }
    },
  );
  return builder.buildDocument().toXmlString(pretty: true, indent: '  ');
}
