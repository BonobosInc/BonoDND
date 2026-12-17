import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;
import 'package:dnd/theme/dnd_palette.dart';

/// Asset paths and semantic lookups for the bundled D&D 5e icon set.
///
/// Icons: "Intrinsical's D&D 5e Icon Set" by David Kor Kian Wei
/// (https://github.com/intrinsical/tw-dnd/tree/main/icons),
/// licensed under CC BY-SA 4.0. Unmodified SVGs are vendored in `assets/icons`.
class DndIcons {
  const DndIcons._();

  static const String _base = 'assets/icons';

  // Abilities
  static const String strength = '$_base/ability/strength.svg';
  static const String dexterity = '$_base/ability/dexterity.svg';
  static const String constitution = '$_base/ability/constitution.svg';
  static const String intelligence = '$_base/ability/intelligence.svg';
  static const String wisdom = '$_base/ability/wisdom.svg';
  static const String charisma = '$_base/ability/charisma.svg';

  // Attributes
  static const String armorClass = '$_base/attribute/ac.svg';
  static const String attunement = '$_base/attribute/attunement.svg';
  static const String bonus = '$_base/attribute/bonus.svg';
  static const String light = '$_base/attribute/light.svg';
  static const String penalty = '$_base/attribute/penalty.svg';
  static const String range = '$_base/attribute/range.svg';
  static const String savingThrow = '$_base/d20test/saving-throw.svg';
  static const String skillCheck = '$_base/attribute/skillcheck.svg';
  static const String terrain = '$_base/attribute/terrain.svg';
  static const String test = '$_base/attribute/test.svg';
  static const String vision = '$_base/attribute/vision.svg';

  // Combat
  static const String action = '$_base/combat/action.svg';
  static const String bonusAction = '$_base/combat/bonus-action.svg';
  static const String initiative = '$_base/combat/initiative.svg';
  static const String melee = '$_base/combat/melee.svg';
  static const String ranged = '$_base/combat/ranged.svg';
  static const String reach = '$_base/combat/reach.svg';
  static const String reaction = '$_base/combat/reaction.svg';
  static const String round = '$_base/combat/round.svg';
  static const String target = '$_base/combat/target.svg';

  // Dice
  static const String advantage = '$_base/dice/advantage.svg';
  static const String disadvantage = '$_base/dice/disadvantage.svg';
  static const String roll = '$_base/dice/roll.svg';
  static const String d4 = '$_base/dice/d4.svg';
  static const String d6 = '$_base/dice/d6.svg';
  static const String d8 = '$_base/dice/d8.svg';
  static const String d10 = '$_base/dice/d10.svg';
  static const String d12 = '$_base/dice/d12.svg';
  static const String d20 = '$_base/dice/d20.svg';

  // Entities
  static const String armor = '$_base/entity/armor.svg';
  static const String backpack = '$_base/entity/pack.svg';
  static const String book = '$_base/entity/book.svg';
  static const String loot = '$_base/entity/loot.svg';
  static const String magicItem = '$_base/entity/magic-item.svg';
  static const String map = '$_base/entity/map.svg';
  static const String note = '$_base/entity/book.svg';
  static const String pack = '$_base/entity/pack.svg';
  static const String person = '$_base/entity/person.svg';
  static const String potion = '$_base/entity/potion.svg';
  static const String ring = '$_base/entity/ring.svg';
  static const String scroll = '$_base/entity/scroll.svg';
  static const String spellbook = '$_base/entity/spellbook.svg';
  static const String time = '$_base/entity/time.svg';
  static const String tool = '$_base/entity/tool.svg';
  static const String trinket = '$_base/entity/trinket.svg';
  static const String wand = '$_base/entity/wand.svg';
  static const String weapon = '$_base/entity/weapon.svg';
  static const String armorEntity = '$_base/entity/armor.svg';
  static const String location = '$_base/entity/location.svg';
  static const String camp = '$_base/location/camp.svg';
  static const String personEntity = '$_base/entity/person.svg';
  static const String ringEntity = '$_base/entity/ring.svg';
  static const String world = '$_base/entity/world.svg';

  // Game / meta
  static const String adventureBook = '$_base/game/adventure-book.svg';
  static const String campaign = '$_base/game/campaign.svg';
  static const String character = '$_base/game/character.svg';
  static const String gameCombat = '$_base/game/combat.svg';
  static const String concentration = '$_base/game/concentration.svg';
  static const String dungeonMaster = '$_base/game/dm.svg';
  static const String explore = '$_base/game/explore.svg';
  static const String hazard = '$_base/game/hazard.svg';
  static const String inspiration = '$_base/game/inspiration.svg';
  static const String lock = '$_base/game/lock.svg';
  static const String monster = '$_base/game/monster.svg';
  static const String party = '$_base/game/party.svg';
  static const String puzzle = '$_base/game/puzzle.svg';
  static const String rest = '$_base/game/rest.svg';
  static const String social = '$_base/game/social.svg';
  static const String sourceBook = '$_base/game/source-book.svg';
  static const String spell = '$_base/game/spell.svg';
  static const String trap = '$_base/game/trap.svg';

