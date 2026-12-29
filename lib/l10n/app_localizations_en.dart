// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settings => 'Settings';

  @override
  String get shareAppTitle => 'Share BonoDND';

  @override
  String get shareAppSubtitle => 'Send the Play Store link to friends';

  @override
  String shareAppMessage(Object url) {
    return 'Check out BonoDND – a D&D companion for characters, compendium and table sessions: $url';
  }

  @override
  String get shareLinkCopied => 'Link copied to clipboard';

  @override
  String get shareAppFailed => 'Could not share BonoDND. Please try again.';

  @override
  String get rateAppTitle => 'Rate BonoDND';

  @override
  String get rateAppSubtitle => 'Open the Play Store listing';

  @override
  String get rateAppFailed =>
      'Could not open the Play Store. Please try again.';

  @override
  String get darkMode => 'Dark Mode';

  @override
  String get language => 'Language';

  @override
  String get close => 'Close';

  @override
  String get bonodnd => 'For Bonobos, from Bonobos';

  @override
  String get equipments => 'Equipment/Items';

  @override
  String get additem => 'Add Item';

  @override
  String get edititem => 'Edit Item';

  @override
  String get importitem => 'Import from Wiki';

  @override
  String get item => 'Item';

  @override
  String get equipment => 'Equipment';

  @override
  String get other => 'Other';

  @override
  String get gold => 'GP';

  @override
  String get silver => 'SP';

  @override
  String get copper => 'CP';

  @override
  String get platinum => 'PP';

  @override
  String get electrum => 'EP';

  @override
  String get amount => 'Amount';

  @override
  String get abort => 'Cancel';

  @override
  String get noteLoadFailedTitle => 'Couldn\'t load this note';

  @override
  String get noteLoadFailedMessage =>
      'Your note was not changed. Retry loading it, or continue in read-only recovery without saving.';

  @override
  String get noteLoadReadOnly => 'Continue read-only';

  @override
  String get noteReadOnlyBanner => 'Read-only — changes are not saved.';

  @override
  String get noteUnsavedChangesMessage =>
      'Your latest changes could not be saved. If you leave now, they will be lost.';

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesMessage => 'Your unsaved changes will be lost.';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get save => 'Save';

  @override
  String get nodescription => 'No description available';

  @override
  String get description => 'Description';

  @override
  String get name => 'Name';

  @override
  String get confirmdelete => 'Confirm Deletion';

  @override
  String get delete => 'Delete';

  @override
  String confirmItemDelete(Object itemName) {
    return 'Are you sure you want to delete \"$itemName\"?';
  }

  @override
  String get type => 'Type';

  @override
  String get itemdetails => 'Item Details';

  @override
  String get allitems => 'All Items';

  @override
  String get items => 'Items';

  @override
  String get sortbytype => 'Sort by Type';

  @override
  String get edit => 'Edit';

  @override
  String get itemTypeCurrency => 'Currency';

  @override
  String get itemTypeAmmunition => 'Ammunition';

  @override
  String get itemTypeLightArmor => 'Light Armor';

  @override
  String get itemTypeMediumArmor => 'Medium Armor';

  @override
  String get itemTypeHeavyArmor => 'Heavy Armor';

  @override
  String get itemTypeMeleeWeapon => 'Melee Weapon';

  @override
  String get itemTypePotion => 'Potion';

  @override
  String get itemTypeRangedWeapon => 'Ranged Weapon';

  @override
  String get itemTypeRod => 'Rod';

  @override
  String get itemTypeRing => 'Ring';

  @override
  String get itemTypeScroll => 'Scroll';

  @override
  String get itemTypeShield => 'Shield';

  @override
  String get itemTypeWondrousItem => 'Wondrous Item';

  @override
  String get itemTypeAdventuringGear => 'Adventuring Gear';

  @override
  String get itemTypeTools => 'Tools';

  @override
  String get itemTypeArtisanFocus => 'Artisan Focus';

  @override
  String get itemTypeTradeGoods => 'Trade Goods';

  @override
  String get manageItemTypes => 'Manage Item Types';

  @override
  String get newTypeName => 'New Type Name';

  @override
  String get defaultType => 'Default';

  @override
  String get customType => 'Custom';

  @override
  String get addType => 'Add Type';

  @override
  String get deleteType => 'Delete Type';

  @override
  String get unknownchar => 'Unknown Character';

  @override
  String get createnewchar => 'Create New Character';

  @override
  String get importchar => 'Import Character from File';

  @override
  String get newchar => 'New Character';

  @override
  String get entercharactername => 'Enter Character Name';

  @override
  String get changeName => 'Rename Character';

  @override
  String get enternewname => 'Enter New Character Name';

  @override
  String get deletechar => 'Delete Character';

  @override
  String deletecharconfirm(Object profileName) {
    return 'Are you sure you want to delete the character \"$profileName\"?';
  }

  @override
  String get rename => 'Rename';

  @override
  String get saveto => 'Save to';

  @override
  String characterExists(Object profileName) {
    return 'The character \"$profileName\" already exists. Please choose a different name.';
  }

  @override
  String get create => 'Create';

  @override
  String get level => 'Level';

  @override
  String get xp => 'XP';

  @override
  String get enterxpamount => 'Enter your XP amount';

  @override
  String get longrest => 'Long Rest';

  @override
  String get shortrest => 'Short Rest';

  @override
  String get never => 'Never';

  @override
  String get longrestconfirm => 'Are you sure you want to take a long rest?';

  @override
  String get shortrestconfirm => 'Are you sure you want to take a short rest?';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get addimage => 'Add Image';

  @override
  String get deleteimage => 'Remove Image';

  @override
  String get deleteimageconfirm => 'Are you sure you want to remove the image?';

  @override
  String get spells => 'Spells';

  @override
  String get weapons => 'Weapons';

  @override
  String get notes => 'Notes';

  @override
  String get featsAndDetails => 'Feats & Details';

  @override
  String get wiki => 'Wiki';

  @override
  String get newFeat => 'New Feat';

  @override
  String get importfeatfromwiki => 'Import Feat from Wiki';

  @override
  String get editFeat => 'Edit Feat';

  @override
  String get deleteFeat => 'Delete Feat';

  @override
  String get feats => 'Feats';

  @override
  String get feat => 'Feat';

  @override
  String get classKey => 'Class';

  @override
  String get classesKey => 'Classes';

  @override
  String get race => 'Species';

  @override
  String get races => 'Species';

  @override
  String get background => 'Background';

  @override
  String get backgrounds => 'Backgrounds';

  @override
  String get abilities => 'Abilities';

  @override
  String get ability => 'Ability';

  @override
  String get talents => 'Talents';

  @override
  String get monster => 'Monster';

  @override
  String get monsters => 'Monsters';

  @override
  String get folk => 'Folk';

  @override
  String get origin => 'Origin';

  @override
  String get age => 'Age';

  @override
  String get sex => 'Sex';

  @override
  String get height => 'Height';

  @override
  String get weight => 'Weight';

  @override
  String get eyecolor => 'Eye Color';

  @override
  String get haircolor => 'Hair Color';

  @override
  String get skincolor => 'Skin Color';

  @override
  String get faith => 'Faith/Deity';

  @override
  String get sizecat => 'Size Category';

  @override
  String get size => 'Size';

  @override
  String get alignment => 'Alignment';

  @override
  String get look => 'Appearance';

  @override
  String get personalitytraits => 'Personality Traits';

  @override
  String get ideals => 'Ideals';

  @override
  String get bonds => 'Bonds';

  @override
  String get flaws => 'Flaws';

  @override
  String get backstory => 'Backstory';

  @override
  String get otherNotes => 'Other Notes';

  @override
  String get armors => 'Armors';

  @override
  String get tools => 'Tools';

  @override
  String get languages => 'Languages';

  @override
  String get cleardatabase => 'Clear Database';

  @override
  String get cleardatabaseconfirm =>
      'Are you sure you want to clear the database? This action cannot be undone.';

  @override
  String clearDatabaseConfirmCount(Object count) {
    return 'Delete all $count character(s), including their notes, media, items and spells? This cannot be undone. The Compendium is not affected.';
  }

  @override
  String get exportgood => 'Export successful';

  @override
  String get exportbad => 'Export failed';

  @override
  String get nosavelocation => 'No save locations selected';

  @override
  String get exportedto => 'Exported to';

  @override
  String get exportformat => 'Export Format';

  @override
  String get noexportfilefound => 'No XML file has been loaded to export.';

  @override
  String get onlyxmlallowed => 'Only XML files are allowed';

  @override
  String get importgood => 'Import successful';

  @override
  String get importbad => 'Import failed';

  @override
  String get noimportfiles => 'No file selected for import.';

  @override
  String get export => 'Export';

  @override
  String get nocharfound => 'No character found';

  @override
  String get knownSpell => 'Known Spell';

  @override
  String get preparedSpell => 'Prepared Spell';

  @override
  String get unknown => 'Unknown';

  @override
  String get editspells => 'Edit Spells';

  @override
  String get editSpell => 'Edit Spell';

  @override
  String get deleteSpell => 'Delete Spell';

  @override
  String get addSpell => 'Add Spell';

  @override
  String get cantrip => 'Cantrip';

  @override
  String get reach => 'Reach';

  @override
  String get duration => 'Duration';

  @override
  String get spellname => 'Spell Name';

  @override
  String get status => 'Status';

  @override
  String get spell => 'Spell';

  @override
  String get spellattack => 'Spell Attack';

  @override
  String get spelldc => 'Spell Save DC';

  @override
  String get spellclass => 'Spellcasting Class';

  @override
  String get spellcastingability => 'Spellcasting Ability';

  @override
  String get spellslotsforlevel => 'Spell Slots for Level';

  @override
  String get total => 'Total';

  @override
  String get current => 'Current';

  @override
  String get addweapon => 'Add Weapon';

  @override
  String get editweapon => 'Edit Weapon';

  @override
  String get weapon => 'Weapon';

  @override
  String get damagetype => 'Damage Type';

  @override
  String get damage => 'Damage';

  @override
  String get bonus => 'Bonus';

  @override
  String get attribute => 'Attribute';

  @override
  String get search => 'Search';

  @override
  String get importwiki => 'Import Wiki';

  @override
  String get exportwiki => 'Export Wiki';

  @override
  String get deletewiki => 'Delete Wiki';

  @override
  String get wikiDeleteConfirmMessage =>
      'All Compendium entries, including custom entries, will be deleted. A backup is created automatically beforehand.';

  @override
  String get noresultfound => 'No results found';

  @override
  String get allspells => 'All Spells';

  @override
  String get allmonster => 'All Monsters';

  @override
  String get hitdice => 'Hit Dice';

  @override
  String get currenthitdice => 'Current Hit Dice';

  @override
  String get maxhitdice => 'Max Hit Dice';

  @override
  String get healfactor => 'Healing Factor';

  @override
  String get numskills => 'Skill Count';

  @override
  String get spellslots => 'Spell Slots';

  @override
  String get sortbycr => 'Sort by CR';

  @override
  String get sortbyname => 'Sort by Name';

  @override
  String get filterandsort => 'Filter and Sort';

  @override
  String get importselectedcompanion => 'Import Selected Companion';

  @override
  String get createnewcompanion => 'Create New Companion';

  @override
  String get editcompanion => 'Edit Companion';

  @override
  String get addcompanion => 'Add Companion';

  @override
  String addcompanionConfirmation(Object creatureName) {
    return 'Do you want to add \"$creatureName\"?';
  }

  @override
  String get deletecompanion => 'Delete Companion';

  @override
  String get companion => 'Companion';

  @override
  String get ac => 'Armor Class';

  @override
  String get hp => 'Hit Points';

  @override
  String get movement => 'Movement';

  @override
  String get cr => 'Challenge Rating';

  @override
  String get strength => 'Strength';

  @override
  String get dexterity => 'Dexterity';

  @override
  String get constitution => 'Constitution';

  @override
  String get intelligence => 'Intelligence';

  @override
  String get wisdom => 'Wisdom';

  @override
  String get charisma => 'Charisma';

  @override
  String get strengthShort => 'STR';

  @override
  String get dexterityShort => 'DEX';

  @override
  String get constitutionShort => 'CON';

  @override
  String get intelligenceShort => 'INT';

  @override
  String get wisdomShort => 'WIS';

  @override
  String get charismaShort => 'CHA';

  @override
  String get initiative => 'Initiative';

  @override
  String get proficiencyBonus => 'Proficiency Bonus';

  @override
  String get savingThrows => 'Saving Throws';

  @override
  String get savingThrow => 'Saving Throw';

  @override
  String get savingThrowfor => 'Saving Throw für';

  @override
  String get skills => 'Skills';

  @override
  String get skill => 'Skill';

  @override
  String get editskillfor => 'Edit Skill for';

  @override
  String get resistances => 'Resistances';

  @override
  String get vulnerabilities => 'Vulnerabilities';

  @override
  String get immunities => 'Immunities';

  @override
  String get conditionImmunities => 'Condition Immunities';

  @override
  String get senses => 'Senses';

  @override
  String get passivePerception => 'Passive Perception';

  @override
  String get addtraits => 'Add Traits';

  @override
  String get action => 'Action';

  @override
  String get actions => 'Actions';

  @override
  String get addaction => 'Add Action';

  @override
  String get legendaryaction => 'Legendary Action';

  @override
  String get legendaryActions => 'Legendary Actions';

  @override
  String get addlegendaryaction => 'Add Legendary Action';

  @override
  String get editlegendaryaction => 'Edit Legendary Action';

  @override
  String get editattack => 'Edit Attack';

  @override
  String get attack => 'Attack';

  @override
  String get attackvalue => 'Attack Value';

  @override
  String get requirement => 'Requirement';

  @override
  String get modifier => 'Modifier';

  @override
  String get abilityscoreincrease => 'Ability Score Increase';

  @override
  String addTraitDialog(Object traitName) {
    return 'Trait \"$traitName\" added successfully';
  }

  @override
  String get schoolTransmutation => 'Transmutation';

  @override
  String get schoolDivination => 'Divination';

  @override
  String get schoolEvocation => 'Evocation';

  @override
  String get schoolEnchantment => 'Enchantment';

  @override
  String get schoolConjuration => 'Conjuration';

  @override
  String get schoolAbjuration => 'Abjuration';

  @override
  String get schoolIllusion => 'Illusion';

  @override
  String get schoolNecromancy => 'Necromancy';

  @override
  String get schoolNone => 'No School';

  @override
  String get school => 'School';

  @override
  String get castingtime => 'Casting Time';

  @override
  String get range => 'Range';

  @override
  String get components => 'Components';

  @override
  String get ritual => 'Ritual';

  @override
  String get chooseclass => 'Choose Class';

  @override
  String get conditionBlind => 'Blinded';

  @override
  String get conditionRestrained => 'Restrained';

  @override
  String get conditionStunned => 'Stunned';

  @override
  String get conditionParalyzed => 'Paralyzed';

  @override
  String get conditionExhaustion => 'Exhaustion';

  @override
  String get conditionPoisoned => 'Poisoned';

  @override
  String get conditionFrightened => 'Frightened';

  @override
  String get conditionGrappled => 'Grappled';

  @override
  String get conditionPetrified => 'Petrified';

  @override
  String get conditionCharmed => 'Charmed';

  @override
  String get conditionDeafened => 'Deafened';

  @override
  String get conditionUnconscious => 'Unconscious';

  @override
  String get conditionProne => 'Prone';

  @override
  String get conditionIncapacitated => 'Incapacitated';

  @override
  String get conditionInvisible => 'Invisible';

  @override
  String get conditionSilenced => 'Silenced';

  @override
  String get conditionSleep => 'Sleep';

  @override
  String get value => 'Value';

  @override
  String get hpfor => 'HP for';

  @override
  String get currenthp => 'Current HP';

  @override
  String get maxhp => 'Max HP';

  @override
  String get temphp => 'Temporary HP';

  @override
  String get addtracker => 'Add New Tracker';

  @override
  String get edittracker => 'Edit Tracker';

  @override
  String get tracker => 'Tracker';

  @override
  String get trackers => 'Trackers';

  @override
  String get deletetracker => 'Delete Tracker';

  @override
  String get reset => 'Reset';

  @override
  String get maximumvalue => 'Maximum Value';

  @override
  String get currentvalue => 'Current Value';

  @override
  String get entertrackername => 'Enter Tracker Name';

  @override
  String get trackername => 'Tracker Name';

  @override
  String get increaseTrackerValue => 'Increase value';

  @override
  String get decreaseTrackerValue => 'Decrease value';

  @override
  String get trackerValueAtMaximum => 'Maximum reached';

  @override
  String get trackerValueExceedsMaximum => 'Current value exceeds maximum';

  @override
  String get resetsOnLongRest => 'Resets on a long rest';

  @override
  String get resetsOnShortRest => 'Resets on a short rest';

  @override
  String get addcondition => 'Add Condition';

  @override
  String get choosecondition => 'Choose Condition';

  @override
  String get editcondition => 'Edit Condition';

  @override
  String get statistic => 'Statistic';

  @override
  String get inspiration => 'Inspiration';

  @override
  String get statuseffects => 'Status Effects';

  @override
  String get deletestatuseffect => 'Delete Status Effect';

  @override
  String get add => 'Add';

  @override
  String get trait => 'Trait';

  @override
  String get traits => 'Traits';

  @override
  String get editTrait => 'Edit Trait';

  @override
  String get addTrait => 'Add Trait';

  @override
  String get feature => 'Feature';

  @override
  String get addFeature => 'Add Feature';

  @override
  String get editFeature => 'Edit Feature';

  @override
  String get proficiency => 'Proficiency';

  @override
  String get expertise => 'Expertise';

  @override
  String get jack => 'Jack of all Trades';

  @override
  String get skillAcrobatics => 'Acrobatics';

  @override
  String get skillArcana => 'Arcana';

  @override
  String get skillAthletics => 'Athletics';

  @override
  String get skillPerformance => 'Performance';

  @override
  String get skillIntimidation => 'Intimidation';

  @override
  String get skillSleightOfHand => 'Sleight of Hand';

  @override
  String get skillHistory => 'History';

  @override
  String get skillMedicine => 'Medicine';

  @override
  String get skillStealth => 'Stealth';

  @override
  String get skillAnimalHandling => 'Animal Handling';

  @override
  String get skillInsight => 'Insight';

  @override
  String get skillInvestigation => 'Investigation';

  @override
  String get skillNature => 'Nature';

  @override
  String get skillReligion => 'Religion';

  @override
  String get skillDeception => 'Deception';

  @override
  String get skillSurvival => 'Survival';

  @override
  String get skillPersuasion => 'Persuasion';

  @override
  String get skillPerception => 'Perception';

  @override
  String get updateAvailableTitle => 'Update Available';

  @override
  String updateAvailableContent(Object latestVersion, Object currentVersion) {
    return 'A new version ($latestVersion) is available. You are using version $currentVersion.';
  }

  @override
  String get checkForUpdate => 'Check for Updates';

  @override
  String get checkingForUpdates => 'Checking for updates...';

  @override
  String get updateUpToDate => 'You\'re up to date.';

  @override
  String get updateCheckFailed =>
      'Couldn\'t check for updates. Check your connection and try again.';

  @override
  String get updateNotNow => 'Not now';

  @override
  String get updateVerifying => 'Verifying download...';

  @override
  String get updateVerificationFailed =>
      'The downloaded update could not be verified. Please try again.';

  @override
  String get skip => 'Skip';

  @override
  String updateSkipNote(Object version) {
    return 'You won\'t be prompted for version $version again. You can still check manually.';
  }

  @override
  String get update => 'Update';

  @override
  String get downloadingTitle => 'Downloading...';

  @override
  String get downloadingContent =>
      'Please wait while the new version is being downloaded.';

  @override
  String downloadProgress(String received, String total, String percent) {
    return '$received / $total ($percent%)';
  }

  @override
  String downloadProgressUnknown(String received) {
    return '$received downloaded';
  }

  @override
  String get installPermissionTitle => 'Installation Not Allowed';

  @override
  String get installPermissionContent =>
      'Please allow this app to install unknown sources in system settings.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get updateFailedTitle => 'Update Failed';

  @override
  String get updateFailedContent =>
      'The update could not be downloaded or installed. Please try again later.';

  @override
  String get ok => 'OK';

  @override
  String get attunement => 'Attunement';

  @override
  String get attunementLimit => 'You can only attune to a maximum of 3 items.';

  @override
  String get attunementlimitReached => 'Attunement limit reached.';

  @override
  String get skillAcrobaticsDescription =>
      'Execute agile stunts and maneuvers while maintaining balance and coordination.';

  @override
  String get skillAnimalHandlingDescription =>
      'Calm, control, or intuitively understand animal behavior to guide or influence creatures.';

  @override
  String get skillArcanaDescription =>
      'Recall and apply knowledge about magic, mystical traditions, and ancient lore.';

  @override
  String get skillAthleticsDescription =>
      'Perform physical feats such as climbing, swimming, jumping, and other exertions of strength and endurance.';

  @override
  String get skillDeceptionDescription =>
      'Convincingly lie, mislead, or manipulate others through falsehoods or trickery.';

  @override
  String get skillHistoryDescription =>
      'Remember and interpret significant historical events, cultures, and legends.';

  @override
  String get skillInsightDescription =>
      'Discern others’ true intentions, emotions, or motives by reading their body language and speech.';

  @override
  String get skillIntimidationDescription =>
      'Use threats, force, or a commanding presence to influence or coerce others.';

  @override
  String get skillInvestigationDescription =>
      'Search for, analyze, and piece together clues to solve mysteries or puzzles.';

  @override
  String get skillMedicineDescription =>
      'Diagnose illnesses, treat wounds, and provide basic medical care to stabilize the injured.';

  @override
  String get skillNatureDescription =>
      'Understand flora, fauna, natural cycles, and survival tactics within the wilderness.';

  @override
  String get skillPerceptionDescription =>
      'Detect hidden details, subtle sounds, or movements others might miss.';

  @override
  String get skillPerformanceDescription =>
      'Entertain or captivate an audience through music, dance, acting, or other expressive arts.';

  @override
  String get skillPersuasionDescription =>
      'Convince or influence others through reason, charm, or heartfelt appeals.';

  @override
  String get skillReligionDescription =>
      'Possess knowledge of deities, sacred rites, religious customs, and spiritual lore.';

  @override
  String get skillSleightOfHandDescription =>
      'Perform quick, precise, or concealed manual tricks, such as picking pockets or performing magic.';

  @override
  String get skillStealthDescription =>
      'Move silently and remain unseen to avoid detection.';

  @override
  String get skillSurvivalDescription =>
      'Track creatures, hunt for food, find shelter, and navigate harsh natural environments.';

  @override
  String get chooseCreationMethod => 'Choose how to create your character:';

  @override
  String get blankCharacter => 'Blank Character';

  @override
  String get characterCreator => 'Character Creator';

  @override
  String get confirmTooltip => 'Confirm';

  @override
  String get selectMethodHint => 'Select Method';

  @override
  String get standardArray => 'Standard Array';

  @override
  String get pointBuy => 'Point Buy';

  @override
  String get roll4d6 => 'Roll 4d6 Drop Lowest';

  @override
  String get custom => 'Custom';

  @override
  String get assignRacialBonuses => 'Assign Racial Bonuses:';

  @override
  String get assignBonusHint => 'Assign bonus';

  @override
  String get selectValue => 'Select value';

  @override
  String get selectRoll => 'Select roll';

  @override
  String get roll => 'Roll';

  @override
  String pointsUsed(Object pool, Object used) {
    return 'Points Used: $used / $pool';
  }

  @override
  String get pleaseAssignAll => 'Please assign all six ability scores.';

  @override
  String rolledValuesLabel(Object values) {
    return 'Rolled values: $values';
  }

  @override
  String get assignRolledValues => 'Assign rolled values to abilities:';

  @override
  String get rollAllTooltip => 'Roll All';

  @override
  String get chooserace => 'Choose Species';

  @override
  String get choosebackground => 'Choose Background';

  @override
  String get completeallsteps =>
      'Please complete all steps before creating the character.';

  @override
  String get choosefeat => 'Choose Feat';

  @override
  String get chooseskills => 'Choose Skills';

  @override
  String get setabilityscores => 'Set Ability Scores';

  @override
  String get selectSkillProficiencies => 'Select Skill Proficiencies';

  @override
  String get selectSkillExpertise => 'Select Skill Expertise';

  @override
  String availableSkillChoices(Object count) {
    return 'Available Skill Choices: $count';
  }

  @override
  String selectUpToSkills(Object count) {
    return 'Select up to $count skills';
  }

  @override
  String get fromBackground => 'From Background';

  @override
  String get fromRace => 'From Species';

  @override
  String get choosespells => 'Choose Spells';

  @override
  String get maximumspelllevel => 'Maximum Spell Level';

  @override
  String get nospellsavailable =>
      'No spells available for this class and level.';

  @override
  String get done => 'Done';

  @override
  String usedpoints(Object used, Object pool) {
    return 'Points Used: $used / $pool';
  }

  @override
  String rolledstats(Object values) {
    return 'Rolled values: $values';
  }

  @override
  String get notrolledyet => 'Not rolled yet';

  @override
  String get exitConfirmationMessage =>
      'Are you sure you want to leave? Your progress will be lost.';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get exitCharacterCreator => 'Exit Character Creator';

  @override
  String get session => 'Session';

  @override
  String get hostSession => 'Host Session';

  @override
  String get joinedSession => 'Joined Session';

  @override
  String get sessionSettings => 'Session Settings';

  @override
  String get showPlayerHP => 'Show Player HP to Clients';

  @override
  String get showPlayerAC => 'Show Player AC to Clients';

  @override
  String get unnamedSession => 'Unnamed Session';

  @override
  String hostingSessionMessage(Object sessionName) {
    return 'Hosting \"$sessionName\"';
  }

  @override
  String get chooseCharacter => 'Choose Character';

  @override
  String get noCharactersFound =>
      'No characters found. Please create one first.';

  @override
  String get selectYourCharacter => 'Select your character';

  @override
  String get pleaseSelectCharacter => 'Please select a character!';

  @override
  String get join => 'Join';

  @override
  String get enterSessionNameHint => 'Enter session name...';

  @override
  String get serverRunning => 'Server Running...';

  @override
  String get startHosting => 'Start Hosting';

  @override
  String get searchingForSessions => 'Searching for sessions...';

  @override
  String get hostStartFailed =>
      'Could not start hosting. The port may already be in use.';

  @override
  String get joinConnectionFailed =>
      'Could not connect to the session. Check the address, port and network.';

  @override
  String get joinRejected => 'The host rejected the connection.';

  @override
  String get discoveryFailed =>
      'Could not search for sessions on this network.';

  @override
  String get discoveryEmptyTitle => 'No sessions found';

  @override
  String get discoveryEmptyMessage =>
      'Make sure the host is on the same network and hosting, then try again or connect by IP.';

  @override
  String get connectByIp => 'Connect by IP';

  @override
  String get creatorNeedsCompendium =>
      'Guided creation needs classes, species and backgrounds in the Compendium. Import a compendium to enable it.';

  @override
  String get unknownPlayer => 'Unknown Player';

  @override
  String get wikiSaveDialogTitle => 'Save Compendium';

  @override
  String featureAdded(String name) {
    return 'Feature $name added successfully!';
  }

  @override
  String get selectAbilityIncreases => 'Select Ability Score Increases';

  @override
  String get selectAbilities => 'Select Abilities';

  @override
  String get selectSavingThrowsAndSkills => 'Select Saving Throws & Skills';

  @override
  String get sizeTiny => 'Tiny';

  @override
  String get sizeSmall => 'Small';

  @override
  String get sizeMedium => 'Medium';

  @override
  String get sizeLarge => 'Large';

  @override
  String get sizeHuge => 'Huge';

  @override
  String get sizeGargantuan => 'Gargantuan';

  @override
  String wikiImportFileInfo(String name, String size, Object entries) {
    return 'File: $name · $size · $entries entries';
  }

  @override
  String get removePlayer => 'Remove Player';

  @override
  String removePlayerConfirm(String name) {
    return 'Remove $name from the initiative list?';
  }

  @override
  String get sessionEndedTitle => 'Session ended';

  @override
  String get sessionEndedMessage => 'The connection to the host was lost.';

  @override
  String get backToHome => 'Back to Home';

  @override
  String get rejoin => 'Rejoin';

  @override
  String get quitSessionConfirm => 'Quit session?';

  @override
  String get quitSessionConfirmMessage =>
      'You will leave the session and stop sharing your character stats.';

  @override
  String get combatantNameRequired => 'Enter a name.';

  @override
  String get invalidNumber => 'Enter a valid number.';

  @override
  String get acInvalid => 'Enter an armor class of 0 or greater.';

  @override
  String get ipAddressLabel => 'IP address';

  @override
  String get portLabel => 'Port';

  @override
  String get invalidAddress => 'Enter a valid IP address and port.';

  @override
  String get connectingToSession => 'Connecting...';

  @override
  String get unknownSession => 'Unknown Session';

  @override
  String get hostGame => 'Host Game';

  @override
  String get joinGame => 'Join Game';

  @override
  String get sessionLobby => 'D&D Session Lobby';

  @override
  String get confirmStopHosting => 'Confirm Stop Hosting';

  @override
  String get stopHostingWarning =>
      'Are you sure you want to stop hosting this session? All players will be disconnected.';

  @override
  String get stopHosting => 'Stop Hosting';

  @override
  String setInitiativeFor(Object playerName) {
    return 'Set Initiative for $playerName';
  }

  @override
  String hostingSessionTitle(Object sessionName) {
    return 'Hosting: $sessionName';
  }

  @override
  String get sessionInfo => 'Session Info';

  @override
  String get connectedPlayers => 'Connected Players:';

  @override
  String get nextTurn => 'Next Turn';

  @override
  String get noPlayersConnected => 'No players connected yet.';

  @override
  String get initiativeLabel => 'Initiative: ';

  @override
  String get addMonsterNpc => 'Add Monster/NPC';

  @override
  String get viewFullDetails => 'View Full Details';

  @override
  String get editName => 'Edit Name';

  @override
  String get editHp => 'Edit hit points';

  @override
  String get decreaseHp => 'Decrease HP';

  @override
  String get increaseHp => 'Increase HP (hold to repeat)';

  @override
  String get editProfileImage => 'Edit profile image';

  @override
  String get editAc => 'Edit AC';

  @override
  String editNameFor(Object name) {
    return 'Edit Name for $name';
  }

  @override
  String editHpFor(Object name) {
    return 'Edit HP for $name';
  }

  @override
  String editAcFor(Object name) {
    return 'Edit AC for $name';
  }

  @override
  String get armorClass => 'Armor Class';

  @override
  String sessionTitle(Object sessionName) {
    return 'Session: $sessionName';
  }

  @override
  String get loading => 'Loading...';

  @override
  String get quitSession => 'Quit Session';

  @override
  String get playersAndInitiative => 'Players & Initiative:';

  @override
  String get you => 'You';

  @override
  String get monsterNpc => 'Monster/NPC';

  @override
  String get player => 'Player';

  @override
  String get basicInfo => 'Basic Info';

  @override
  String get combatStats => 'Combat Stats';

  @override
  String get abilityScores => 'Ability Scores';

  @override
  String get otherStats => 'Other Stats';

  @override
  String get str => 'STR';

  @override
  String get dex => 'DEX';

  @override
  String get con => 'CON';

  @override
  String get int => 'INT';

  @override
  String get wis => 'WIS';

  @override
  String get cha => 'CHA';

  @override
  String get savesOptional => 'Saves (optional)';

  @override
  String get skillsOptional => 'Skills (optional)';

  @override
  String get resistancesOptional => 'Resistances (optional)';

  @override
  String get vulnerabilitiesOptional => 'Vulnerabilities (optional)';

  @override
  String get immunitiesOptional => 'Immunities (optional)';

  @override
  String get conditionImmunitiesOptional => 'Condition Immunities (optional)';

  @override
  String get sensesOptional => 'Senses (optional)';

  @override
  String get languagesOptional => 'Languages (optional)';

  @override
  String get speed => 'Speed';

  @override
  String get addMonster => 'Add Monster';

  @override
  String get addRace => 'Add Species';

  @override
  String get addBackground => 'Add Background';

  @override
  String get addClass => 'Add Class';

  @override
  String get addSpellWiki => 'Add Spell';

  @override
  String get addTalent => 'Add Talent';

  @override
  String get addFeat => 'Add Feat';

  @override
  String get setHitPoints => 'Set Hit Points';

  @override
  String get hitPoints => 'Hit Points';

  @override
  String get hpMethod => 'HP Method';

  @override
  String get rollHp => 'Roll';

  @override
  String get medianHp => 'Median';

  @override
  String get customHp => 'Custom';

  @override
  String get hitDie => 'Hit Die';

  @override
  String get constitutionModifier => 'Constitution Modifier';

  @override
  String get reroll => 'Reroll';

  @override
  String levelHp(Object level, Object hp) {
    return 'Level $level: $hp HP';
  }

  @override
  String get maxLevel => '(Max)';

  @override
  String get totalHp => 'Total HP';

  @override
  String totalHpValue(Object hp) {
    return 'Total HP: $hp';
  }

  @override
  String get pleaseSetValidHp => 'Please set valid HP';

  @override
  String hpDisplay(Object hp) {
    return 'HP: $hp';
  }

  @override
  String get joinFoundryVtt => 'Join Foundry VTT';

  @override
  String get foundryConnect => 'Connect to Foundry VTT';

  @override
  String get foundryUrl => 'Foundry Server URL';

  @override
  String get foundryUrlHint => 'e.g. 192.168.1.50:30000';

  @override
  String get foundryUserId => 'User ID';

  @override
  String get foundryPassword => 'Password';

  @override
  String get foundryConnecting => 'Connecting...';

  @override
  String get foundryConnected => 'Connected to Foundry VTT';

  @override
  String get foundryConnectionFailed => 'Connection failed';

  @override
  String get foundryAuthFailed => 'Authentication failed';

  @override
  String get foundryModuleNotActive =>
      'BonoDND Bridge module not active in Foundry';

  @override
  String get foundryDisconnect => 'Disconnect';

  @override
  String get foundryNoScene => 'No active scene';

  @override
  String foundryRound(Object round) {
    return 'Round $round';
  }

  @override
  String foundryTurn(Object turn) {
    return 'Turn $turn';
  }

  @override
  String foundryCombatActive(Object round) {
    return 'Combat: Round $round';
  }

  @override
  String get foundryTokenDetails => 'Token Details';

  @override
  String get foundryDamage => 'Damage';

  @override
  String get foundryHeal => 'Heal';

  @override
  String get foundryApply => 'Apply';

  @override
  String get foundryConditions => 'Conditions';

  @override
  String get foundryAmount => 'Amount';

  @override
  String get foundryCharacters => 'Characters';

  @override
  String get foundryNoCharacters => 'No owned characters found';

  @override
  String get foundryLoadingCharacters => 'Loading characters...';

  @override
  String get foundrySpellSlots => 'Spell Slots';

  @override
  String get foundryCurrency => 'Currency';

  @override
  String get foundryAbilityScores => 'Ability Scores';

  @override
  String get foundryProfileDetails => 'Profile Details';

  @override
  String get foundryPersonality => 'Personality';

  @override
  String get foundrySubclass => 'Subclass';

  @override
  String get foundrySize => 'Size';

  @override
  String get foundryCreatureType => 'Creature Type';

  @override
  String get foundryIdeals => 'Ideals';

  @override
  String get foundryBonds => 'Bonds';

  @override
  String get foundryFlaws => 'Flaws';

  @override
  String get foundryBiography => 'Biography';

  @override
  String get foundryProficiencies => 'Proficiencies and Defenses';

  @override
  String get foundryLanguages => 'Languages';

  @override
  String get foundryWeaponProficiencies => 'Weapon Proficiencies';

  @override
  String get foundryArmorProficiencies => 'Armor Proficiencies';

  @override
  String get foundryToolProficiencies => 'Tool Proficiencies';

  @override
  String get foundryResistances => 'Damage Resistances';

  @override
  String get foundryImmunities => 'Damage Immunities';

  @override
  String get foundryVulnerabilities => 'Damage Vulnerabilities';

  @override
  String get foundryConditionImmunities => 'Condition Immunities';

  @override
  String get foundryWeapons => 'Weapons';

  @override
  String get foundrySpells => 'Spells';

  @override
  String get foundryExhaustion => 'Exhaustion';

  @override
  String get foundryInspiration => 'Inspiration';

  @override
  String get foundryDeathSaves => 'Death Saves';

  @override
  String get foundrySenses => 'Senses';

  @override
  String get appTagline => 'D&D Companion Codex';

  @override
  String get homeHeroTitle => 'Hall of Heroes';

  @override
  String get homeHeroSubtitle =>
      'Steward your characters, lore and table sessions.';

  @override
  String get quickActions => 'Quick Actions';

  @override
  String get characters => 'Characters';

  @override
  String get searchCharacters => 'Search characters...';

  @override
  String get openCharacter => 'Open character sheet';

  @override
  String get moreActions => 'More actions';

  @override
  String get noCharactersMessage =>
      'Forge your first hero or import an existing character sheet to begin your adventure.';

  @override
  String get quickWikiSubtitle => 'Spells, items, classes & more';

  @override
  String get quickSessionSubtitle => 'Host or join a table';

  @override
  String sessionHostingStatus(Object name) {
    return 'Hosting: $name';
  }

  @override
  String sessionConnectedStatus(Object name) {
    return 'Connected: $name';
  }

  @override
  String get quickSettingsSubtitle => 'Appearance, language & updates';

  @override
  String get creationCreatorHint => 'Step-by-step guided creation';

  @override
  String get creationBlankHint => 'Start from a blank character sheet';

  @override
  String get appearance => 'Appearance';

  @override
  String get appearanceSubtitle => 'Choose how BonoDND looks';

  @override
  String get themeSubtitle => 'Dark fantasy or parchment light';

  @override
  String get languageSubtitle => 'Interface language';

  @override
  String get updates => 'Updates';

  @override
  String get updatesSubtitle => 'Check for a newer version of BonoDND';

  @override
  String get aboutSection => 'About';

  @override
  String get creditsLicenses => 'Credits & Licenses';

  @override
  String get iconAttribution =>
      'Icons: Intrinsical\'s D&D 5e Icon Set by David Kor Kian Wei, licensed under CC BY-SA 4.0.';

  @override
  String get fontsAttribution =>
      'Fonts: Cinzel and Inter, licensed under the SIL Open Font License 1.1.';

  @override
  String get appDescription =>
      'A Dungeons & Dragons companion for characters, compendium lore and table sessions.';

  @override
  String get exportFormatHint => 'Choose an export format';

  @override
  String get tabCombat => 'Combat';

  @override
  String get tabStats => 'Stats';

  @override
  String get currency => 'Currency';

  @override
  String get noItemsYet => 'Your pack is empty. Add an item to get started.';

  @override
  String get noWeaponsYet => 'No weapons yet. Add a weapon to your arsenal.';

  @override
  String get noSpellsYet => 'No spells yet. Add a spell to your spellbook.';

  @override
  String get noNotesYet =>
      'No notes yet. Add a note to begin chronicling your adventure.';

  @override
  String get searchSpells => 'Search spells...';

  @override
  String get searchNotes => 'Search notes...';

  @override
  String get searchWeapons => 'Search weapons...';

  @override
  String get spellbook => 'Spellbook';

  @override
  String get weaponsArsenal => 'Weapons';

  @override
  String get journal => 'Journal';

  @override
  String get itemsList => 'Items';

  @override
  String get spellcasting => 'Spellcasting';

  @override
  String get lastPlayed => 'Last played';

  @override
  String get characterDeleted => 'Character deleted';

  @override
  String get characterCreated => 'Character created';

  @override
  String get saving => 'Saving...';

  @override
  String get saved => 'Saved';

  @override
  String get saveFailed => 'Could not save';

  @override
  String get operationFailed => 'Something went wrong. Please try again.';

  @override
  String get deleted => 'Deleted';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get searchItems => 'Search items...';

  @override
  String get searchWiki => 'Search wiki...';

  @override
  String get compendium => 'Compendium';

  @override
  String get compendiumSubtitle => 'Explore spells, monsters, items and more';

  @override
  String get searchCompendium => 'Search the compendium...';

  @override
  String get browseCategories => 'Browse Categories';

  @override
  String get continueReading => 'Continue Reading';

  @override
  String get favorites => 'Favorites';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String entryCount(String count) {
    return '$count entries';
  }

  @override
  String showingResults(String shown, String total) {
    return '$shown of $total';
  }

  @override
  String get titleMatches => 'Name matches';

  @override
  String get descriptionMatches => 'In descriptions';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get compendiumEmptyTitle => 'Compendium is empty';

  @override
  String get compendiumEmptyMessage =>
      'Import a wiki XML file to start exploring.';

  @override
  String get startTypingSearch =>
      'Start typing to search names and descriptions.';

  @override
  String get favoritesHint => 'Star entries to keep them close at hand.';

  @override
  String get slotsUsed => 'Used';

  @override
  String get useSpellSlot => 'Mark slot as used';

  @override
  String get restoreSpellSlot => 'Restore slot';

  @override
  String get currentTurn => 'Current turn';

  @override
  String get rest => 'Rest';

  @override
  String get tapToEdit => 'Tap to edit';

  @override
  String get noConditionsYet => 'No active conditions';

  @override
  String get noTrackersYet => 'No trackers yet';

  @override
  String get noCompanionsYet => 'No companions or summons yet';

  @override
  String get chooseitems => 'Choose Items';

  @override
  String get nameRequired => 'Please enter a character name';

  @override
  String get itemNameRequired => 'Please enter an item name';

  @override
  String get weaponNameRequired => 'Please enter a weapon name';

  @override
  String get spellNameRequired => 'Please enter a spell name';

  @override
  String get featNameRequired => 'Please enter a feat name';

  @override
  String get stepsComplete => 'steps complete';

  @override
  String get wikiNotAvailable => 'Wiki not available';

  @override
  String get imported => 'imported';

  @override
  String get noSearchResultsHint => 'Try a different search term.';

  @override
  String get navCharacter => 'Character';

  @override
  String get navSpells => 'Spells';

  @override
  String get navWeapons => 'Weapons';

  @override
  String get navEquipment => 'Equipment';

  @override
  String get navMore => 'More';

  @override
  String get quickNotesSubtitle => 'Background, personality & feats';

  @override
  String get appStatus => 'App Status';

  @override
  String get characterProfile => 'Character Profile';

  @override
  String get characterProfileSubtitle => 'Details, appearance & biography';

  @override
  String get notesSubtitle => 'Character notes, quests & reminders';

  @override
  String get profileDetailsTab => 'Details';

  @override
  String get profileAppearanceTab => 'Appearance';

  @override
  String get profilePersonalityTab => 'Personality';

  @override
  String get profileBiographyTab => 'Biography';

  @override
  String get profileProficiencies => 'Proficiencies';

  @override
  String get profileAppearanceHint =>
      'Describe your character\'s physical appearance, distinguishing features, clothing, scars, and other details...';

  @override
  String get profilePersonalityTraitsHint =>
      'How does your character behave? What traits stand out to others?';

  @override
  String get profileIdealsHint =>
      'What does your character stand for? What principles guide them?';

  @override
  String get profileBondsHint => 'Who or what is your character connected to?';

  @override
  String get profileFlawsHint =>
      'What weaknesses, fears, or flaws does your character have?';

  @override
  String get profileBiographyHint => 'Write your character\'s backstory...';

  @override
  String get newNote => 'New Note';

  @override
  String get editNote => 'Edit Note';

  @override
  String get deleteNote => 'Delete Note';

  @override
  String get deleteNoteConfirm => 'Delete this note?';

  @override
  String get noteTitleHint => 'Note title';

  @override
  String get noteContentHint => 'Write your note...';

  @override
  String get noteCategory => 'Category';

  @override
  String get untitledNote => 'Untitled Note';

  @override
  String get noteNoContent => 'No content yet';

  @override
  String get pinNote => 'Pin';

  @override
  String get unpinNote => 'Unpin';

  @override
  String get noteSort => 'Sort by';

  @override
  String get noteSortModifiedNewest => 'Modified: newest first';

  @override
  String get noteSortModifiedOldest => 'Modified: oldest first';

  @override
  String get noteSortCreatedNewest => 'Created: newest first';

  @override
  String get noteSortCreatedOldest => 'Created: oldest first';

  @override
  String get allCategories => 'All';

  @override
  String get noCategory => 'No category';

  @override
  String get noteCategoryGeneral => 'General';

  @override
  String get noteCategoryQuest => 'Quest';

  @override
  String get noteCategoryNpc => 'NPC';

  @override
  String get noteCategoryLocation => 'Location';

  @override
  String get noteCategoryLore => 'Lore';

  @override
  String get noteCategorySession => 'Session';

  @override
  String get noteCategoryItems => 'Items';

  @override
  String get noteCategoryMisc => 'Miscellaneous';

  @override
  String get noNotesFound => 'No matching notes found.';

  @override
  String get noFeatsYet => 'No feats yet.';

  @override
  String get notesLoadError => 'Could not load notes.';

  @override
  String get retry => 'Retry';

  @override
  String get wikiUnspecified => 'Unspecified';

  @override
  String get wikiCustomSource => 'Custom';

  @override
  String get wikiModified => 'Modified';

  @override
  String get wikiEdition => 'Edition';

  @override
  String get wikiAllEditions => 'All editions';

  @override
  String get wikiAllSources => 'All sources';

  @override
  String get wikiSource => 'Source';

  @override
  String get wikiRelated => 'Related';

  @override
  String get wikiOtherVersions => 'Other versions';

  @override
  String get wikiOverview => 'Overview';

  @override
  String get wikiAtAGlance => 'At a glance';

  @override
  String get wikiContents => 'Contents';

  @override
  String get wikiFeatures => 'Features';

  @override
  String get wikiClassFeatures => 'Class Features';

  @override
  String get wikiSpellcasting => 'Spellcasting';

  @override
  String get wikiStartingEquipment => 'Starting Equipment';

  @override
  String get wikiStartingWealth => 'Starting Wealth';

  @override
  String get wikiStatistics => 'Statistics';

  @override
  String get wikiStealth => 'Stealth';

  @override
  String get wikiDetails => 'Details';

  @override
  String get wikiBenefits => 'Benefits';

  @override
  String get wikiSpecialRules => 'Special Rules';

  @override
  String get wikiEnvironment => 'Environment';

  @override
  String get wikiSpellsForClass => 'Spells';

  @override
  String get wikiImportPreviewTitle => 'Import preview';

  @override
  String get wikiImportPreparing => 'Analyzing file...';

  @override
  String get wikiImportApplying => 'Importing...';

  @override
  String get wikiImportMerge => 'Merge';

  @override
  String get wikiImportReplaceAll => 'Replace all';

  @override
  String get wikiImportMergeHint =>
      'Adds new entries, updates imported entries, and protects custom or modified entries.';

  @override
  String get wikiImportReplaceHint =>
      'Deletes all existing Compendium entries (including custom ones) before importing. A backup is created automatically.';

  @override
  String get wikiImportNew => 'New';

  @override
  String get wikiImportUpdated => 'Updated';

  @override
  String get wikiImportUnchanged => 'Unchanged';

  @override
  String get wikiImportProtected => 'Protected conflicts';

  @override
  String get wikiImportSkipped => 'Skipped';

  @override
  String get wikiImportSources => 'Primary sources';

  @override
  String get wikiImportAdditionalSources => 'Also referenced';

  @override
  String get wikiImportWarnings => 'Warnings';

  @override
  String get wikiImportApply => 'Import';

  @override
  String get wikiImportCancel => 'Cancel';

  @override
  String get wikiImportReplaceConfirmTitle => 'Replace all?';

  @override
  String get wikiImportReplaceConfirmMessage =>
      'All existing Compendium entries will be deleted. A backup is created automatically beforehand.';

  @override
  String wikiImportSuccess(String added, String updated, String conflicts) {
    return '$added new, $updated updated, $conflicts protected';
  }

  @override
  String wikiImportBackup(String path) {
    return 'Backup: $path';
  }

  @override
  String get noteAddText => 'Text';

  @override
  String get noteAddImage => 'Image';

  @override
  String get noteAddDrawing => 'Drawing';

  @override
  String get noteImage => 'image';

  @override
  String get noteImages => 'images';

  @override
  String get noteDrawing => 'drawing';

  @override
  String get noteDrawings => 'drawings';

  @override
  String get noteImageLoading => 'Processing image...';

  @override
  String get noteImageUnavailable => 'Image unavailable';

  @override
  String get noteImageInsertFailed => 'Could not insert image.';

  @override
  String get noteDrawingUnavailable => 'Drawing unavailable';

  @override
  String get noteDrawingTitle => 'Draw';

  @override
  String get noteDrawingToolPen => 'Pen';

  @override
  String get noteDrawingToolEraser => 'Eraser';

  @override
  String get noteDrawingColor => 'Color';

  @override
  String get noteDrawingCustomColor => 'Custom color';

  @override
  String get noteDrawingPenSize => 'Pen size';

  @override
  String get noteDrawingHue => 'Hue';

  @override
  String get noteDrawingSaturation => 'Saturation';

  @override
  String get noteDrawingValue => 'Brightness';

  @override
  String get reorderNoteBlock => 'Reorder block';

  @override
  String get noteDrawingUndo => 'Undo';

  @override
  String get noteDrawingRedo => 'Redo';

  @override
  String get noteDrawingClear => 'Clear canvas';

  @override
  String get noteDrawingSaveFailed => 'Could not save drawing.';

  @override
  String get noteReplaceImage => 'Replace image';

  @override
  String get noteReplaceAction => 'Replace';

  @override
  String get noteReplaceAnnotatedImageConfirm =>
      'Replacing this image will remove its annotation.';

  @override
  String get noteImageSourceTitle => 'Add image';

  @override
  String get noteChooseFromGallery => 'Choose from gallery';

  @override
  String get noteTakePhoto => 'Take photo';

  @override
  String get noteCameraPermissionDenied =>
      'Camera access is needed to take a photo.';

  @override
  String get noteCameraUnavailable => 'Camera is not available on this device.';

  @override
  String get noteAnnotateTitle => 'Annotate';

  @override
  String get noteAnnotateImage => 'Annotate image';

  @override
  String get noteEditAnnotation => 'Edit annotation';

  @override
  String get noteClearAnnotations => 'Clear annotations';

  @override
  String get noteAnnotationSaveFailed => 'Could not save annotation.';

  @override
  String get noteAnnotationHintTouch =>
      'One finger draws · Pinch with two fingers to zoom and pan';

  @override
  String get noteAnnotationHintDesktop =>
      'Drag to draw · Scroll to zoom · Hold Space and drag to pan';

  @override
  String get noteRemoveAnnotation => 'Remove annotation';

  @override
  String get noteRemoveAnnotationTitle => 'Remove annotation?';

  @override
  String get noteRemoveAnnotationConfirm =>
      'The drawing over the image will be removed. The image itself stays unchanged.';

  @override
  String get noteRemoveAnnotatedImageTitle => 'Remove annotated image?';

  @override
  String get noteRemoveAnnotatedImageConfirm =>
      'The image and its annotation will be removed.';

  @override
  String get noteRemoveBlock => 'Remove';

  @override
  String get hpMaxInvalid => 'Enter a maximum HP of 0 or greater.';

  @override
  String get hpValueInvalid => 'Enter a value between 0 and maximum HP.';

  @override
  String get noteCanvasClearConfirm =>
      'Clear the whole canvas? This cannot be undone.';

  @override
  String get noteRemoveBlockTitle => 'Remove this block?';

  @override
  String get noteRemoveBlockConfirm =>
      'This block will be permanently removed from the note. This cannot be undone.';

  @override
  String deleteNoteMediaConfirm(String title, Object images, Object drawings) {
    return 'Delete \"$title\" with $images image(s) and $drawings drawing(s)? This cannot be undone.';
  }

  @override
  String get noteImageSize => 'Image size';

  @override
  String get noteSizeSmall => 'Small';

  @override
  String get noteSizeMedium => 'Medium';

  @override
  String get noteSizeFull => 'Full width';

  @override
  String get noteEditDrawing => 'Edit drawing';

  @override
  String get wikiSelect => 'Select';

  @override
  String get wikiSelected => 'Selected';

  @override
  String get wikiClearSelection => 'Clear';

  @override
  String wikiSelectedCount(Object count) {
    return '$count selected';
  }

  @override
  String wikiImportCount(Object count, Object items) {
    return 'Import $count $items';
  }

  @override
  String wikiSelectCount(Object count, Object items) {
    return 'Select $count $items';
  }

  @override
  String wikiImportedCount(Object count, Object items) {
    return '$count $items imported';
  }

  @override
  String wikiAddedCount(Object count, Object items) {
    return '$count $items added';
  }

  @override
  String get wikiVersatile => 'Versatile';

  @override
  String get wikiProperties => 'Properties';

  @override
  String get wikiMagicItem => 'Magic item';

  @override
  String get wikiWeaponType => 'Weapon type';

  @override
  String get wikiMelee => 'Melee';

  @override
  String get wikiRanged => 'Ranged';

  @override
  String get wikiImportSpellsTitle => 'Import spells';

  @override
  String get wikiImportItemsTitle => 'Import items';

  @override
  String get wikiImportCreaturesTitle => 'Import creatures';

  @override
  String get wikiImportWeaponsTitle => 'Import weapons';

  @override
  String get wikiImportSpellsFromWiki => 'Import Spells from Wiki';

  @override
  String get wikiImportWeaponsFromWiki => 'Import Weapons from Wiki';

  @override
  String get wikiImportItemsFromWiki => 'Import Items from Wiki';

  @override
  String get wikiNewSpell => 'New Spell';

  @override
  String get wikiNewWeapon => 'New Weapon';

  @override
  String get wikiNewItem => 'New Item';

  @override
  String wikiCreatorSpellContext(Object className, Object maxLevel) {
    return 'Only $className spells up to level $maxLevel are shown';
  }

  @override
  String get archiveFormatTitle => 'BonoDND Archive';

  @override
  String get archiveFormatSubtitle => 'Profile, notes and media (.bdnd.zip)';

  @override
  String get whatsNew => 'What\'s New';

  @override
  String get whatsNewSubtitle => 'Here\'s what\'s new in this version.';

  @override
  String get whatsNewFeatures => 'New Features';

  @override
  String get whatsNewImprovements => 'Improvements';

  @override
  String get whatsNewFixes => 'Bug Fixes';

  @override
  String get whatsNewGotIt => 'Got it';

  @override
  String get whatsNewSettingsSubtitle => 'Review current and earlier releases';

  @override
  String creatorStepOf(Object current, Object total) {
    return 'Step $current of $total';
  }

  @override
  String get creatorSteps => 'Steps';

  @override
  String get creatorBack => 'Back';

  @override
  String get creatorContinue => 'Continue';

  @override
  String get creatorSkipForNow => 'Skip for now';

  @override
  String get creatorCreateCharacter => 'Create Character';

  @override
  String get creatorStepOverviewTitle => 'Creation Steps';

  @override
  String get creatorStepCompleted => 'Completed';

  @override
  String get creatorStepCurrent => 'Current';

  @override
  String get creatorStepSkipped => 'Skipped';

  @override
  String get creatorStepLocked => 'Not available yet';

  @override
  String get creatorStepIdentity => 'Identity';

  @override
  String get creatorStepOrigin => 'Origin';

  @override
  String get creatorStepFeat => 'Feat';

  @override
  String get creatorStepAbilities => 'Ability Scores';

  @override
  String get creatorStepSkills => 'Skills';

  @override
  String get creatorStepSpells => 'Spells';

  @override
  String get creatorStepEquipment => 'Equipment';

  @override
  String get creatorStepHitPoints => 'Hit Points';

  @override
  String get creatorStepReview => 'Review & Create';

  @override
  String get creatorOptional => 'Optional';

  @override
  String get creatorRequired => 'Required';

  @override
  String get creatorInvalidationTitle => 'Replace dependent choices?';

  @override
  String creatorInvalidationMessage(Object steps) {
    return 'Changing this will clear these completed steps:\n$steps';
  }

  @override
  String get creatorReplace => 'Replace choices';

  @override
  String get creatorNameTooLong => 'The name is too long.';

  @override
  String get creatorCharacterExists =>
      'A character with this name already exists.';

  @override
  String get creatorOriginIntro =>
      'Choose the foundation of your character. All source books can be combined.';

  @override
  String get creatorChange => 'Change';

  @override
  String get creatorChoose => 'Choose';

  @override
  String get creatorSelected => 'Selected';

  @override
  String get creatorOriginRuleNote =>
      '2024 background boosts replace fixed legacy racial bonuses.';

  @override
  String get creatorFeatOptionalHint =>
      'You can skip this step. Feats from all source books are supported.';

  @override
  String get creatorRemoveFeat => 'Remove feat';

  @override
  String get creatorManualChecklist => 'Resolve manually';

  @override
  String get creatorManualChecklistHint =>
      'These effects are not automated. Resolve them with your group; they do not block creation.';

  @override
  String get creatorManualResolved => 'Resolved';

  @override
  String get creatorAbilityMethod => 'Method';

  @override
  String get creatorBaseScore => 'Base';

  @override
  String get creatorBonusColumn => 'Bonus';

  @override
  String get creatorTotalScore => 'Total';

  @override
  String get creatorModifier => 'Modifier';

  @override
  String creatorAbilityOriginBonuses(Object source) {
    return '$source bonuses';
  }

  @override
  String get creatorCustomizeBonuses => 'Customize bonuses';

  @override
  String get creatorCustomizeHint =>
      'Reassign the same bonus amounts to any abilities.';

  @override
  String get creatorBonusPattern => 'Bonus split';

  @override
  String get creatorBonusPatternPlusTwoPlusOne => '+2 / +1';

  @override
  String get creatorBonusPatternThreePlusOne => '+1 / +1 / +1';

  @override
  String creatorBonusSlot(Object amount) {
    return '+$amount';
  }

  @override
  String creatorFeatBonuses(Object feat) {
    return '$feat ability increases';
  }

  @override
  String get creatorAbilityStandardInvalid =>
      'Assign the six Standard Array values exactly once.';

  @override
  String get creatorAbilityPointBuyInvalid =>
      'Ability scores must be between 8 and 15 and use at most 27 points.';

  @override
  String get creatorAbilityRolledInvalid =>
      'Roll six values and assign each one to a different ability.';

  @override
  String get creatorAbilityCustomInvalid =>
      'Enter a whole number from 3 to 18 for each ability.';

  @override
  String get creatorAbilityBonusAssignmentsRequired =>
      'Assign every origin bonus to a different ability.';

  @override
  String get creatorAbilityFeatBonusesRequired =>
      'Assign every feat ability increase to a different ability.';

  @override
  String get creatorClassSkillChoices => 'Class skill choices';

  @override
  String creatorChooseRemaining(Object remaining, Object total) {
    return '$remaining of $total remaining';
  }

  @override
  String get creatorAutoGranted => 'Granted automatically';

  @override
  String get creatorGrantedProficiencies =>
      'Proficiencies from species, background, and feats';

  @override
  String creatorChooseOptions(Object count, Object label) {
    return 'Choose $count: $label';
  }

  @override
  String get creatorExpertise => 'Expertise';

  @override
  String get creatorOtherProficiencies => 'Other proficiencies';

  @override
  String creatorSelectOptionsTitle(Object count) {
    return 'Select $count';
  }

  @override
  String creatorSelectedCount(Object selected, Object count) {
    return '$selected / $count selected';
  }

  @override
  String get creatorNoChoicesNeeded => 'No further choices needed.';

  @override
  String get creatorSkillsRequiredHint =>
      'Choose the full class allotment and complete every granted choice.';

  @override
  String get creatorToolProficiency => 'Tools';

  @override
  String get creatorLanguageProficiency => 'Languages';

  @override
  String get creatorArmorProficiency => 'Armor';

  @override
  String get creatorWeaponProficiency => 'Weapons';

  @override
  String get creatorSavingThrowProficiency => 'Saving throws';

  @override
  String get creatorSkills => 'Skills';

  @override
  String get creatorSpellsIntro =>
      'Select the spells your character can use now. Counts come from the selected class, feats, species, and background.';

  @override
  String get creatorChangeSpells => 'Change spells';

  @override
  String get creatorNoEligibleSpells => 'No eligible spells were found.';

  @override
  String get creatorBackToReview => 'Back to Review';

  @override
  String get creatorSpellNoEligibleData =>
      'The compendium has no eligible spells for this requirement. You can continue without selecting spells.';

  @override
  String get creatorChangeClass => 'Change class';

  @override
  String get creatorSkipSpells => 'Skip spells';

  @override
  String get creatorSpellGrantVariant => 'Spell list';

  @override
  String get creatorSpellAbilityChoice => 'Spellcasting ability';

  @override
  String get creatorSpellQuotaPrepared => 'Prepared spells';

  @override
  String get creatorSpellQuotaKnown => 'Spells known';

  @override
  String get creatorSpellQuotaCantrips => 'Cantrips';

  @override
  String get creatorSpellQuotaSpells => 'Spells';

  @override
  String creatorSpellQuotaLevel(Object level) {
    return 'Level $level spells';
  }

  @override
  String get creatorSpellQuotaFrequencyDaily =>
      'Can be cast once per long rest';

  @override
  String get creatorSpellQuotaNoteFallback =>
      'The compendium does not define an exact count for this class. Choose at least one eligible spell.';

  @override
  String creatorSpellSelectedCount(Object selected) {
    return '$selected selected';
  }

  @override
  String creatorSpellCountError(Object count) {
    return 'Select exactly $count.';
  }

  @override
  String get creatorSpellMinError => 'Select at least one.';

  @override
  String get creatorSpellRequiredHint =>
      'Complete every spell source before continuing.';

  @override
  String get creatorEquipmentOptionalHint =>
      'Equipment is optional. Choose a suggested loadout, add items manually, or skip.';

  @override
  String get creatorLoadoutSuggestions => 'Suggested loadouts';

  @override
  String get creatorNoLoadoutSuggestions =>
      'No structured starting equipment is available for the current origin.';

  @override
  String get creatorNone => 'None';

  @override
  String creatorQuantity(Object quantity) {
    return 'Qty $quantity';
  }

  @override
  String creatorCurrencySummary(Object gp, Object sp, Object cp) {
    return '$gp GP, $sp SP, $cp CP';
  }

  @override
  String creatorFlexibleCount(Object label, Object count) {
    return '$label ×$count';
  }

  @override
  String get creatorChooseFlexible => 'Choose';

  @override
  String creatorFlexibleIncomplete(Object count, Object label) {
    return 'Choose exactly $count for: $label';
  }

  @override
  String get creatorManualItems => 'Manual items';

  @override
  String get creatorNoManualItems => 'No manual items selected yet.';

  @override
  String get creatorAddItems => 'Add items';

  @override
  String get creatorChangeItems => 'Change manual items';

  @override
  String get creatorLoadoutManaged => 'Included by your selected loadout';

  @override
  String get creatorStartingCurrency => 'Starting currency';

  @override
  String get creatorRemove => 'Remove';

  @override
  String get creatorHpHint =>
      'Hit points are calculated from your class hit die, level, and Constitution modifier.';

  @override
  String get creatorConModifier => 'Constitution modifier';

  @override
  String get creatorHpPerLevel => 'Per-level hit points';

  @override
  String get creatorHpRoll => 'Roll hit points';

  @override
  String get creatorHpCustomHint => 'Enter total hit points';

  @override
  String get creatorHpCustomInvalid => 'Enter a total greater than zero.';

  @override
  String get creatorHpRollInvalid => 'Roll hit points before continuing.';

  @override
  String get creatorHpInvalid => 'Hit points must be greater than zero.';

  @override
  String get creatorReviewIntro =>
      'Check every choice before creating the character.';

  @override
  String get creatorNoSelection => 'Not selected';

  @override
  String get creatorFinalStats => 'Final stats';

  @override
  String get creatorHPValue => 'Hit points';

  @override
  String creatorHitDieValue(Object faces) {
    return 'Hit die d$faces';
  }

  @override
  String get creatorFeatsSummary => 'Feats & features';

  @override
  String get creatorBackgroundFeat => 'Background feat';

  @override
  String get creatorSaving => 'Creating character?';

  @override
  String get creatorSaveFailed =>
      'The character could not be saved. Nothing was created.';

  @override
  String get creatorFeatPicker => 'Choose Feat';

  @override
  String creatorSpellPickerBanner(Object count, Object label) {
    return 'Choose $count for $label';
  }

  @override
  String creatorSpellPickerUncapped(Object label) {
    return 'Choose one or more for $label';
  }

  @override
  String creatorEquipmentPickerBanner(Object label) {
    return 'Choose for $label';
  }

  @override
  String get creatorRemoveItem => 'Remove item';

  @override
  String creatorSubtitle(Object step, Object current, Object total) {
    return '$step · $current of $total';
  }

  @override
  String creatorLevelOption(Object level) {
    return 'Level $level';
  }

  @override
  String creatorLevelShort(Object level) {
    return 'Lvl $level';
  }

  @override
  String get creatorRequiredSummary => 'Required';

  @override
  String get creatorSkippedSummary => 'Skipped';

  @override
  String get creatorNoSpellsSelected => 'No spells selected';

  @override
  String get creatorNoEquipmentSelected => 'No equipment selected';

  @override
  String creatorTotalSpells(Object count) {
    return '$count spells';
  }

  @override
  String get creatorWillBeSkipped => 'This optional step will be skipped.';

  @override
  String get creatorSpellDuplicateError =>
      'Choose different spells; two editions of the same spell count only once.';

  @override
  String creatorSpellEligibleNone(Object eligible) {
    return '$eligible eligible · none selected';
  }

  @override
  String get wikiDescriptionMatches =>
      'No name matches — showing description matches';

  @override
  String get rollTrayTitle => 'Dice Roller';

  @override
  String get rollTraySubtitle => 'True rolls, saved to your history';

  @override
  String get rollContextCustom => 'Custom roll';

  @override
  String get rollContextAbilityCheck => 'Ability check';

  @override
  String get rollContextSavingThrow => 'Saving throw';

  @override
  String get rollContextSkillCheck => 'Skill check';

  @override
  String get rollContextInitiative => 'Initiative';

  @override
  String get rollContextWeaponAttack => 'Weapon attack';

  @override
  String get rollContextWeaponDamage => 'Weapon damage';

  @override
  String get rollContextSpellAttack => 'Spell attack';

  @override
  String get rollContextSpellDamage => 'Spell damage';

  @override
  String get rollPoolTitle => 'Build a dice pool';

  @override
  String get rollPoolHint =>
      'Tap dice to add them, then adjust the count and modifier.';

  @override
  String get rollReset => 'Reset';

  @override
  String get rollModifierLabel => 'Modifier';

  @override
  String get rollModeLabel => 'Roll mode';

  @override
  String get rollNormal => 'Normal';

  @override
  String get rollAdvantage => 'Advantage';

  @override
  String get rollDisadvantage => 'Disadvantage';

  @override
  String get rollModeHint =>
      'Advantage and disadvantage require exactly one d20 and apply only to d20 checks or attacks.';

  @override
  String get rollAdjustmentsTitle => 'Adjust for this roll';

  @override
  String get rollAdjustmentsHint =>
      'Temporary modifier or bonus dice such as Bless. These never change the character sheet.';

  @override
  String get rollSituationalModifier => 'Situational modifier';

  @override
  String get rollBonusDice => 'Bonus dice';

  @override
  String get rollClearAdjustments => 'Clear';

  @override
  String get rollActionAttack => 'Attack';

  @override
  String get rollActionDamage => 'Damage';

  @override
  String get rollSpellAttackAction => 'Spell attack';

  @override
  String get rollSpellDamageAction => 'Damage / healing';

  @override
  String get rollSetupTitle => 'Roll setup';

  @override
  String get rollSetupAutomatic => 'Automatic from entry data';

  @override
  String get rollSetupResetAutomatic => 'Reset to automatic';

  @override
  String get rollSetupSaved => 'Saved for this entry';

  @override
  String get rollSetupUnsaved => 'Not saved yet';

  @override
  String get rollSetupTemporary => 'Temporary (read-only source)';

  @override
  String get rollSetupSave => 'Save setup';

  @override
  String get rollWeaponOneHanded => 'One-handed';

  @override
  String get rollWeaponTwoHanded => 'Two-handed';

  @override
  String get rollSpellCastLevel => 'Cast level';

  @override
  String rollSpellSaveHint(Object saves, Object dc) {
    return '$saves save · DC $dc';
  }

  @override
  String get rollSetupAttackAbility => 'Attack ability';

  @override
  String get rollSetupDamageAbility => 'Damage ability';

  @override
  String get rollSetupNone => 'None';

  @override
  String get rollSetupProficient => 'Add proficiency bonus';

  @override
  String get rollSetupAttackBonus => 'Flat attack bonus';

  @override
  String get rollSetupDamageBonus => 'Flat damage modifier';

  @override
  String get rollSetupDamageDice => 'Damage dice';

  @override
  String get rollSetupAttackEnabled => 'This spell has an attack roll';

  @override
  String get rollSetupDamageEnabled =>
      'This spell has a damage or healing roll';

  @override
  String get rollSetupRequired =>
      'Enable a spell attack or configure damage dice before rolling.';

  @override
  String get rollSetupDamageRequired =>
      'Add damage dice in the roll setup before rolling.';

  @override
  String get rollRollButton => 'Roll dice';

  @override
  String get rollRolling => 'Rolling…';

  @override
  String get rollEmptyPool => 'Choose at least one die to roll.';

  @override
  String get rollSelectAction => 'Roll';

  @override
  String get rollStageEmptyTitle => 'Ready for the next roll';

  @override
  String get rollStageEmptyBody =>
      'Add dice above, then press Roll dice. Individual dice and the final total will appear here.';

  @override
  String get rollStageEmptyConfiguredBody =>
      'Check the options above, then press Roll dice. Your result and breakdown will appear here.';

  @override
  String get rollTotal => 'Total';

  @override
  String get rollKept => 'kept';

  @override
  String get rollDropped => 'dropped';

  @override
  String get rollCriticalHit => 'Critical hit';

  @override
  String get rollCriticalMiss => 'Critical miss';

  @override
  String get rollNatural20 => 'Natural 20';

  @override
  String get rollNatural1 => 'Natural 1';

  @override
  String get rollCriticalDamage => 'Critical damage';

  @override
  String get rollRollCriticalDamage => 'Roll critical damage';

  @override
  String get rollRepeatRoll => 'Repeat roll';

  @override
  String get rollPreviousRolls => 'Earlier rolls';

  @override
  String get rollFilterAll => 'All';

  @override
  String get rollFilterCharacter => 'This character';

  @override
  String get rollFilterSession => 'This session';

  @override
  String get rollClearHistory => 'Clear roll history';

  @override
  String get rollClearHistoryTitle => 'Clear roll history?';

  @override
  String rollClearHistoryMessage(Object count) {
    return 'Remove $count roll(s) from the active history filter? This cannot be undone.';
  }

  @override
  String get rollClearHistoryConfirm => 'Clear history';

  @override
  String get rollClearAllHistoryTitle => 'Clear all roll history?';

  @override
  String rollClearAllHistoryMessage(Object count) {
    return 'Delete all $count roll(s) for every character and session? This cannot be undone.';
  }

  @override
  String rollClearCharacterHistoryMessage(Object count) {
    return 'Delete all $count roll(s) for this character? This cannot be undone.';
  }

  @override
  String rollClearSessionHistoryMessage(Object count) {
    return 'Delete all $count roll(s) for this session? This cannot be undone.';
  }

  @override
  String get rollClearAllHistoryConfirm => 'Clear all history';

  @override
  String rollResultAnnouncement(Object context, Object total) {
    return 'Roll result: $context, total $total';
  }

  @override
  String get rollLoadOlder => 'Load older rolls';

  @override
  String get rollLoadingOlder => 'Loading older rolls...';

  @override
  String get rollHistoryEmpty => 'No rolls here yet';

  @override
  String get rollHistoryEmptyHint =>
      'Every roll you make will be saved automatically.';

  @override
  String get rollHistoryLoadFailed => 'Roll history could not be loaded.';

  @override
  String get rollNoEarlierRolls => 'No earlier rolls in this view.';

  @override
  String get rollSourceProficiency => 'Proficiency';

  @override
  String get rollSourceExpertise => 'Expertise';

  @override
  String get rollSourceJack => 'Jack of All Trades';

  @override
  String get rollSourceSituational => 'Situational';

  @override
  String get rollSourceWeaponBonus => 'Weapon bonus';

  @override
  String get rollSourceSpellAttack => 'Spell attack';

  @override
  String get rollSourceDamageBonus => 'Damage bonus';

  @override
  String get rollSourceInitiative => 'Initiative';

  @override
  String get rollSourceInitiativeBonus => 'Initiative bonus';

  @override
  String get rollSourceFoundryTotal => 'Total bonus';

  @override
  String get rollSourceSkill => 'Skill bonus';

  @override
  String get rollSourceModifier => 'Modifier';

  @override
  String get rollSourceBonus => 'Bonus';

  @override
  String get rollSourceOther => 'Other';

  @override
  String get rollBonusDiceLabel => 'Bonus dice';

  @override
  String get rollSaveFailed => 'The roll could not be saved. Please try again.';

  @override
  String get rollFailed =>
      'The roll could not be completed. Check the dice expression and try again.';

  @override
  String get rollSetupSaveFailed =>
      'The roll setup could not be saved. Please try again.';

  @override
  String get rollOpenTray => 'Dice & Roll History';

  @override
  String get rollOpenTraySubtitle => 'Roll dice and review recent results';

  @override
  String rollQuickRoll(Object name) {
    return 'Roll $name';
  }

  @override
  String get rollSpellRoll => 'Roll spell';

  @override
  String get wikiVersionPreference => 'Version preference';

  @override
  String get wikiVersionPreferenceOff => 'Off';

  @override
  String get wikiVersionPreference2014 => 'Prefer 2014';

  @override
  String get wikiVersionPreference2024 => 'Prefer 2024';

  @override
  String get wikiVersionsTitle => 'Versions';

  @override
  String get wikiVersionsHint => 'Choose the version to display';

  @override
  String get wikiCurrentVersion => 'Current';

  @override
  String get wikiSwitchVersionTooltip => 'Show other versions';

  @override
  String wikiVersionsCount(Object count) {
    return '$count versions';
  }

  @override
  String get whatsNewHistoryTitle => 'Version History';

  @override
  String get whatsNewHistorySubtitle =>
      'Release notes from every available version.';

  @override
  String get whatsNewCurrentVersion => 'Current';

  @override
  String whatsNewChangesCount(Object count) {
    return 'Changes: $count';
  }

  @override
  String get weaponDetails => 'Weapon Details';

  @override
  String get spellDetails => 'Spell Details';

  @override
  String get attackBonus => 'Attack Bonus';

  @override
  String get propertiesInputHint => 'Add custom property...';

  @override
  String get suggestedProperties => 'Suggested';

  @override
  String attunedCount(Object count) {
    return '$count attuned';
  }

  @override
  String preparedCount(Object count) {
    return '$count prepared';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterPrepared => 'Prepared';

  @override
  String get filterKnown => 'Known';

  @override
  String get markPrepared => 'Mark as Prepared';

  @override
  String get markKnown => 'Mark as Known';

  @override
  String removeProperty(Object property) {
    return 'Remove $property';
  }

  @override
  String get rollButton => 'Roll';

  @override
  String get manageSlots => 'Manage slots';

  @override
  String get noSpellSlotsYet => 'No spell slots set up yet.';

  @override
  String get expandLevel => 'Expand level';

  @override
  String get collapseLevel => 'Collapse level';

  @override
  String get units => 'Units';

  @override
  String get unitsSubtitle =>
      'Measurement units for weight, height and distance';

  @override
  String get unitImperial => 'Imperial (ft, lb)';

  @override
  String get unitMetric => 'Metric (m, kg)';

  @override
  String get weaponDamageInvalid =>
      'Use a dice formula such as 1d8 or 1d8 + 2.';

  @override
  String get weaponBonusInvalid => 'Enter a numeric attack bonus such as +5.';

  @override
  String get invalidWeight => 'Enter a valid weight.';

  @override
  String get invalidValue => 'Enter a valid value.';

  @override
  String get weaponDamageHint => 'e.g. 1d8';

  @override
  String get weaponDamageTypeHint => 'e.g. Slashing';

  @override
  String get weaponAttributeHint => 'e.g. STR';

  @override
  String reachHint(Object example) {
    return 'e.g. $example';
  }

  @override
  String get spellDurationHint => 'e.g. Instantaneous';

  @override
  String levelResetsXpWarning(Object xp) {
    return 'Changing level resets XP to the minimum for that level ($xp).';
  }

  @override
  String levelUpdatedSummary(Object level, Object xp) {
    return 'Level $level · XP $xp';
  }

  @override
  String xpChangesLevelWarning(Object oldLevel, Object newLevel) {
    return 'This XP total changes your level from $oldLevel to $newLevel.';
  }

  @override
  String xpUpdatedSummary(Object xp, Object level) {
    return 'XP updated to $xp (level $level)';
  }

  @override
  String get restComplete => 'Rest complete';

  @override
  String longRestSummary(Object hp, Object hitDice, Object trackers) {
    return 'Hit points restored to $hp. Hit dice: $hitDice. Spell slots and $trackers trackers restored.';
  }

  @override
  String shortRestSummary(Object trackers) {
    return '$trackers short-rest trackers restored.';
  }

  @override
  String get spellReachInvalid => 'Enter a range such as 60 ft, Self or Touch.';

  @override
  String creatorStandardSwapNotice(
    Object ability,
    Object value,
    Object other,
    Object otherValue,
  ) {
    return '$ability set to $value. $other now has $otherValue.';
  }

  @override
  String get creatorLevelNeedsClass =>
      'Choose a class first to set your level.';

  @override
  String creatorLevelClampWarning(Object max, Object current) {
    return 'This class supports a maximum level of $max. Your level will be lowered from $current to $max.';
  }

  @override
  String get creatorOriginNeedsSpecies => 'Choose a species.';

  @override
  String get creatorOriginNeedsClass => 'Choose a class.';

  @override
  String get creatorOriginNeedsBackground => 'Choose a background.';

  @override
  String get creatorSpeciesLegacyHint =>
      'Some 2014 source books call species \"race\".';

  @override
  String creatorClassSpellsTitle(Object className) {
    return '$className spells';
  }

  @override
  String creatorPickerLimitReached(Object count) {
    return 'You can select at most $count.';
  }

  @override
  String get creatorAbilityFieldRange => '3 to 18';

  @override
  String get wikiNameRequired => 'Please enter a name.';

  @override
  String get wikiDescriptionRequired => 'Please enter a description.';

  @override
  String get wikiSchoolRequired => 'Choose a school.';

  @override
  String get editRace => 'Edit Species';

  @override
  String get editBackground => 'Edit Background';

  @override
  String get editClass => 'Edit Class';

  @override
  String get editMonster => 'Edit Monster/NPC';

  @override
  String get wikiSpellcastingAbilityHint => 'e.g., Charisma, Intelligence';

  @override
  String get wikiSelectProficiencies => 'Select proficiencies...';

  @override
  String get wikiSelectSavingThrowsAndSkills =>
      'Select saving throws and skills...';

  @override
  String get wikiSelectAbilityIncreases => 'Select ability score increases...';

  @override
  String get wikiLevelHasSpellSlots => 'Has spell slots';

  @override
  String wikiLevelFeatureCount(Object count) {
    return '$count features';
  }

  @override
  String get cloudBackup => 'Cloud backup';

  @override
  String get cloudBackupSubtitle =>
      'Back up and restore your characters, notes and compendium';

  @override
  String get backupsTitle => 'Backups';

  @override
  String get backupsSubtitle =>
      'Snapshots on this device and in your backup folder';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupNowSubtitle => 'Create a backup and upload it when possible';

  @override
  String get restoreFromFile => 'Restore from file';

  @override
  String get syncNow => 'Sync now';

  @override
  String connectProvider(Object provider) {
    return 'Connect $provider';
  }

  @override
  String get connectProviderHint =>
      'Sign in to keep backups in your own cloud storage.';

  @override
  String connectedAs(Object account) {
    return 'Connected as $account';
  }

  @override
  String get disconnect => 'Disconnect';

  @override
  String disconnectTitle(Object provider) {
    return 'Disconnect $provider?';
  }

  @override
  String get disconnectBody =>
      'Existing cloud backups stay in your account. BonoDND will stop uploading until you connect again.';

  @override
  String get lastBackupNever => 'No backup uploaded yet';

  @override
  String lastBackupAt(Object time) {
    return 'Last uploaded $time';
  }

  @override
  String get statusSyncing => 'Syncing with cloud?';

  @override
  String statusPendingUploads(Object count) {
    return '$count waiting to upload';
  }

  @override
  String get statusAllProtected => 'All current backups are uploaded';

  @override
  String get statusWifiOnly => 'Automatic uploads wait for Wi-Fi';

  @override
  String get statusError => 'The last cloud action failed';

  @override
  String get localSnapshots => 'On this device';

  @override
  String cloudSnapshots(Object provider) {
    return 'In $provider';
  }

  @override
  String get noBackupsTitle => 'No backups yet';

  @override
  String get noBackupsBody =>
      'Create a backup now. BonoDND also creates automatic backups as you play.';

  @override
  String get backupAutomatic => 'Automatic';

  @override
  String get backupManual => 'Manual';

  @override
  String get backupSafety => 'Recovery copy';

  @override
  String backupContentsSummary(
    Object characters,
    Object compendium,
    Object media,
  ) {
    return 'Characters: $characters · Compendium: $compendium · Media: $media';
  }

  @override
  String backupNote(Object note) {
    return 'Note: $note';
  }

  @override
  String get backupNoteLabel => 'Note (optional)';

  @override
  String get backupNoteHint => 'e.g. Before level 5';

  @override
  String get backupSummaryIncludedHint =>
      'A summary of characters, compendium entries and media is added automatically.';

  @override
  String backupFromDevice(Object device) {
    return 'From $device';
  }

  @override
  String get backupFromThisDevice => 'From this device';

  @override
  String get restoreAction => 'Restore';

  @override
  String get restoreReviewTitle => 'Restore this backup?';

  @override
  String restoreReviewBody(Object device, Object time) {
    return 'This replaces all BonoDND data with the backup from $device, created $time.';
  }

  @override
  String restoreReviewBodyThisDevice(Object time) {
    return 'This replaces all BonoDND data with the backup from this device, created $time.';
  }

  @override
  String get restoreWarning =>
      'Your current data will be replaced. A recovery copy is kept on this device.';

  @override
  String get restoreConfirm => 'Replace and restore';

  @override
  String get restorePreparing => 'Checking backup?';

  @override
  String get restoreReadyTitle => 'Restore prepared';

  @override
  String get restoreReadyBody =>
      'Close and reopen BonoDND to finish restoring. Your current data stays unchanged until then.';

  @override
  String get restoreFailedTitle => 'Restore could not be prepared';

  @override
  String get invalidBackup =>
      'This file is not a valid BonoDND backup or it is damaged.';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupFailed => 'Backup could not be created';

  @override
  String get uploadFailed =>
      'Cloud upload failed. Check your connection and try again.';

  @override
  String cloudNotConfigured(Object provider) {
    return 'This build has no $provider sign-in configured.';
  }

  @override
  String cloudSignInFailed(Object provider) {
    return 'Could not connect $provider.';
  }

  @override
  String get saveCopy => 'Save a copy';

  @override
  String get deleteBackupTitle => 'Delete this backup?';

  @override
  String get deleteEverywhereTitle => 'Delete backup everywhere?';

  @override
  String get deleteEverywhere => 'Delete everywhere';

  @override
  String get deleteBackupBody => 'This removes the backup permanently.';

  @override
  String get deleteBackupLocalBody =>
      'This removes the backup from this device permanently.';

  @override
  String deleteBackupFolderBody(Object location) {
    return 'This removes the backup from $location permanently.';
  }

  @override
  String deleteBackupLocalAndFolderBody(Object location) {
    return 'This removes the backup from this device and from $location permanently.';
  }

  @override
  String deleteBackupEverywhereLocalAndFolderBody(Object location) {
    return 'This removes the backup from this device, from $location, and from other devices synced to that folder. This cannot be undone.';
  }

  @override
  String deleteBackupEverywhereFolderBody(Object location) {
    return 'This removes the backup from $location and from other devices synced to that folder. This cannot be undone.';
  }

  @override
  String get deleteBackupEverywhereCloudBody =>
      'This removes the backup from the destination and from other synced devices. This cannot be undone.';

  @override
  String get deleteBackupFailed =>
      'Could not delete the backup. Check the backup folder and try again.';

  @override
  String remoteBackupRemovedNotice(Object count) {
    return 'Deleted on another device: $count local backup copies removed.';
  }

  @override
  String get backupFileDialogTitle => 'Save BonoDND backup';

  @override
  String get cloudFolderGoogle => 'Stored in My Drive / BonoDND / Backups';

  @override
  String get cloudFolderOneDrive =>
      'Stored in OneDrive / Apps / BonoDND / Backups';

  @override
  String get wifiOnlyTitle => 'Upload only on Wi-Fi';

  @override
  String get wifiOnlySubtitle => 'Manual backups can still use mobile data';

  @override
  String get autoBackupInfo =>
      'Automatic backups are created on this device and uploaded when connected.';

  @override
  String get restoreFilePickerTitle => 'Choose a BonoDND backup';

  @override
  String get cloudNoAccount => 'Not connected';

  @override
  String get backupUploaded => 'Uploaded';

  @override
  String get backupWaitingWifi => 'Waiting for Wi-Fi';

  @override
  String get backupPending => 'Waiting to upload';

  @override
  String get restoreFailedBody =>
      'Your current data was not changed. Try again or choose another backup.';

  @override
  String get copySaved => 'Backup copy saved';

  @override
  String get copySaveFailed => 'Could not save the backup copy';

  @override
  String get backupsSyncSection => 'Backups';

  @override
  String get backupsSettingsRow => 'Backup & restore';

  @override
  String get backupsSyncSubtitle => 'Back up locally or sync with a folder';

  @override
  String get deviceNameTitle => 'Device name';

  @override
  String get deviceNameLabel => 'Device name';

  @override
  String get deviceNameHint => 'e.g. Henrik\'s Phone';

  @override
  String get deviceNameHelper =>
      'Shown on backups from this device and to other devices using the same backup folder.';

  @override
  String get autoBackupInfoLong =>
      'Automatic backups are created on this device and copied to your backup folder when one is selected.';

  @override
  String get lastSyncNever => 'No backup synced yet';

  @override
  String lastSyncAt(Object time) {
    return 'Last synced $time';
  }

  @override
  String get connectGoogleHint =>
      'Sign in to keep a copy in your own Google Drive.';

  @override
  String get wifiGoogleOnly => 'Automatic Google Drive uploads wait for Wi-Fi';

  @override
  String get syncFailedGeneric =>
      'Sync failed. Check the backup folder and try again.';

  @override
  String get statusSyncError => 'The last sync failed';

  @override
  String get folderDestination => 'Folder';

  @override
  String get chooseFolder => 'Choose folder';

  @override
  String get changeFolder => 'Change folder';

  @override
  String get chooseFolderAgain => 'Choose folder again';

  @override
  String get chooseFolderTitle => 'Choose a folder for backups';

  @override
  String get folderOptionalTitle => 'Backup folder (optional)';

  @override
  String get folderOptionalBody =>
      'Copy backups to a folder you choose. BonoDND creates or reuses BonoDND/Backups inside it and leaves other files untouched.';

  @override
  String folderStoredIn(Object label) {
    return 'BonoDND/Backups in $label';
  }

  @override
  String get folderUnavailable =>
      'The selected folder is unavailable or its permission was revoked. Choose it again.';

  @override
  String get folderPickFailed =>
      'Could not use the selected folder. Choose another folder.';

  @override
  String get folderStorageFull =>
      'There is not enough space in the selected folder. Free up space and try again.';

  @override
  String get folderConnectionFailed =>
      'Could not reach the selected folder. Check the connection or folder access and try again.';

  @override
  String get removeFolder => 'Remove folder';

  @override
  String get removeFolderTitle => 'Remove folder destination?';

  @override
  String get removeFolderBody =>
      'Files already stored in BonoDND/Backups stay in that folder. BonoDND will stop copying new backups there.';

  @override
  String get folderSelected => 'Folder selected';

  @override
  String get folderBackupsFoundTitle => 'Backups found in this folder';

  @override
  String folderBackupsFoundBody(Object count, Object device, Object time) {
    return 'Found $count backups in this folder. The newest is from $device, created $time.';
  }

  @override
  String get restoreNewestBackup => 'Restore newest';

  @override
  String get notNow => 'Not now';

  @override
  String recoveryCopiesTitle(Object count) {
    return 'Recovery copies ($count)';
  }

  @override
  String get recoveryCopiesSubtitle =>
      'Local-only copies created before a restore. The newest 3 are kept on this device and are never copied to your folder.';

  @override
  String get restoreInProgress => 'Restoring backup…';

  @override
  String get restoreCompletedSnackbar => 'Backup restored';

  @override
  String get restoreStartupFailedSnackbar =>
      'Restore failed. Your current data is unchanged.';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get openBackups => 'Open Backups';

  @override
  String get googleSignInReauth =>
      'Google rejected the sign-in because this account needs to be verified again. Sign in to the account again in Android settings, then retry.';

  @override
  String get googleSignInConfiguration =>
      'Google sign-in is not configured correctly for this build or signing certificate.';

  @override
  String get googleSignInFailed =>
      'Google sign-in failed. Check the selected account and try again.';
}