  // Proficiency
  static const String proficiencyExpertise = '$_base/proficiency/expertise.svg';
  static const String proficiencyProficient = '$_base/proficiency/proficient.svg';
  static const String proficiencyHalf = '$_base/proficiency/half.svg';
  static const String proficiencyUnskilled = '$_base/proficiency/unskilled.svg';

  // Movement
  static const String walking = '$_base/movement/walking.svg';
  static const String flying = '$_base/movement/flying.svg';
  static const String swimming = '$_base/movement/swimming.svg';
  static const String climbing = '$_base/movement/climbing.svg';
  static const String burrowing = '$_base/movement/burrowing.svg';

  // Hit points
  static const String hpBlood = '$_base/hp/blood.svg';
  static const String hpEmpty = '$_base/hp/empty.svg';
  static const String hpFull = '$_base/hp/full.svg';
  static const String hpHalf = '$_base/hp/half.svg';
  static const String hpTemp = '$_base/hp/temp.svg';

  // Utility
  static const String chat = '$_base/util/bubble.svg';
  static const String build = '$_base/util/build.svg';
  static const String settings = '$_base/util/cog.svg';
  static const String close = '$_base/util/cross.svg';
  static const String home = '$_base/util/home.svg';
  static const String notApplicable = '$_base/util/not-applicable.svg';
  static const String search = '$_base/util/search.svg';
  static const String star = '$_base/util/star.svg';
  static const String tick = '$_base/util/tick.svg';
  static const String trade = '$_base/util/trade.svg';

  // Logos
  static const String logoDnd = '$_base/logo/dnd.svg';
  static const String logoFoundry = '$_base/logo/foundry.svg';
  static const String logoRoll20 = '$_base/logo/roll20.svg';
  static const String logoDndBeyond = '$_base/logo/dnd-beyond.svg';

  static const Map<String, String> _classes = {
    'artificer': '$_base/class/artificer.svg',
    'barbarian': '$_base/class/barbarian.svg',
    'bard': '$_base/class/bard.svg',
    'cleric': '$_base/class/cleric.svg',
    'druid': '$_base/class/druid.svg',
    'fighter': '$_base/class/fighter.svg',
    'monk': '$_base/class/monk.svg',
    'paladin': '$_base/class/paladin.svg',
    'ranger': '$_base/class/ranger.svg',
    'rogue': '$_base/class/rogue.svg',
    'sorcerer': '$_base/class/sorcerer.svg',
    'warlock': '$_base/class/warlock.svg',
    'wizard': '$_base/class/wizard.svg',
  };

  static const Map<String, String> _skills = {
    'acrobatics': '$_base/skill/acrobatics.svg',
    'animal handling': '$_base/skill/animal-handling.svg',
    'animal-handling': '$_base/skill/animal-handling.svg',
    'animalhandling': '$_base/skill/animal-handling.svg',
    'arcana': '$_base/skill/arcana.svg',
    'athletics': '$_base/skill/athletics.svg',
    'deception': '$_base/skill/deception.svg',
    'history': '$_base/skill/history.svg',
    'insight': '$_base/skill/insight.svg',
    'intimidation': '$_base/skill/intimidation.svg',
    'investigation': '$_base/skill/investigation.svg',
    'medicine': '$_base/skill/medicine.svg',
    'nature': '$_base/skill/nature.svg',
    'perception': '$_base/skill/perception.svg',
    'performance': '$_base/skill/performance.svg',
    'persuasion': '$_base/skill/persuasion.svg',
    'religion': '$_base/skill/religion.svg',
    'sleight of hand': '$_base/skill/sleight-of-hand.svg',
    'sleight-of-hand': '$_base/skill/sleight-of-hand.svg',
    'sleightofhand': '$_base/skill/sleight-of-hand.svg',
    'stealth': '$_base/skill/stealth.svg',
    'survival': '$_base/skill/survival.svg',
  };

  static const Map<String, String> _abilities = {
    'strength': strength,
    'str': strength,
    'dexterity': dexterity,
    'dex': dexterity,
    'constitution': constitution,
    'con': constitution,
    'intelligence': intelligence,
    'int': intelligence,
    'wisdom': wisdom,
    'wis': wisdom,
    'charisma': charisma,
    'cha': charisma,
  };

  static const Map<String, String> _spellSchools = {
    'abjuration': '$_base/spell/abjuration.svg',
    'conjuration': '$_base/spell/conjuration.svg',
    'divination': '$_base/spell/divination.svg',
    'enchantment': '$_base/spell/enchantment.svg',
    'evocation': '$_base/spell/evocation.svg',
    'illusion': '$_base/spell/illusion.svg',
    'necromancy': '$_base/spell/necromancy.svg',
    'transmutation': '$_base/spell/transmutation.svg',
  };

  static const Map<String, String> _damageTypes = {
    'acid': '$_base/damage/acid.svg',
    'bludgeoning': '$_base/damage/bludgeoning.svg',
    'cold': '$_base/damage/cold.svg',
    'fire': '$_base/damage/fire.svg',
    'force': '$_base/damage/force.svg',
    'lightning': '$_base/damage/lightning.svg',
    'necrotic': '$_base/damage/necrotic.svg',
    'piercing': '$_base/damage/piercing.svg',
    'poison': '$_base/damage/poison.svg',
    'psychic': '$_base/damage/psychic.svg',
    'radiant': '$_base/damage/radiant.svg',
    'slashing': '$_base/damage/slashing.svg',
    'thunder': '$_base/damage/thunder.svg',
  };

  static const Map<String, String> _conditions = {
    'blinded': '$_base/condition/blinded.svg',
    'charmed': '$_base/condition/charmed.svg',
    'deafened': '$_base/condition/deafened.svg',
    'exhaustion': '$_base/condition/exhaustion.svg',
    'frightened': '$_base/condition/frightened.svg',
    'grappled': '$_base/condition/grappled.svg',
    'incapacitated': '$_base/condition/incapacitated.svg',
    'invisible': '$_base/condition/invisible.svg',
    'paralyzed': '$_base/condition/paralyzed.svg',
    'petrified': '$_base/condition/petrified.svg',
    'poisoned': '$_base/condition/poisoned.svg',
    'prone': '$_base/condition/prone.svg',
    'restrained': '$_base/condition/restrained.svg',
    'silenced': '$_base/condition/silenced.svg',
    'sleep': '$_base/condition/sleep.svg',
    'stunned': '$_base/condition/stunned.svg',
    'unconscious': '$_base/condition/unconscious.svg',
    // Localized German condition labels stored by earlier app versions.
    'blind': '$_base/condition/blinded.svg',
    'festgesetzt': '$_base/condition/restrained.svg',
    'betäubt': '$_base/condition/stunned.svg',
    'gelähmt': '$_base/condition/paralyzed.svg',
    'erschöpfung': '$_base/condition/exhaustion.svg',
    'vergiftet': '$_base/condition/poisoned.svg',
    'verängstigt': '$_base/condition/frightened.svg',
    'gepackt': '$_base/condition/grappled.svg',
    'versteinert': '$_base/condition/petrified.svg',
    'bezaubert': '$_base/condition/charmed.svg',
    'taub': '$_base/condition/deafened.svg',
    'bewusstlos': '$_base/condition/unconscious.svg',
    'liegend': '$_base/condition/prone.svg',
    'kampfunfähig': '$_base/condition/incapacitated.svg',
    'unsichtbar': '$_base/condition/invisible.svg',
    'stumm': '$_base/condition/silenced.svg',
    'schlafend': '$_base/condition/sleep.svg',
  };

  static const Map<String, String> _monsterTypes = {
    'aberration': '$_base/monster/aberration.svg',
    'beast': '$_base/monster/beast.svg',
    'celestial': '$_base/monster/celestial.svg',
    'construct': '$_base/monster/construct.svg',
    'dragon': '$_base/monster/dragon.svg',
    'elemental': '$_base/monster/elemental.svg',
    'fey': '$_base/monster/fae.svg',
    'fae': '$_base/monster/fae.svg',
    'fiend': '$_base/monster/fiend.svg',
    'giant': '$_base/monster/giant.svg',
    'humanoid': '$_base/monster/humanoid.svg',
    'monstrosity': '$_base/monster/monstrosity.svg',
    'ooze': '$_base/monster/ooze.svg',
    'plant': '$_base/monster/plant.svg',
    'undead': '$_base/monster/undead.svg',
  };

  static const Map<String, String> _weapons = {
    'arrow': '$_base/weapon/arrow.svg',
    'arrows': '$_base/weapon/arrow.svg',
    'battleaxe': '$_base/weapon/battleaxe.svg',
    'greataxe': '$_base/weapon/battleaxe.svg',
    'bow': '$_base/weapon/bow.svg',
    'longbow': '$_base/weapon/bow.svg',
    'shortbow': '$_base/weapon/bow.svg',
    'club': '$_base/weapon/club.svg',
    'crossbow': '$_base/weapon/crossbow.svg',
    'dagger': '$_base/weapon/dagger.svg',
    'flail': '$_base/weapon/flail.svg',
    'glaive': '$_base/weapon/glaive.svg',
    'halberd': '$_base/weapon/halberd.svg',
    'hammer': '$_base/weapon/hammer.svg',
    'warhammer': '$_base/weapon/hammer.svg',
    'light hammer': '$_base/weapon/hammer.svg',
    'handaxe': '$_base/weapon/handaxe.svg',
    'hand axe': '$_base/weapon/handaxe.svg',
    'lance': '$_base/weapon/lance.svg',
    'mace': '$_base/weapon/mace.svg',
    'morningstar': '$_base/weapon/morningstar.svg',
    'musket': '$_base/weapon/musket.svg',
    'pike': '$_base/weapon/pike.svg',
    'pistol': '$_base/weapon/pistol.svg',
    'rapier': '$_base/weapon/rapier.svg',
    'scimitar': '$_base/weapon/scimitar.svg',
    'sickle': '$_base/weapon/sickle.svg',
    'sling': '$_base/weapon/sling.svg',
    'spear': '$_base/weapon/spear.svg',
    'staff': '$_base/weapon/staff.svg',
    'quarterstaff': '$_base/weapon/staff.svg',
    'strike': '$_base/weapon/strike.svg',
    'unarmed strike': '$_base/weapon/strike.svg',
    'sword': '$_base/weapon/sword.svg',
    'longsword': '$_base/weapon/sword.svg',
    'shortsword': '$_base/weapon/sword.svg',
    'greatsword': '$_base/weapon/sword.svg',
    'trident': '$_base/weapon/trident.svg',
    'whip': '$_base/weapon/whip.svg',
  };

  static String _normalize(String? value) =>
      (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String classIcon(String? className) {
    final key = _normalize(className);
    if (_classes.containsKey(key)) return _classes[key]!;
    for (final entry in _classes.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return character;
  }

  static String abilityIcon(String? abilityName) =>
      _abilities[_normalize(abilityName)] ?? skillCheck;

  static String skillIcon(String? skillName) {
    final key = _normalize(skillName);
    if (_skills.containsKey(key)) return _skills[key]!;
    final kebab = key.replaceAll(' ', '-');
    if (_skills.containsKey(kebab)) return _skills[kebab]!;
    for (final entry in _skills.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return star;
  }

  static String spellSchoolIcon(String? school) =>
      _spellSchools[_normalize(school)] ?? spell;

  static String damageIcon(String? type) {
    final key = _normalize(type);
    if (_damageTypes.containsKey(key)) return _damageTypes[key]!;
    for (final entry in _damageTypes.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return gameCombat;
  }

  static String conditionIcon(String? condition) {
    final key = _normalize(condition);
    if (_conditions.containsKey(key)) return _conditions[key]!;
    for (final entry in _conditions.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return hazard;
  }

  static String monsterTypeIcon(String? type) {
    final key = _normalize(type);
    if (_monsterTypes.containsKey(key)) return _monsterTypes[key]!;
    for (final entry in _monsterTypes.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return monster;
  }

  static String weaponIcon(String? weaponName) {
    final key = _normalize(weaponName);
    if (_weapons.containsKey(key)) return _weapons[key]!;
    if (key.contains('crossbow')) return _weapons['crossbow']!;
    if (key.contains('bow')) return _weapons['bow']!;
    if (key.contains('axe') || key.contains('axe')) return _weapons['battleaxe']!;
    if (key.contains('sword') || key.contains('blade')) return _weapons['sword']!;
    if (key.contains('dagger') || key.contains('knife')) return _weapons['dagger']!;
    if (key.contains('hammer') || key.contains('maul')) return _weapons['hammer']!;
    if (key.contains('spear') || key.contains('javelin')) return _weapons['spear']!;
    if (key.contains('staff') || key.contains('quarterstaff')) return _weapons['staff']!;
    if (key.contains('mace') || key.contains('flail')) return _weapons['mace']!;
    for (final entry in _weapons.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return weapon;
  }
}

/// Renders a bundled D&D icon with a consistent tint and size.
class DndIcon extends StatelessWidget {
  final String asset;
  final double size;
  final Color? color;
  final String? semanticLabel;

  const DndIcon(
    this.asset, {
    super.key,
    this.size = 22,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ??
        IconTheme.of(context).color ??
        DndPalette.of(context).textSecondary;
    return SvgPicture.asset(
      asset,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      // Pre-rasterize the vector once per asset/size/DPR into a cached image.
      // The default picture strategy replays the vector through a saveLayer on
      // every paint because of the color filter above, which is costly while
      // scrolling lists with many icons.
      renderingStrategy: RenderingStrategy.raster,
    );
  }
}
