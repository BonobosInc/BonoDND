import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @settings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settings;

  /// No description provided for @shareAppTitle.
  ///
  /// In de, this message translates to:
  /// **'BonoDND teilen'**
  String get shareAppTitle;

  /// No description provided for @shareAppSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Play-Store-Link an Freunde senden'**
  String get shareAppSubtitle;

  /// No description provided for @shareAppMessage.
  ///
  /// In de, this message translates to:
  /// **'Schau dir BonoDND an – ein D&D-Begleiter für Charaktere, Kompendium und Spielrunden: {url}'**
  String shareAppMessage(Object url);

  /// No description provided for @shareLinkCopied.
  ///
  /// In de, this message translates to:
  /// **'Link in die Zwischenablage kopiert'**
  String get shareLinkCopied;

  /// No description provided for @shareAppFailed.
  ///
  /// In de, this message translates to:
  /// **'BonoDND konnte nicht geteilt werden. Bitte versuche es erneut.'**
  String get shareAppFailed;

  /// No description provided for @rateAppTitle.
  ///
  /// In de, this message translates to:
  /// **'BonoDND bewerten'**
  String get rateAppTitle;

  /// No description provided for @rateAppSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Play-Store-Eintrag öffnen'**
  String get rateAppSubtitle;

  /// No description provided for @rateAppFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Play Store konnte nicht geöffnet werden. Bitte versuche es erneut.'**
  String get rateAppFailed;

  /// No description provided for @darkMode.
  ///
  /// In de, this message translates to:
  /// **'Dunkelmodus'**
  String get darkMode;

  /// No description provided for @language.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get language;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get close;

  /// No description provided for @bonodnd.
  ///
  /// In de, this message translates to:
  /// **'Für Bonobos, von Bonobos'**
  String get bonodnd;

  /// No description provided for @equipments.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände/Ausrüstung'**
  String get equipments;

  /// No description provided for @additem.
  ///
  /// In de, this message translates to:
  /// **'Gegenstand hinzufügen'**
  String get additem;

  /// No description provided for @edititem.
  ///
  /// In de, this message translates to:
  /// **'Gegenstand bearbeiten'**
  String get edititem;

  /// No description provided for @importitem.
  ///
  /// In de, this message translates to:
  /// **'Aus Wiki importieren'**
  String get importitem;

  /// No description provided for @item.
  ///
  /// In de, this message translates to:
  /// **'Gegenstand'**
  String get item;

  /// No description provided for @equipment.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung'**
  String get equipment;

  /// No description provided for @other.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get other;

  /// No description provided for @gold.
  ///
  /// In de, this message translates to:
  /// **'GM'**
  String get gold;

  /// No description provided for @silver.
  ///
  /// In de, this message translates to:
  /// **'SM'**
  String get silver;

  /// No description provided for @copper.
  ///
  /// In de, this message translates to:
  /// **'KM'**
  String get copper;

  /// No description provided for @platinum.
  ///
  /// In de, this message translates to:
  /// **'PM'**
  String get platinum;

  /// No description provided for @electrum.
  ///
  /// In de, this message translates to:
  /// **'EM'**
  String get electrum;

  /// No description provided for @amount.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get amount;

  /// No description provided for @abort.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get abort;

  /// No description provided for @noteLoadFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Notiz konnte nicht geladen werden'**
  String get noteLoadFailedTitle;

  /// No description provided for @noteLoadFailedMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine Notiz wurde nicht verändert. Versuche es erneut oder öffne sie schreibgeschützt, ohne zu speichern.'**
  String get noteLoadFailedMessage;

  /// No description provided for @noteLoadReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Schreibgeschützt fortsetzen'**
  String get noteLoadReadOnly;

  /// No description provided for @noteReadOnlyBanner.
  ///
  /// In de, this message translates to:
  /// **'Schreibgeschützt — Änderungen werden nicht gespeichert.'**
  String get noteReadOnlyBanner;

  /// No description provided for @noteUnsavedChangesMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine letzten Änderungen konnten nicht gespeichert werden. Wenn du jetzt gehst, gehen sie verloren.'**
  String get noteUnsavedChangesMessage;

  /// No description provided for @discardChangesTitle.
  ///
  /// In de, this message translates to:
  /// **'?nderungen verwerfen?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine nicht gespeicherten ?nderungen gehen verloren.'**
  String get discardChangesMessage;

  /// No description provided for @discard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get keepEditing;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @nodescription.
  ///
  /// In de, this message translates to:
  /// **'Keine Beschreibung vorhanden'**
  String get nodescription;

  /// No description provided for @description.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get description;

  /// No description provided for @name.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @confirmdelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen bestätigen'**
  String get confirmdelete;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// Confirmation message for deleting an item.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du \"{itemName}\" löschen möchtest?'**
  String confirmItemDelete(Object itemName);

  /// No description provided for @type.
  ///
  /// In de, this message translates to:
  /// **'Typ'**
  String get type;

  /// No description provided for @itemdetails.
  ///
  /// In de, this message translates to:
  /// **'Gegenstandsdetails'**
  String get itemdetails;

  /// No description provided for @allitems.
  ///
  /// In de, this message translates to:
  /// **'Alle Gegenstände'**
  String get allitems;

  /// No description provided for @items.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände'**
  String get items;

  /// No description provided for @sortbytype.
  ///
  /// In de, this message translates to:
  /// **'Nach Typ sortieren'**
  String get sortbytype;

  /// No description provided for @edit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeite'**
  String get edit;

  /// No description provided for @itemTypeCurrency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get itemTypeCurrency;

  /// No description provided for @itemTypeAmmunition.
  ///
  /// In de, this message translates to:
  /// **'Munition'**
  String get itemTypeAmmunition;

  /// No description provided for @itemTypeLightArmor.
  ///
  /// In de, this message translates to:
  /// **'Leichte Rüstung'**
  String get itemTypeLightArmor;

  /// No description provided for @itemTypeMediumArmor.
  ///
  /// In de, this message translates to:
  /// **'Mittlere Rüstung'**
  String get itemTypeMediumArmor;

  /// No description provided for @itemTypeHeavyArmor.
  ///
  /// In de, this message translates to:
  /// **'Schwere Rüstung'**
  String get itemTypeHeavyArmor;

  /// No description provided for @itemTypeMeleeWeapon.
  ///
  /// In de, this message translates to:
  /// **'Nahkampfwaffe'**
  String get itemTypeMeleeWeapon;

  /// No description provided for @itemTypePotion.
  ///
  /// In de, this message translates to:
  /// **'Trank'**
  String get itemTypePotion;

  /// No description provided for @itemTypeRangedWeapon.
  ///
  /// In de, this message translates to:
  /// **'Fernkampfwaffe'**
  String get itemTypeRangedWeapon;

  /// No description provided for @itemTypeRod.
  ///
  /// In de, this message translates to:
  /// **'Stab'**
  String get itemTypeRod;

  /// No description provided for @itemTypeRing.
  ///
  /// In de, this message translates to:
  /// **'Ring'**
  String get itemTypeRing;

  /// No description provided for @itemTypeScroll.
  ///
  /// In de, this message translates to:
  /// **'Schriftrolle'**
  String get itemTypeScroll;

  /// No description provided for @itemTypeShield.
  ///
  /// In de, this message translates to:
  /// **'Schild'**
  String get itemTypeShield;

  /// No description provided for @itemTypeWondrousItem.
  ///
  /// In de, this message translates to:
  /// **'Wundersamer Gegenstand'**
  String get itemTypeWondrousItem;

  /// No description provided for @itemTypeAdventuringGear.
  ///
  /// In de, this message translates to:
  /// **'Abenteuerausrüstung'**
  String get itemTypeAdventuringGear;

  /// No description provided for @itemTypeTools.
  ///
  /// In de, this message translates to:
  /// **'Werkzeuge'**
  String get itemTypeTools;

  /// No description provided for @itemTypeArtisanFocus.
  ///
  /// In de, this message translates to:
  /// **'Handwerkerfokus'**
  String get itemTypeArtisanFocus;

  /// No description provided for @itemTypeTradeGoods.
  ///
  /// In de, this message translates to:
  /// **'Handelswaren'**
  String get itemTypeTradeGoods;

  /// No description provided for @manageItemTypes.
  ///
  /// In de, this message translates to:
  /// **'Gegenstands-Typen verwalten'**
  String get manageItemTypes;

  /// No description provided for @newTypeName.
  ///
  /// In de, this message translates to:
  /// **'Neuer Typname'**
  String get newTypeName;

  /// No description provided for @defaultType.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get defaultType;

  /// No description provided for @customType.
  ///
  /// In de, this message translates to:
  /// **'Benutzerdefiniert'**
  String get customType;

  /// No description provided for @addType.
  ///
  /// In de, this message translates to:
  /// **'Typ hinzufügen'**
  String get addType;

  /// No description provided for @deleteType.
  ///
  /// In de, this message translates to:
  /// **'Typ löschen'**
  String get deleteType;

  /// No description provided for @unknownchar.
  ///
  /// In de, this message translates to:
  /// **'Unbekannter Charakter'**
  String get unknownchar;

  /// No description provided for @createnewchar.
  ///
  /// In de, this message translates to:
  /// **'Neuen Charakter erstellen'**
  String get createnewchar;

  /// No description provided for @importchar.
  ///
  /// In de, this message translates to:
  /// **'Charakter aus Datei importieren'**
  String get importchar;

  /// No description provided for @newchar.
  ///
  /// In de, this message translates to:
  /// **'Neuer Charakter'**
  String get newchar;

  /// No description provided for @entercharactername.
  ///
  /// In de, this message translates to:
  /// **'Charakternamen eingeben'**
  String get entercharactername;

  /// No description provided for @changeName.
  ///
  /// In de, this message translates to:
  /// **'Charakter umbenennen'**
  String get changeName;

  /// No description provided for @enternewname.
  ///
  /// In de, this message translates to:
  /// **'Neuen Charakternamen eingeben'**
  String get enternewname;

  /// No description provided for @deletechar.
  ///
  /// In de, this message translates to:
  /// **'Charakter löschen'**
  String get deletechar;

  /// Confirmation message for deleting a character.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du den Charakter \"{profileName}\" löschen möchtest?'**
  String deletecharconfirm(Object profileName);

  /// No description provided for @rename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get rename;

  /// No description provided for @saveto.
  ///
  /// In de, this message translates to:
  /// **'Speichern unter'**
  String get saveto;

  /// Error message shown when a character name already exists.
  ///
  /// In de, this message translates to:
  /// **'Der Charakter \"{profileName}\" existiert bereits. Bitte wähle einen anderen Namen.'**
  String characterExists(Object profileName);

  /// No description provided for @create.
  ///
  /// In de, this message translates to:
  /// **'Erstellen'**
  String get create;

  /// No description provided for @level.
  ///
  /// In de, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @xp.
  ///
  /// In de, this message translates to:
  /// **'XP'**
  String get xp;

  /// No description provided for @enterxpamount.
  ///
  /// In de, this message translates to:
  /// **'Gib die Anzahl deiner XP ein'**
  String get enterxpamount;

  /// No description provided for @longrest.
  ///
  /// In de, this message translates to:
  /// **'Lange Rast'**
  String get longrest;

  /// No description provided for @shortrest.
  ///
  /// In de, this message translates to:
  /// **'Kurze Rast'**
  String get shortrest;

  /// No description provided for @never.
  ///
  /// In de, this message translates to:
  /// **'Niemals'**
  String get never;

  /// No description provided for @longrestconfirm.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du eine lange Rast machen möchtest?'**
  String get longrestconfirm;

  /// No description provided for @shortrestconfirm.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du eine kurze Rast machen möchtest?'**
  String get shortrestconfirm;

  /// No description provided for @yes.
  ///
  /// In de, this message translates to:
  /// **'Ja'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get no;

  /// No description provided for @addimage.
  ///
  /// In de, this message translates to:
  /// **'Bild hinzufügen'**
  String get addimage;

  /// No description provided for @deleteimage.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get deleteimage;

  /// No description provided for @deleteimageconfirm.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du das Bild entfernen möchtest?'**
  String get deleteimageconfirm;

  /// No description provided for @spells.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get spells;

  /// No description provided for @weapons.
  ///
  /// In de, this message translates to:
  /// **'Waffen'**
  String get weapons;

  /// No description provided for @notes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get notes;

  /// No description provided for @featsAndDetails.
  ///
  /// In de, this message translates to:
  /// **'Merkmale & Details'**
  String get featsAndDetails;

  /// No description provided for @wiki.
  ///
  /// In de, this message translates to:
  /// **'Wiki'**
  String get wiki;

  /// No description provided for @newFeat.
  ///
  /// In de, this message translates to:
  /// **'neues Merkmal'**
  String get newFeat;

  /// No description provided for @importfeatfromwiki.
  ///
  /// In de, this message translates to:
  /// **'Merkmal aus Wiki importieren'**
  String get importfeatfromwiki;

  /// No description provided for @editFeat.
  ///
  /// In de, this message translates to:
  /// **'Merkmal bearbeiten'**
  String get editFeat;

  /// No description provided for @deleteFeat.
  ///
  /// In de, this message translates to:
  /// **'Merkmal löschen'**
  String get deleteFeat;

  /// No description provided for @feats.
  ///
  /// In de, this message translates to:
  /// **'Merkmale'**
  String get feats;

  /// No description provided for @feat.
  ///
  /// In de, this message translates to:
  /// **'Merkmal'**
  String get feat;

  /// No description provided for @classKey.
  ///
  /// In de, this message translates to:
  /// **'Klasse'**
  String get classKey;

  /// No description provided for @classesKey.
  ///
  /// In de, this message translates to:
  /// **'Klassen'**
  String get classesKey;

  /// No description provided for @race.
  ///
  /// In de, this message translates to:
  /// **'Spezies'**
  String get race;

  /// No description provided for @races.
  ///
  /// In de, this message translates to:
  /// **'Spezies'**
  String get races;

  /// No description provided for @background.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund'**
  String get background;

  /// No description provided for @backgrounds.
  ///
  /// In de, this message translates to:
  /// **'Hintergründe'**
  String get backgrounds;

  /// No description provided for @abilities.
  ///
  /// In de, this message translates to:
  /// **'Fähigkeiten'**
  String get abilities;

  /// No description provided for @ability.
  ///
  /// In de, this message translates to:
  /// **'Fähigkeit'**
  String get ability;

  /// No description provided for @talents.
  ///
  /// In de, this message translates to:
  /// **'Merkmale'**
  String get talents;

  /// No description provided for @monster.
  ///
  /// In de, this message translates to:
  /// **'Monster'**
  String get monster;

  /// No description provided for @monsters.
  ///
  /// In de, this message translates to:
  /// **'Monster'**
  String get monsters;

  /// No description provided for @folk.
  ///
  /// In de, this message translates to:
  /// **'Volk'**
  String get folk;

  /// No description provided for @origin.
  ///
  /// In de, this message translates to:
  /// **'Herkunft'**
  String get origin;

  /// No description provided for @age.
  ///
  /// In de, this message translates to:
  /// **'Alter'**
  String get age;

  /// No description provided for @sex.
  ///
  /// In de, this message translates to:
  /// **'Geschlecht'**
  String get sex;

  /// No description provided for @height.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get height;

  /// No description provided for @weight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get weight;

  /// No description provided for @eyecolor.
  ///
  /// In de, this message translates to:
  /// **'Augenfarbe'**
  String get eyecolor;

  /// No description provided for @haircolor.
  ///
  /// In de, this message translates to:
  /// **'Haarfarbe'**
  String get haircolor;

  /// No description provided for @skincolor.
  ///
  /// In de, this message translates to:
  /// **'Hautfarbe'**
  String get skincolor;

  /// No description provided for @faith.
  ///
  /// In de, this message translates to:
  /// **'Glaube/Gottheit'**
  String get faith;

  /// No description provided for @sizecat.
  ///
  /// In de, this message translates to:
  /// **'Größenkategorie'**
  String get sizecat;

  /// No description provided for @size.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get size;

  /// No description provided for @alignment.
  ///
  /// In de, this message translates to:
  /// **'Gesinnung'**
  String get alignment;

  /// No description provided for @look.
  ///
  /// In de, this message translates to:
  /// **'Aussehen'**
  String get look;

  /// No description provided for @personalitytraits.
  ///
  /// In de, this message translates to:
  /// **'Persönlichkeitsmerkmale'**
  String get personalitytraits;

  /// No description provided for @ideals.
  ///
  /// In de, this message translates to:
  /// **'Ideale'**
  String get ideals;

  /// No description provided for @bonds.
  ///
  /// In de, this message translates to:
  /// **'Bindungen'**
  String get bonds;

  /// No description provided for @flaws.
  ///
  /// In de, this message translates to:
  /// **'Makel'**
  String get flaws;

  /// No description provided for @backstory.
  ///
  /// In de, this message translates to:
  /// **'Hintergrundgeschichte'**
  String get backstory;

  /// No description provided for @otherNotes.
  ///
  /// In de, this message translates to:
  /// **'Sonstige Notizen'**
  String get otherNotes;

  /// No description provided for @armors.
  ///
  /// In de, this message translates to:
  /// **'Rüstungen'**
  String get armors;

  /// No description provided for @tools.
  ///
  /// In de, this message translates to:
  /// **'Werkzeuge'**
  String get tools;

  /// No description provided for @languages.
  ///
  /// In de, this message translates to:
  /// **'Sprachen'**
  String get languages;

  /// No description provided for @cleardatabase.
  ///
  /// In de, this message translates to:
  /// **'Datenbank leeren'**
  String get cleardatabase;

  /// No description provided for @cleardatabaseconfirm.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du die Datenbank leeren möchtest? Alle Charaktere und Einstellungen gehen verloren.'**
  String get cleardatabaseconfirm;

  /// No description provided for @clearDatabaseConfirmCount.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Charakter(e) inklusive Notizen, Medien, Gegenstände und Zauber löschen? Dies kann nicht rückgängig gemacht werden. Das Kompendium bleibt erhalten.'**
  String clearDatabaseConfirmCount(Object count);

  /// No description provided for @exportgood.
  ///
  /// In de, this message translates to:
  /// **'Export erfolgreich'**
  String get exportgood;

  /// No description provided for @exportbad.
  ///
  /// In de, this message translates to:
  /// **'Export fehlgeschlagen'**
  String get exportbad;

  /// No description provided for @nosavelocation.
  ///
  /// In de, this message translates to:
  /// **'Keine Speicherorte ausgewählt'**
  String get nosavelocation;

  /// No description provided for @exportedto.
  ///
  /// In de, this message translates to:
  /// **'Exportiert nach'**
  String get exportedto;

  /// No description provided for @exportformat.
  ///
  /// In de, this message translates to:
  /// **'Exportformat'**
  String get exportformat;

  /// No description provided for @noexportfilefound.
  ///
  /// In de, this message translates to:
  /// **'Keine XML-Datei wurde zum Exportieren geladen.'**
  String get noexportfilefound;

  /// No description provided for @onlyxmlallowed.
  ///
  /// In de, this message translates to:
  /// **'Nur XML-Dateien sind erlaubt'**
  String get onlyxmlallowed;

  /// No description provided for @importgood.
  ///
  /// In de, this message translates to:
  /// **'Import erfolgreich'**
  String get importgood;

  /// No description provided for @importbad.
  ///
  /// In de, this message translates to:
  /// **'Import fehlgeschlagen'**
  String get importbad;

  /// No description provided for @noimportfiles.
  ///
  /// In de, this message translates to:
  /// **'Keine Datei zum importieren ausgewählt.'**
  String get noimportfiles;

  /// No description provided for @export.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get export;

  /// No description provided for @nocharfound.
  ///
  /// In de, this message translates to:
  /// **'Kein Charakter vorhanden.'**
  String get nocharfound;

  /// No description provided for @knownSpell.
  ///
  /// In de, this message translates to:
  /// **'bekannter Zauber'**
  String get knownSpell;

  /// No description provided for @preparedSpell.
  ///
  /// In de, this message translates to:
  /// **'vorbereiteter Zauber'**
  String get preparedSpell;

  /// No description provided for @unknown.
  ///
  /// In de, this message translates to:
  /// **'nicht bekannt'**
  String get unknown;

  /// No description provided for @editspells.
  ///
  /// In de, this message translates to:
  /// **'Zauber bearbeiten'**
  String get editspells;

  /// No description provided for @editSpell.
  ///
  /// In de, this message translates to:
  /// **'Zauber bearbeiten'**
  String get editSpell;

  /// No description provided for @deleteSpell.
  ///
  /// In de, this message translates to:
  /// **'Zauber löschen'**
  String get deleteSpell;

  /// No description provided for @addSpell.
  ///
  /// In de, this message translates to:
  /// **'Zauber hinzufügen'**
  String get addSpell;

  /// No description provided for @cantrip.
  ///
  /// In de, this message translates to:
  /// **'Zaubertrick'**
  String get cantrip;

  /// No description provided for @reach.
  ///
  /// In de, this message translates to:
  /// **'Reichweite'**
  String get reach;

  /// No description provided for @duration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get duration;

  /// No description provided for @spellname.
  ///
  /// In de, this message translates to:
  /// **'Zaubername'**
  String get spellname;

  /// No description provided for @status.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @spell.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get spell;

  /// No description provided for @spellattack.
  ///
  /// In de, this message translates to:
  /// **'Zauberangriff'**
  String get spellattack;

  /// No description provided for @spelldc.
  ///
  /// In de, this message translates to:
  /// **'Zauber-SG'**
  String get spelldc;

  /// No description provided for @spellclass.
  ///
  /// In de, this message translates to:
  /// **'Zauberklasse'**
  String get spellclass;

  /// No description provided for @spellcastingability.
  ///
  /// In de, this message translates to:
  /// **'Zauberattribut'**
  String get spellcastingability;

  /// No description provided for @spellslotsforlevel.
  ///
  /// In de, this message translates to:
  /// **'Zauberplätze für Stufe'**
  String get spellslotsforlevel;

  /// No description provided for @total.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get total;

  /// No description provided for @current.
  ///
  /// In de, this message translates to:
  /// **'Aktuell'**
  String get current;

  /// No description provided for @addweapon.
  ///
  /// In de, this message translates to:
  /// **'Waffe hinzufügen'**
  String get addweapon;

  /// No description provided for @editweapon.
  ///
  /// In de, this message translates to:
  /// **'Waffe bearbeiten'**
  String get editweapon;

  /// No description provided for @weapon.
  ///
  /// In de, this message translates to:
  /// **'Waffe'**
  String get weapon;

  /// No description provided for @damagetype.
  ///
  /// In de, this message translates to:
  /// **'Schadenstyp'**
  String get damagetype;

  /// No description provided for @damage.
  ///
  /// In de, this message translates to:
  /// **'Schaden'**
  String get damage;

  /// No description provided for @bonus.
  ///
  /// In de, this message translates to:
  /// **'Bonus'**
  String get bonus;

  /// No description provided for @attribute.
  ///
  /// In de, this message translates to:
  /// **'Attribut'**
  String get attribute;

  /// No description provided for @search.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get search;

  /// No description provided for @importwiki.
  ///
  /// In de, this message translates to:
  /// **'Wiki importieren'**
  String get importwiki;

  /// No description provided for @exportwiki.
  ///
  /// In de, this message translates to:
  /// **'Wiki exportieren'**
  String get exportwiki;

  /// No description provided for @deletewiki.
  ///
  /// In de, this message translates to:
  /// **'Wiki löschen'**
  String get deletewiki;

  /// No description provided for @wikiDeleteConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Alle Kompendium-Einträge inklusive eigener Einträge werden gelöscht. Vorher wird automatisch eine Sicherung erstellt.'**
  String get wikiDeleteConfirmMessage;

  /// No description provided for @noresultfound.
  ///
  /// In de, this message translates to:
  /// **'Keine Ergebnisse gefunden'**
  String get noresultfound;

  /// No description provided for @allspells.
  ///
  /// In de, this message translates to:
  /// **'Alle Zauber'**
  String get allspells;

  /// No description provided for @allmonster.
  ///
  /// In de, this message translates to:
  /// **'Alle Monster'**
  String get allmonster;

  /// No description provided for @hitdice.
  ///
  /// In de, this message translates to:
  /// **'Trefferwürfel'**
  String get hitdice;

  /// No description provided for @currenthitdice.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle Trefferwürfel'**
  String get currenthitdice;

  /// No description provided for @maxhitdice.
  ///
  /// In de, this message translates to:
  /// **'Maximale Trefferwürfel'**
  String get maxhitdice;

  /// No description provided for @healfactor.
  ///
  /// In de, this message translates to:
  /// **'Heilfaktor'**
  String get healfactor;

  /// No description provided for @numskills.
  ///
  /// In de, this message translates to:
  /// **'Anzahl Skills'**
  String get numskills;

  /// No description provided for @spellslots.
  ///
  /// In de, this message translates to:
  /// **'Zauberplätze'**
  String get spellslots;

  /// No description provided for @sortbycr.
  ///
  /// In de, this message translates to:
  /// **'Nach CR sortieren'**
  String get sortbycr;

  /// No description provided for @sortbyname.
  ///
  /// In de, this message translates to:
  /// **'Nach Name sortieren'**
  String get sortbyname;

  /// No description provided for @filterandsort.
  ///
  /// In de, this message translates to:
  /// **'Filtern und Sortieren'**
  String get filterandsort;

  /// No description provided for @importselectedcompanion.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählten Begleiter importieren'**
  String get importselectedcompanion;

  /// No description provided for @createnewcompanion.
  ///
  /// In de, this message translates to:
  /// **'Neuen Begleiter erstellen'**
  String get createnewcompanion;

  /// No description provided for @editcompanion.
  ///
  /// In de, this message translates to:
  /// **'Begleiter bearbeiten'**
  String get editcompanion;

  /// No description provided for @addcompanion.
  ///
  /// In de, this message translates to:
  /// **'Begleiter hinzufügen'**
  String get addcompanion;

  /// Add Companion
  ///
  /// In de, this message translates to:
  /// **'Möchtest du \"{creatureName}\" hinzufügen?'**
  String addcompanionConfirmation(Object creatureName);

  /// No description provided for @deletecompanion.
  ///
  /// In de, this message translates to:
  /// **'Begleiter löschen'**
  String get deletecompanion;

  /// No description provided for @companion.
  ///
  /// In de, this message translates to:
  /// **'Begleiter'**
  String get companion;

  /// No description provided for @ac.
  ///
  /// In de, this message translates to:
  /// **'Rüstungsklasse'**
  String get ac;

  /// No description provided for @hp.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte'**
  String get hp;

  /// No description provided for @movement.
  ///
  /// In de, this message translates to:
  /// **'Bewegungsrate'**
  String get movement;

  /// No description provided for @cr.
  ///
  /// In de, this message translates to:
  /// **'Herausforderungsgrad'**
  String get cr;

  /// No description provided for @strength.
  ///
  /// In de, this message translates to:
  /// **'Stärke'**
  String get strength;

  /// No description provided for @dexterity.
  ///
  /// In de, this message translates to:
  /// **'Geschicklichkeit'**
  String get dexterity;

  /// No description provided for @constitution.
  ///
  /// In de, this message translates to:
  /// **'Konstitution'**
  String get constitution;

  /// No description provided for @intelligence.
  ///
  /// In de, this message translates to:
  /// **'Intelligenz'**
  String get intelligence;

  /// No description provided for @wisdom.
  ///
  /// In de, this message translates to:
  /// **'Weisheit'**
  String get wisdom;

  /// No description provided for @charisma.
  ///
  /// In de, this message translates to:
  /// **'Charisma'**
  String get charisma;

  /// No description provided for @strengthShort.
  ///
  /// In de, this message translates to:
  /// **'STÄ'**
  String get strengthShort;

  /// No description provided for @dexterityShort.
  ///
  /// In de, this message translates to:
  /// **'GES'**
  String get dexterityShort;

  /// No description provided for @constitutionShort.
  ///
  /// In de, this message translates to:
  /// **'KON'**
  String get constitutionShort;

  /// No description provided for @intelligenceShort.
  ///
  /// In de, this message translates to:
  /// **'INT'**
  String get intelligenceShort;

  /// No description provided for @wisdomShort.
  ///
  /// In de, this message translates to:
  /// **'WEI'**
  String get wisdomShort;

  /// No description provided for @charismaShort.
  ///
  /// In de, this message translates to:
  /// **'CHA'**
  String get charismaShort;

  /// No description provided for @initiative.
  ///
  /// In de, this message translates to:
  /// **'Initiative'**
  String get initiative;

  /// No description provided for @proficiencyBonus.
  ///
  /// In de, this message translates to:
  /// **'ÜbungsBonus'**
  String get proficiencyBonus;

  /// No description provided for @savingThrows.
  ///
  /// In de, this message translates to:
  /// **'Rettungswürfe'**
  String get savingThrows;

  /// No description provided for @savingThrow.
  ///
  /// In de, this message translates to:
  /// **'Rettungswurf'**
  String get savingThrow;

  /// No description provided for @savingThrowfor.
  ///
  /// In de, this message translates to:
  /// **'Rettungswurf für'**
  String get savingThrowfor;

  /// No description provided for @skills.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten'**
  String get skills;

  /// No description provided for @skill.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeit'**
  String get skill;

  /// No description provided for @editskillfor.
  ///
  /// In de, this message translates to:
  /// **'Bearbeite Fertigkeit für'**
  String get editskillfor;

  /// No description provided for @resistances.
  ///
  /// In de, this message translates to:
  /// **'Resistenzen'**
  String get resistances;

  /// No description provided for @vulnerabilities.
  ///
  /// In de, this message translates to:
  /// **'Verwundbarkeiten'**
  String get vulnerabilities;

  /// No description provided for @immunities.
  ///
  /// In de, this message translates to:
  /// **'Immunitäten'**
  String get immunities;

  /// No description provided for @conditionImmunities.
  ///
  /// In de, this message translates to:
  /// **'Zustandsimmunitäten'**
  String get conditionImmunities;

  /// No description provided for @senses.
  ///
  /// In de, this message translates to:
  /// **'Sinneswahrnehmungen'**
  String get senses;

  /// No description provided for @passivePerception.
  ///
  /// In de, this message translates to:
  /// **'Passive Wahrnehmung'**
  String get passivePerception;

  /// No description provided for @addtraits.
  ///
  /// In de, this message translates to:
  /// **'Merkmale hinzufügen'**
  String get addtraits;

  /// No description provided for @action.
  ///
  /// In de, this message translates to:
  /// **'Aktion'**
  String get action;

  /// No description provided for @actions.
  ///
  /// In de, this message translates to:
  /// **'Aktionen'**
  String get actions;

  /// No description provided for @addaction.
  ///
  /// In de, this message translates to:
  /// **'Aktion hinzufügen'**
  String get addaction;

  /// No description provided for @legendaryaction.
  ///
  /// In de, this message translates to:
  /// **'Legendäre Aktion'**
  String get legendaryaction;

  /// No description provided for @legendaryActions.
  ///
  /// In de, this message translates to:
  /// **'Legendäre Aktionen'**
  String get legendaryActions;

  /// No description provided for @addlegendaryaction.
  ///
  /// In de, this message translates to:
  /// **'Legendäre Aktion hinzufügen'**
  String get addlegendaryaction;

  /// No description provided for @editlegendaryaction.
  ///
  /// In de, this message translates to:
  /// **'Legendäre Aktion bearbeiten'**
  String get editlegendaryaction;

  /// No description provided for @editattack.
  ///
  /// In de, this message translates to:
  /// **'Angriff bearbeiten'**
  String get editattack;

  /// No description provided for @attack.
  ///
  /// In de, this message translates to:
  /// **'Angriff'**
  String get attack;

  /// No description provided for @attackvalue.
  ///
  /// In de, this message translates to:
  /// **'Angriffswert'**
  String get attackvalue;

  /// No description provided for @requirement.
  ///
  /// In de, this message translates to:
  /// **'Voraussetzung'**
  String get requirement;

  /// No description provided for @modifier.
  ///
  /// In de, this message translates to:
  /// **'Modifikator'**
  String get modifier;

  /// No description provided for @abilityscoreincrease.
  ///
  /// In de, this message translates to:
  /// **'Fähigkeitspunktsteigerung'**
  String get abilityscoreincrease;

  /// Add Trait
  ///
  /// In de, this message translates to:
  /// **'Merkmal \"{traitName}\" erfolgreich hinzugefügt'**
  String addTraitDialog(Object traitName);

  /// No description provided for @schoolTransmutation.
  ///
  /// In de, this message translates to:
  /// **'Verwandlungszauber'**
  String get schoolTransmutation;

  /// No description provided for @schoolDivination.
  ///
  /// In de, this message translates to:
  /// **'Weissagung'**
  String get schoolDivination;

  /// No description provided for @schoolEvocation.
  ///
  /// In de, this message translates to:
  /// **'Hervorrufungszauber'**
  String get schoolEvocation;

  /// No description provided for @schoolEnchantment.
  ///
  /// In de, this message translates to:
  /// **'Verzauberungen'**
  String get schoolEnchantment;

  /// No description provided for @schoolConjuration.
  ///
  /// In de, this message translates to:
  /// **'Beschwörung'**
  String get schoolConjuration;

  /// No description provided for @schoolAbjuration.
  ///
  /// In de, this message translates to:
  /// **'Bannmagie'**
  String get schoolAbjuration;

  /// No description provided for @schoolIllusion.
  ///
  /// In de, this message translates to:
  /// **'Illusion'**
  String get schoolIllusion;

  /// No description provided for @schoolNecromancy.
  ///
  /// In de, this message translates to:
  /// **'Nekromantiezauber'**
  String get schoolNecromancy;

  /// No description provided for @schoolNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Schule'**
  String get schoolNone;

  /// No description provided for @school.
  ///
  /// In de, this message translates to:
  /// **'Schule'**
  String get school;

  /// No description provided for @castingtime.
  ///
  /// In de, this message translates to:
  /// **'Zauberzeit'**
  String get castingtime;

  /// No description provided for @range.
  ///
  /// In de, this message translates to:
  /// **'Reichweite'**
  String get range;

  /// No description provided for @components.
  ///
  /// In de, this message translates to:
  /// **'Komponenten'**
  String get components;

  /// No description provided for @ritual.
  ///
  /// In de, this message translates to:
  /// **'Ritual'**
  String get ritual;

  /// No description provided for @chooseclass.
  ///
  /// In de, this message translates to:
  /// **'Klasse auswählen'**
  String get chooseclass;

  /// No description provided for @conditionBlind.
  ///
  /// In de, this message translates to:
  /// **'Blind'**
  String get conditionBlind;

  /// No description provided for @conditionRestrained.
  ///
  /// In de, this message translates to:
  /// **'Festgesetzt'**
  String get conditionRestrained;

  /// No description provided for @conditionStunned.
  ///
  /// In de, this message translates to:
  /// **'Betäubt'**
  String get conditionStunned;

  /// No description provided for @conditionParalyzed.
  ///
  /// In de, this message translates to:
  /// **'Gelähmt'**
  String get conditionParalyzed;

  /// No description provided for @conditionExhaustion.
  ///
  /// In de, this message translates to:
  /// **'Erschöpfung'**
  String get conditionExhaustion;

  /// No description provided for @conditionPoisoned.
  ///
  /// In de, this message translates to:
  /// **'Vergiftet'**
  String get conditionPoisoned;

  /// No description provided for @conditionFrightened.
  ///
  /// In de, this message translates to:
  /// **'Verängstigt'**
  String get conditionFrightened;

  /// No description provided for @conditionGrappled.
  ///
  /// In de, this message translates to:
  /// **'Gepackt'**
  String get conditionGrappled;

  /// No description provided for @conditionPetrified.
  ///
  /// In de, this message translates to:
  /// **'Versteinert'**
  String get conditionPetrified;

  /// No description provided for @conditionCharmed.
  ///
  /// In de, this message translates to:
  /// **'Bezaubert'**
  String get conditionCharmed;

  /// No description provided for @conditionDeafened.
  ///
  /// In de, this message translates to:
  /// **'Taub'**
  String get conditionDeafened;

  /// No description provided for @conditionUnconscious.
  ///
  /// In de, this message translates to:
  /// **'Bewusstlos'**
  String get conditionUnconscious;

  /// No description provided for @conditionProne.
  ///
  /// In de, this message translates to:
  /// **'Liegend'**
  String get conditionProne;

  /// No description provided for @conditionIncapacitated.
  ///
  /// In de, this message translates to:
  /// **'Kampfunfähig'**
  String get conditionIncapacitated;

  /// No description provided for @conditionInvisible.
  ///
  /// In de, this message translates to:
  /// **'Unsichtbar'**
  String get conditionInvisible;

  /// No description provided for @conditionSilenced.
  ///
  /// In de, this message translates to:
  /// **'Stumm'**
  String get conditionSilenced;

  /// No description provided for @conditionSleep.
  ///
  /// In de, this message translates to:
  /// **'Schlafend'**
  String get conditionSleep;

  /// No description provided for @value.
  ///
  /// In de, this message translates to:
  /// **'Wert'**
  String get value;

  /// No description provided for @hpfor.
  ///
  /// In de, this message translates to:
  /// **'HP für'**
  String get hpfor;

  /// No description provided for @currenthp.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle HP'**
  String get currenthp;

  /// No description provided for @maxhp.
  ///
  /// In de, this message translates to:
  /// **'Maximale HP'**
  String get maxhp;

  /// No description provided for @temphp.
  ///
  /// In de, this message translates to:
  /// **'Temporäre HP'**
  String get temphp;

  /// No description provided for @addtracker.
  ///
  /// In de, this message translates to:
  /// **'Neuen Tracker erstellen'**
  String get addtracker;

  /// No description provided for @edittracker.
  ///
  /// In de, this message translates to:
  /// **'Tracker bearbeiten'**
  String get edittracker;

  /// No description provided for @tracker.
  ///
  /// In de, this message translates to:
  /// **'Tracker'**
  String get tracker;

  /// No description provided for @trackers.
  ///
  /// In de, this message translates to:
  /// **'Trackers'**
  String get trackers;

  /// No description provided for @deletetracker.
  ///
  /// In de, this message translates to:
  /// **'Tracker löschen'**
  String get deletetracker;

  /// No description provided for @reset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get reset;

  /// No description provided for @maximumvalue.
  ///
  /// In de, this message translates to:
  /// **'Maximaler Wert'**
  String get maximumvalue;

  /// No description provided for @currentvalue.
  ///
  /// In de, this message translates to:
  /// **'Aktueller Wert'**
  String get currentvalue;

  /// No description provided for @entertrackername.
  ///
  /// In de, this message translates to:
  /// **'Trackername eingeben'**
  String get entertrackername;

  /// No description provided for @trackername.
  ///
  /// In de, this message translates to:
  /// **'Trackername'**
  String get trackername;

  /// No description provided for @increaseTrackerValue.
  ///
  /// In de, this message translates to:
  /// **'Wert erhöhen'**
  String get increaseTrackerValue;

  /// No description provided for @decreaseTrackerValue.
  ///
  /// In de, this message translates to:
  /// **'Wert verringern'**
  String get decreaseTrackerValue;

  /// No description provided for @trackerValueAtMaximum.
  ///
  /// In de, this message translates to:
  /// **'Maximum erreicht'**
  String get trackerValueAtMaximum;

  /// No description provided for @trackerValueExceedsMaximum.
  ///
  /// In de, this message translates to:
  /// **'Aktueller Wert übersteigt das Maximum'**
  String get trackerValueExceedsMaximum;

  /// No description provided for @resetsOnLongRest.
  ///
  /// In de, this message translates to:
  /// **'Wird bei einer langen Rast zurückgesetzt'**
  String get resetsOnLongRest;

  /// No description provided for @resetsOnShortRest.
  ///
  /// In de, this message translates to:
  /// **'Wird bei einer kurzen Rast zurückgesetzt'**
  String get resetsOnShortRest;

  /// No description provided for @addcondition.
  ///
  /// In de, this message translates to:
  /// **'Zustand hinzufügen'**
  String get addcondition;

  /// No description provided for @choosecondition.
  ///
  /// In de, this message translates to:
  /// **'Zustand auswählen'**
  String get choosecondition;

  /// No description provided for @editcondition.
  ///
  /// In de, this message translates to:
  /// **'Zustand bearbeiten'**
  String get editcondition;

  /// No description provided for @statistic.
  ///
  /// In de, this message translates to:
  /// **'Statistik'**
  String get statistic;

  /// No description provided for @inspiration.
  ///
  /// In de, this message translates to:
  /// **'Inspiration'**
  String get inspiration;

  /// No description provided for @statuseffects.
  ///
  /// In de, this message translates to:
  /// **'Status-Effekte'**
  String get statuseffects;

  /// No description provided for @deletestatuseffect.
  ///
  /// In de, this message translates to:
  /// **'Status-Effekt löschen'**
  String get deletestatuseffect;

  /// No description provided for @add.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get add;

  /// No description provided for @trait.
  ///
  /// In de, this message translates to:
  /// **'Merkmal'**
  String get trait;

  /// No description provided for @traits.
  ///
  /// In de, this message translates to:
  /// **'Merkmale'**
  String get traits;

  /// No description provided for @editTrait.
  ///
  /// In de, this message translates to:
  /// **'Merkmal bearbeiten'**
  String get editTrait;

  /// No description provided for @addTrait.
  ///
  /// In de, this message translates to:
  /// **'Merkmal hinzufügen'**
  String get addTrait;

  /// No description provided for @feature.
  ///
  /// In de, this message translates to:
  /// **'Klassenmerkmal'**
  String get feature;

  /// No description provided for @addFeature.
  ///
  /// In de, this message translates to:
  /// **'Klassenmerkmal hinzufügen'**
  String get addFeature;

  /// No description provided for @editFeature.
  ///
  /// In de, this message translates to:
  /// **'Klassenmerkmal bearbeiten'**
  String get editFeature;

  /// No description provided for @proficiency.
  ///
  /// In de, this message translates to:
  /// **'Übung'**
  String get proficiency;

  /// No description provided for @expertise.
  ///
  /// In de, this message translates to:
  /// **'Expertise'**
  String get expertise;

  /// No description provided for @jack.
  ///
  /// In de, this message translates to:
  /// **'Alleskönner'**
  String get jack;

  /// No description provided for @skillAcrobatics.
  ///
  /// In de, this message translates to:
  /// **'Akrobatik'**
  String get skillAcrobatics;

  /// No description provided for @skillArcana.
  ///
  /// In de, this message translates to:
  /// **'Arkane Kenntnis'**
  String get skillArcana;

  /// No description provided for @skillAthletics.
  ///
  /// In de, this message translates to:
  /// **'Athletik'**
  String get skillAthletics;

  /// No description provided for @skillPerformance.
  ///
  /// In de, this message translates to:
  /// **'Auftreten'**
  String get skillPerformance;

  /// No description provided for @skillIntimidation.
  ///
  /// In de, this message translates to:
  /// **'Einschüchtern'**
  String get skillIntimidation;

  /// No description provided for @skillSleightOfHand.
  ///
  /// In de, this message translates to:
  /// **'Fingerfertigkeit'**
  String get skillSleightOfHand;

  /// No description provided for @skillHistory.
  ///
  /// In de, this message translates to:
  /// **'Geschichte'**
  String get skillHistory;

  /// No description provided for @skillMedicine.
  ///
  /// In de, this message translates to:
  /// **'Heilkunde'**
  String get skillMedicine;

  /// No description provided for @skillStealth.
  ///
  /// In de, this message translates to:
  /// **'Heimlichkeit'**
  String get skillStealth;

  /// No description provided for @skillAnimalHandling.
  ///
  /// In de, this message translates to:
  /// **'Mit Tieren umgehen'**
  String get skillAnimalHandling;

  /// No description provided for @skillInsight.
  ///
  /// In de, this message translates to:
  /// **'Motiv erkennen'**
  String get skillInsight;

  /// No description provided for @skillInvestigation.
  ///
  /// In de, this message translates to:
  /// **'Nachforschung'**
  String get skillInvestigation;

  /// No description provided for @skillNature.
  ///
  /// In de, this message translates to:
  /// **'Naturkunde'**
  String get skillNature;

  /// No description provided for @skillReligion.
  ///
  /// In de, this message translates to:
  /// **'Religion'**
  String get skillReligion;

  /// No description provided for @skillDeception.
  ///
  /// In de, this message translates to:
  /// **'Täuschen'**
  String get skillDeception;

  /// No description provided for @skillSurvival.
  ///
  /// In de, this message translates to:
  /// **'Überlebenskunst'**
  String get skillSurvival;

  /// No description provided for @skillPersuasion.
  ///
  /// In de, this message translates to:
  /// **'Überzeugen'**
  String get skillPersuasion;

  /// No description provided for @skillPerception.
  ///
  /// In de, this message translates to:
  /// **'Wahrnehmung'**
  String get skillPerception;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In de, this message translates to:
  /// **'Aktualisierung verfügbar'**
  String get updateAvailableTitle;

  /// VersionCheck
  ///
  /// In de, this message translates to:
  /// **'Eine neue Version ({latestVersion}) ist erhältlich. Du verwendest Version {currentVersion}.'**
  String updateAvailableContent(Object latestVersion, Object currentVersion);

  /// No description provided for @checkForUpdate.
  ///
  /// In de, this message translates to:
  /// **'Auf Updates prüfen'**
  String get checkForUpdate;

  /// No description provided for @checkingForUpdates.
  ///
  /// In de, this message translates to:
  /// **'Suche nach Updates...'**
  String get checkingForUpdates;

  /// No description provided for @updateUpToDate.
  ///
  /// In de, this message translates to:
  /// **'Du bist auf dem neuesten Stand.'**
  String get updateUpToDate;

  /// No description provided for @updateCheckFailed.
  ///
  /// In de, this message translates to:
  /// **'Updates konnten nicht geprüft werden. Prüfe deine Verbindung und versuche es erneut.'**
  String get updateCheckFailed;

  /// No description provided for @updateNotNow.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get updateNotNow;

  /// No description provided for @updateVerifying.
  ///
  /// In de, this message translates to:
  /// **'Download wird überprüft...'**
  String get updateVerifying;

  /// No description provided for @updateVerificationFailed.
  ///
  /// In de, this message translates to:
  /// **'Die heruntergeladene Aktualisierung konnte nicht überprüft werden. Bitte versuche es erneut.'**
  String get updateVerificationFailed;

  /// No description provided for @skip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get skip;

  /// No description provided for @updateSkipNote.
  ///
  /// In de, this message translates to:
  /// **'Für Version {version} wirst du nicht erneut gefragt. Du kannst weiterhin manuell prüfen.'**
  String updateSkipNote(Object version);

  /// No description provided for @update.
  ///
  /// In de, this message translates to:
  /// **'Aktualisieren'**
  String get update;

  /// No description provided for @downloadingTitle.
  ///
  /// In de, this message translates to:
  /// **'Herunterladen...'**
  String get downloadingTitle;

  /// No description provided for @downloadingContent.
  ///
  /// In de, this message translates to:
  /// **'Bitte warten, die neue Version wird heruntergeladen.'**
  String get downloadingContent;

  /// Download progress with received and total size
  ///
  /// In de, this message translates to:
  /// **'{received} / {total} ({percent}%)'**
  String downloadProgress(String received, String total, String percent);

  /// Downloaded amount when total size is unknown
  ///
  /// In de, this message translates to:
  /// **'{received} heruntergeladen'**
  String downloadProgressUnknown(String received);

  /// No description provided for @installPermissionTitle.
  ///
  /// In de, this message translates to:
  /// **'Installation nicht erlaubt'**
  String get installPermissionTitle;

  /// No description provided for @installPermissionContent.
  ///
  /// In de, this message translates to:
  /// **'Bitte erlaube dieser App die Installation von unbekannten Quellen in den Systemeinstellungen.'**
  String get installPermissionContent;

  /// No description provided for @openSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get openSettings;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @updateFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Aktualisierung fehlgeschlagen'**
  String get updateFailedTitle;

  /// No description provided for @updateFailedContent.
  ///
  /// In de, this message translates to:
  /// **'Die Aktualisierung konnte nicht heruntergeladen oder installiert werden. Bitte versuche es später erneut.'**
  String get updateFailedContent;

  /// No description provided for @ok.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @attunement.
  ///
  /// In de, this message translates to:
  /// **'Einstimmung'**
  String get attunement;

  /// No description provided for @attunementLimit.
  ///
  /// In de, this message translates to:
  /// **'Du kannst dich nur auf maximal 3 Gegenstände einstimmen.'**
  String get attunementLimit;

  /// No description provided for @attunementlimitReached.
  ///
  /// In de, this message translates to:
  /// **'Einstimmungsgrenze erreicht.'**
  String get attunementlimitReached;

  /// No description provided for @skillAcrobaticsDescription.
  ///
  /// In de, this message translates to:
  /// **'Führe agile Stunts und Manöver aus und behalte dabei Gleichgewicht und Koordination.'**
  String get skillAcrobaticsDescription;

  /// No description provided for @skillAnimalHandlingDescription.
  ///
  /// In de, this message translates to:
  /// **'Beruhige, kontrolliere oder verstehe intuitiv das Verhalten von Tieren, um sie zu führen oder zu beeinflussen.'**
  String get skillAnimalHandlingDescription;

  /// No description provided for @skillArcanaDescription.
  ///
  /// In de, this message translates to:
  /// **'Erinnere dich an und wende Wissen über Magie, mystische Traditionen und alte Überlieferungen an.'**
  String get skillArcanaDescription;

  /// No description provided for @skillAthleticsDescription.
  ///
  /// In de, this message translates to:
  /// **'Führe körperliche Leistungen wie Klettern, Schwimmen, Springen und andere Kraft- und Ausdauerleistungen aus.'**
  String get skillAthleticsDescription;

  /// No description provided for @skillDeceptionDescription.
  ///
  /// In de, this message translates to:
  /// **'Täusche andere überzeugend, indem du lügst, irreführst oder manipulativ handelst.'**
  String get skillDeceptionDescription;

  /// No description provided for @skillHistoryDescription.
  ///
  /// In de, this message translates to:
  /// **'Erinnere dich an und interpretiere bedeutende historische Ereignisse, Kulturen und Legenden.'**
  String get skillHistoryDescription;

  /// No description provided for @skillInsightDescription.
  ///
  /// In de, this message translates to:
  /// **'Erkenne die wahren Absichten, Emotionen oder Motive anderer durch das Lesen ihrer Körpersprache und Sprache.'**
  String get skillInsightDescription;

  /// No description provided for @skillIntimidationDescription.
  ///
  /// In de, this message translates to:
  /// **'Setze Drohungen, Gewalt oder eine einschüchternde Präsenz ein, um andere zu beeinflussen oder zu zwingen.'**
  String get skillIntimidationDescription;

  /// No description provided for @skillInvestigationDescription.
  ///
  /// In de, this message translates to:
  /// **'Suche nach, analysiere und füge Hinweise zusammen, um Geheimnisse oder Rätsel zu lösen.'**
  String get skillInvestigationDescription;

  /// No description provided for @skillMedicineDescription.
  ///
  /// In de, this message translates to:
  /// **'Diagnostiziere Krankheiten, behandle Wunden und leiste grundlegende medizinische Versorgung zur Stabilisierung Verletzter.'**
  String get skillMedicineDescription;

  /// No description provided for @skillNatureDescription.
  ///
  /// In de, this message translates to:
  /// **'Verstehe Pflanzen, Tiere, natürliche Zyklen und Überlebenstaktiken in der Wildnis.'**
  String get skillNatureDescription;

  /// No description provided for @skillPerceptionDescription.
  ///
  /// In de, this message translates to:
  /// **'Erkenne versteckte Details, leise Geräusche oder Bewegungen, die anderen entgehen könnten.'**
  String get skillPerceptionDescription;

  /// No description provided for @skillPerformanceDescription.
  ///
  /// In de, this message translates to:
  /// **'Unterhalte oder fessle ein Publikum durch Musik, Tanz, Schauspiel oder andere Ausdrucksformen.'**
  String get skillPerformanceDescription;

  /// No description provided for @skillPersuasionDescription.
  ///
  /// In de, this message translates to:
  /// **'Überzeuge oder beeinflusse andere durch Vernunft, Charme oder ehrliche Appelle.'**
  String get skillPersuasionDescription;

  /// No description provided for @skillReligionDescription.
  ///
  /// In de, this message translates to:
  /// **'Besitze Wissen über Götter, heilige Rituale, religiöse Bräuche und spirituelle Überlieferungen.'**
  String get skillReligionDescription;

  /// No description provided for @skillSleightOfHandDescription.
  ///
  /// In de, this message translates to:
  /// **'Führe schnelle, präzise oder verdeckte manuelle Tricks aus, wie Taschendiebstahl oder Zauberkunststücke.'**
  String get skillSleightOfHandDescription;

  /// No description provided for @skillStealthDescription.
  ///
  /// In de, this message translates to:
  /// **'Bewege dich lautlos und bleibe ungesehen, um einer Entdeckung zu entgehen.'**
  String get skillStealthDescription;

  /// No description provided for @skillSurvivalDescription.
  ///
  /// In de, this message translates to:
  /// **'Spüre Kreaturen auf, jage nach Nahrung, finde Unterschlupf und navigiere in rauer Natur.'**
  String get skillSurvivalDescription;

  /// No description provided for @chooseCreationMethod.
  ///
  /// In de, this message translates to:
  /// **'Wähle, wie du deinen Charakter erstellen möchtest:'**
  String get chooseCreationMethod;

  /// No description provided for @blankCharacter.
  ///
  /// In de, this message translates to:
  /// **'Leerer Charakterbogen'**
  String get blankCharacter;

  /// No description provided for @characterCreator.
  ///
  /// In de, this message translates to:
  /// **'Charaktererstellung'**
  String get characterCreator;

  /// No description provided for @confirmTooltip.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get confirmTooltip;

  /// No description provided for @selectMethodHint.
  ///
  /// In de, this message translates to:
  /// **'Methode auswählen'**
  String get selectMethodHint;

  /// No description provided for @standardArray.
  ///
  /// In de, this message translates to:
  /// **'Standardwerte'**
  String get standardArray;

  /// No description provided for @pointBuy.
  ///
  /// In de, this message translates to:
  /// **'Punktekauf'**
  String get pointBuy;

  /// No description provided for @roll4d6.
  ///
  /// In de, this message translates to:
  /// **'4d6 würfeln, niedrigsten verwerfen'**
  String get roll4d6;

  /// No description provided for @custom.
  ///
  /// In de, this message translates to:
  /// **'Benutzerdefiniert'**
  String get custom;

  /// No description provided for @assignRacialBonuses.
  ///
  /// In de, this message translates to:
  /// **'Volksbonus zuweisen:'**
  String get assignRacialBonuses;

  /// No description provided for @assignBonusHint.
  ///
  /// In de, this message translates to:
  /// **'Bonus zuweisen'**
  String get assignBonusHint;

  /// No description provided for @selectValue.
  ///
  /// In de, this message translates to:
  /// **'Wert auswählen'**
  String get selectValue;

  /// No description provided for @selectRoll.
  ///
  /// In de, this message translates to:
  /// **'Wurf auswählen'**
  String get selectRoll;

  /// No description provided for @roll.
  ///
  /// In de, this message translates to:
  /// **'Wurf'**
  String get roll;

  /// No description provided for @pointsUsed.
  ///
  /// In de, this message translates to:
  /// **'Punkte verwendet: {used} / {pool}'**
  String pointsUsed(Object pool, Object used);

  /// No description provided for @pleaseAssignAll.
  ///
  /// In de, this message translates to:
  /// **'Bitte weisen Sie alle sechs Fähigkeitswerte zu.'**
  String get pleaseAssignAll;

  /// No description provided for @rolledValuesLabel.
  ///
  /// In de, this message translates to:
  /// **'Gewürfelte Werte: {values}'**
  String rolledValuesLabel(Object values);

  /// No description provided for @assignRolledValues.
  ///
  /// In de, this message translates to:
  /// **'Gewürfelte Werte den Fähigkeiten zuweisen:'**
  String get assignRolledValues;

  /// No description provided for @rollAllTooltip.
  ///
  /// In de, this message translates to:
  /// **'Alle würfeln'**
  String get rollAllTooltip;

  /// No description provided for @chooserace.
  ///
  /// In de, this message translates to:
  /// **'Spezies auswählen'**
  String get chooserace;

  /// No description provided for @choosebackground.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund auswählen'**
  String get choosebackground;

  /// No description provided for @completeallsteps.
  ///
  /// In de, this message translates to:
  /// **'Bitte schließe alle Schritte ab, bevor du den Charakter erstellst.'**
  String get completeallsteps;

  /// No description provided for @choosefeat.
  ///
  /// In de, this message translates to:
  /// **'Wähle ein Merkmal'**
  String get choosefeat;

  /// No description provided for @chooseskills.
  ///
  /// In de, this message translates to:
  /// **'Wähle Fertigkeiten'**
  String get chooseskills;

  /// No description provided for @setabilityscores.
  ///
  /// In de, this message translates to:
  /// **'Attributswerte festlegen'**
  String get setabilityscores;

  /// No description provided for @selectSkillProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Wähle Fertigkeitsübungen'**
  String get selectSkillProficiencies;

  /// No description provided for @selectSkillExpertise.
  ///
  /// In de, this message translates to:
  /// **'Wähle Fertigkeitsexpertisen'**
  String get selectSkillExpertise;

  /// Available skill choices remaining
  ///
  /// In de, this message translates to:
  /// **'Verfügbare Fertigkeitsauswahlen: {count}'**
  String availableSkillChoices(Object count);

  /// Select up to X skills
  ///
  /// In de, this message translates to:
  /// **'Wähle bis zu {count} Fertigkeiten'**
  String selectUpToSkills(Object count);

  /// No description provided for @fromBackground.
  ///
  /// In de, this message translates to:
  /// **'Vom Hintergrund'**
  String get fromBackground;

  /// No description provided for @fromRace.
  ///
  /// In de, this message translates to:
  /// **'Von der Spezies'**
  String get fromRace;

  /// No description provided for @choosespells.
  ///
  /// In de, this message translates to:
  /// **'Zauber wählen'**
  String get choosespells;

  /// No description provided for @maximumspelllevel.
  ///
  /// In de, this message translates to:
  /// **'Maximales Zauberstufe'**
  String get maximumspelllevel;

  /// No description provided for @nospellsavailable.
  ///
  /// In de, this message translates to:
  /// **'Keine Zauber für diese Klasse und Stufe verfügbar.'**
  String get nospellsavailable;

  /// No description provided for @done.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get done;

  /// Used points
  ///
  /// In de, this message translates to:
  /// **'Verwendete Punkte: {used} / {pool}'**
  String usedpoints(Object used, Object pool);

  /// Rolled values
  ///
  /// In de, this message translates to:
  /// **'Gewürfelte Werte: {values}'**
  String rolledstats(Object values);

  /// No description provided for @notrolledyet.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gewürfelt'**
  String get notrolledyet;

  /// No description provided for @exitConfirmationMessage.
  ///
  /// In de, this message translates to:
  /// **'Bist du sicher, dass du abbrechen möchtest? Dein Fortschritt geht verloren.'**
  String get exitConfirmationMessage;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In de, this message translates to:
  /// **'Zum Beenden erneut zurückdrücken'**
  String get pressBackAgainToExit;

  /// No description provided for @exitCharacterCreator.
  ///
  /// In de, this message translates to:
  /// **'Charaktererstellung beenden'**
  String get exitCharacterCreator;

  /// No description provided for @session.
  ///
  /// In de, this message translates to:
  /// **'Sitzung'**
  String get session;

  /// No description provided for @hostSession.
  ///
  /// In de, this message translates to:
  /// **'Sitzung hosten'**
  String get hostSession;

  /// No description provided for @joinedSession.
  ///
  /// In de, this message translates to:
  /// **'Beigetretene Sitzung'**
  String get joinedSession;

  /// No description provided for @sessionSettings.
  ///
  /// In de, this message translates to:
  /// **'Sitzungseinstellungen'**
  String get sessionSettings;

  /// No description provided for @showPlayerHP.
  ///
  /// In de, this message translates to:
  /// **'Spieler HP für Clients anzeigen'**
  String get showPlayerHP;

  /// No description provided for @showPlayerAC.
  ///
  /// In de, this message translates to:
  /// **'Spieler AC für Clients anzeigen'**
  String get showPlayerAC;

  /// No description provided for @unnamedSession.
  ///
  /// In de, this message translates to:
  /// **'Unbenannte Sitzung'**
  String get unnamedSession;

  /// No description provided for @hostingSessionMessage.
  ///
  /// In de, this message translates to:
  /// **'Hoste \"{sessionName}\"'**
  String hostingSessionMessage(Object sessionName);

  /// No description provided for @chooseCharacter.
  ///
  /// In de, this message translates to:
  /// **'Charakter wählen'**
  String get chooseCharacter;

  /// No description provided for @noCharactersFound.
  ///
  /// In de, this message translates to:
  /// **'Keine Charaktere gefunden. Bitte erstelle zuerst einen.'**
  String get noCharactersFound;

  /// No description provided for @selectYourCharacter.
  ///
  /// In de, this message translates to:
  /// **'Wähle deinen Charakter'**
  String get selectYourCharacter;

  /// No description provided for @pleaseSelectCharacter.
  ///
  /// In de, this message translates to:
  /// **'Bitte wähle einen Charakter!'**
  String get pleaseSelectCharacter;

  /// No description provided for @join.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get join;

  /// No description provided for @enterSessionNameHint.
  ///
  /// In de, this message translates to:
  /// **'Sitzungsname eingeben...'**
  String get enterSessionNameHint;

  /// No description provided for @serverRunning.
  ///
  /// In de, this message translates to:
  /// **'Server läuft...'**
  String get serverRunning;

  /// No description provided for @startHosting.
  ///
  /// In de, this message translates to:
  /// **'Hosting starten'**
  String get startHosting;

  /// No description provided for @searchingForSessions.
  ///
  /// In de, this message translates to:
  /// **'Suche nach Sitzungen...'**
  String get searchingForSessions;

  /// No description provided for @hostStartFailed.
  ///
  /// In de, this message translates to:
  /// **'Hosting konnte nicht gestartet werden. Möglicherweise wird der Port bereits verwendet.'**
  String get hostStartFailed;

  /// No description provided for @joinConnectionFailed.
  ///
  /// In de, this message translates to:
  /// **'Verbindung zur Sitzung fehlgeschlagen. Prüfe Adresse, Port und Netzwerk.'**
  String get joinConnectionFailed;

  /// No description provided for @joinRejected.
  ///
  /// In de, this message translates to:
  /// **'Der Host hat die Verbindung abgelehnt.'**
  String get joinRejected;

  /// No description provided for @discoveryFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Suche nach Sitzungen im Netzwerk ist fehlgeschlagen.'**
  String get discoveryFailed;

  /// No description provided for @discoveryEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Sitzungen gefunden'**
  String get discoveryEmptyTitle;

  /// No description provided for @discoveryEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Stelle sicher, dass der Host im selben Netzwerk ist und hostet, und versuche es erneut oder verbinde per IP.'**
  String get discoveryEmptyMessage;

  /// No description provided for @connectByIp.
  ///
  /// In de, this message translates to:
  /// **'Per IP verbinden'**
  String get connectByIp;

  /// No description provided for @creatorNeedsCompendium.
  ///
  /// In de, this message translates to:
  /// **'Die geführte Erstellung benötigt Klassen, Spezies und Hintergründe im Kompendium. Importiere ein Kompendium, um sie zu aktivieren.'**
  String get creatorNeedsCompendium;

  /// No description provided for @unknownPlayer.
  ///
  /// In de, this message translates to:
  /// **'Unbekannter Spieler'**
  String get unknownPlayer;

  /// No description provided for @wikiSaveDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Kompendium speichern'**
  String get wikiSaveDialogTitle;

  /// No description provided for @featureAdded.
  ///
  /// In de, this message translates to:
  /// **'Merkmal {name} erfolgreich hinzugefügt!'**
  String featureAdded(String name);

  /// No description provided for @selectAbilityIncreases.
  ///
  /// In de, this message translates to:
  /// **'Attributserhöhungen auswählen'**
  String get selectAbilityIncreases;

  /// No description provided for @selectAbilities.
  ///
  /// In de, this message translates to:
  /// **'Attribute auswählen'**
  String get selectAbilities;

  /// No description provided for @selectSavingThrowsAndSkills.
  ///
  /// In de, this message translates to:
  /// **'Rettungswürfe & Fertigkeiten auswählen'**
  String get selectSavingThrowsAndSkills;

  /// No description provided for @sizeTiny.
  ///
  /// In de, this message translates to:
  /// **'Winzig'**
  String get sizeTiny;

  /// No description provided for @sizeSmall.
  ///
  /// In de, this message translates to:
  /// **'Klein'**
  String get sizeSmall;

  /// No description provided for @sizeMedium.
  ///
  /// In de, this message translates to:
  /// **'Mittelgroß'**
  String get sizeMedium;

  /// No description provided for @sizeLarge.
  ///
  /// In de, this message translates to:
  /// **'Groß'**
  String get sizeLarge;

  /// No description provided for @sizeHuge.
  ///
  /// In de, this message translates to:
  /// **'Riesig'**
  String get sizeHuge;

  /// No description provided for @sizeGargantuan.
  ///
  /// In de, this message translates to:
  /// **'Gewaltig'**
  String get sizeGargantuan;

  /// No description provided for @wikiImportFileInfo.
  ///
  /// In de, this message translates to:
  /// **'Datei: {name} · {size} · {entries} Einträge'**
  String wikiImportFileInfo(String name, String size, Object entries);

  /// No description provided for @removePlayer.
  ///
  /// In de, this message translates to:
  /// **'Spieler entfernen'**
  String get removePlayer;

  /// No description provided for @removePlayerConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} aus der Initiativliste entfernen?'**
  String removePlayerConfirm(String name);

  /// No description provided for @sessionEndedTitle.
  ///
  /// In de, this message translates to:
  /// **'Sitzung beendet'**
  String get sessionEndedTitle;

  /// No description provided for @sessionEndedMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Verbindung zum Host wurde getrennt.'**
  String get sessionEndedMessage;

  /// No description provided for @backToHome.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Startseite'**
  String get backToHome;

  /// No description provided for @rejoin.
  ///
  /// In de, this message translates to:
  /// **'Erneut beitreten'**
  String get rejoin;

  /// No description provided for @quitSessionConfirm.
  ///
  /// In de, this message translates to:
  /// **'Sitzung verlassen?'**
  String get quitSessionConfirm;

  /// No description provided for @quitSessionConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Du verlässt die Sitzung und teilst deine Charakterwerte nicht mehr.'**
  String get quitSessionConfirmMessage;

  /// No description provided for @combatantNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Namen ein.'**
  String get combatantNameRequired;

  /// No description provided for @invalidNumber.
  ///
  /// In de, this message translates to:
  /// **'Gib eine gültige Zahl ein.'**
  String get invalidNumber;

  /// No description provided for @acInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib eine Rüstungsklasse von 0 oder mehr ein.'**
  String get acInvalid;

  /// No description provided for @ipAddressLabel.
  ///
  /// In de, this message translates to:
  /// **'IP-Adresse'**
  String get ipAddressLabel;

  /// No description provided for @portLabel.
  ///
  /// In de, this message translates to:
  /// **'Port'**
  String get portLabel;

  /// No description provided for @invalidAddress.
  ///
  /// In de, this message translates to:
  /// **'Gib eine gültige IP-Adresse und einen Port ein.'**
  String get invalidAddress;

  /// No description provided for @connectingToSession.
  ///
  /// In de, this message translates to:
  /// **'Verbinde...'**
  String get connectingToSession;

  /// No description provided for @unknownSession.
  ///
  /// In de, this message translates to:
  /// **'Unbekannte Sitzung'**
  String get unknownSession;

  /// No description provided for @hostGame.
  ///
  /// In de, this message translates to:
  /// **'Spiel hosten'**
  String get hostGame;

  /// No description provided for @joinGame.
  ///
  /// In de, this message translates to:
  /// **'Spiel beitreten'**
  String get joinGame;

  /// No description provided for @sessionLobby.
  ///
  /// In de, this message translates to:
  /// **'D&D Sitzungslobby'**
  String get sessionLobby;

  /// No description provided for @confirmStopHosting.
  ///
  /// In de, this message translates to:
  /// **'Hosting beenden bestätigen'**
  String get confirmStopHosting;

  /// No description provided for @stopHostingWarning.
  ///
  /// In de, this message translates to:
  /// **'Möchtest du das Hosting dieser Sitzung wirklich beenden? Alle Spieler werden getrennt.'**
  String get stopHostingWarning;

  /// No description provided for @stopHosting.
  ///
  /// In de, this message translates to:
  /// **'Hosting beenden'**
  String get stopHosting;

  /// No description provided for @setInitiativeFor.
  ///
  /// In de, this message translates to:
  /// **'Initiative festlegen für {playerName}'**
  String setInitiativeFor(Object playerName);

  /// No description provided for @hostingSessionTitle.
  ///
  /// In de, this message translates to:
  /// **'Hosting: {sessionName}'**
  String hostingSessionTitle(Object sessionName);

  /// No description provided for @sessionInfo.
  ///
  /// In de, this message translates to:
  /// **'Sitzungsinformationen'**
  String get sessionInfo;

  /// No description provided for @connectedPlayers.
  ///
  /// In de, this message translates to:
  /// **'Verbundene Spieler:'**
  String get connectedPlayers;

  /// No description provided for @nextTurn.
  ///
  /// In de, this message translates to:
  /// **'Nächster Zug'**
  String get nextTurn;

  /// No description provided for @noPlayersConnected.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Spieler verbunden.'**
  String get noPlayersConnected;

  /// No description provided for @initiativeLabel.
  ///
  /// In de, this message translates to:
  /// **'Initiative: '**
  String get initiativeLabel;

  /// No description provided for @addMonsterNpc.
  ///
  /// In de, this message translates to:
  /// **'Monster/NPC hinzufügen'**
  String get addMonsterNpc;

  /// No description provided for @viewFullDetails.
  ///
  /// In de, this message translates to:
  /// **'Alle Details anzeigen'**
  String get viewFullDetails;

  /// No description provided for @editName.
  ///
  /// In de, this message translates to:
  /// **'Name bearbeiten'**
  String get editName;

  /// No description provided for @editHp.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte bearbeiten'**
  String get editHp;

  /// No description provided for @decreaseHp.
  ///
  /// In de, this message translates to:
  /// **'HP verringern'**
  String get decreaseHp;

  /// No description provided for @increaseHp.
  ///
  /// In de, this message translates to:
  /// **'HP erhöhen (gedrückt halten)'**
  String get increaseHp;

  /// No description provided for @editProfileImage.
  ///
  /// In de, this message translates to:
  /// **'Profilbild bearbeiten'**
  String get editProfileImage;

  /// No description provided for @editAc.
  ///
  /// In de, this message translates to:
  /// **'AC bearbeiten'**
  String get editAc;

  /// No description provided for @editNameFor.
  ///
  /// In de, this message translates to:
  /// **'Name bearbeiten für {name}'**
  String editNameFor(Object name);

  /// No description provided for @editHpFor.
  ///
  /// In de, this message translates to:
  /// **'HP bearbeiten für {name}'**
  String editHpFor(Object name);

  /// No description provided for @editAcFor.
  ///
  /// In de, this message translates to:
  /// **'AC bearbeiten für {name}'**
  String editAcFor(Object name);

  /// No description provided for @armorClass.
  ///
  /// In de, this message translates to:
  /// **'Rüstungsklasse'**
  String get armorClass;

  /// No description provided for @sessionTitle.
  ///
  /// In de, this message translates to:
  /// **'Sitzung: {sessionName}'**
  String sessionTitle(Object sessionName);

  /// No description provided for @loading.
  ///
  /// In de, this message translates to:
  /// **'Lädt...'**
  String get loading;

  /// No description provided for @quitSession.
  ///
  /// In de, this message translates to:
  /// **'Sitzung verlassen'**
  String get quitSession;

  /// No description provided for @playersAndInitiative.
  ///
  /// In de, this message translates to:
  /// **'Spieler & Initiative:'**
  String get playersAndInitiative;

  /// No description provided for @you.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get you;

  /// No description provided for @monsterNpc.
  ///
  /// In de, this message translates to:
  /// **'Monster/NPC'**
  String get monsterNpc;

  /// No description provided for @player.
  ///
  /// In de, this message translates to:
  /// **'Spieler'**
  String get player;

  /// No description provided for @basicInfo.
  ///
  /// In de, this message translates to:
  /// **'Grundinformationen'**
  String get basicInfo;

  /// No description provided for @combatStats.
  ///
  /// In de, this message translates to:
  /// **'Kampfwerte'**
  String get combatStats;

  /// No description provided for @abilityScores.
  ///
  /// In de, this message translates to:
  /// **'Attributswerte'**
  String get abilityScores;

  /// No description provided for @otherStats.
  ///
  /// In de, this message translates to:
  /// **'Weitere Werte'**
  String get otherStats;

  /// No description provided for @str.
  ///
  /// In de, this message translates to:
  /// **'STÄ'**
  String get str;

  /// No description provided for @dex.
  ///
  /// In de, this message translates to:
  /// **'GES'**
  String get dex;

  /// No description provided for @con.
  ///
  /// In de, this message translates to:
  /// **'KON'**
  String get con;

  /// No description provided for @int.
  ///
  /// In de, this message translates to:
  /// **'INT'**
  String get int;

  /// No description provided for @wis.
  ///
  /// In de, this message translates to:
  /// **'WEI'**
  String get wis;

  /// No description provided for @cha.
  ///
  /// In de, this message translates to:
  /// **'CHA'**
  String get cha;

  /// No description provided for @savesOptional.
  ///
  /// In de, this message translates to:
  /// **'Rettungswürfe (optional)'**
  String get savesOptional;

  /// No description provided for @skillsOptional.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten (optional)'**
  String get skillsOptional;

  /// No description provided for @resistancesOptional.
  ///
  /// In de, this message translates to:
  /// **'Resistenzen (optional)'**
  String get resistancesOptional;

  /// No description provided for @vulnerabilitiesOptional.
  ///
  /// In de, this message translates to:
  /// **'Anfälligkeiten (optional)'**
  String get vulnerabilitiesOptional;

  /// No description provided for @immunitiesOptional.
  ///
  /// In de, this message translates to:
  /// **'Immunitäten (optional)'**
  String get immunitiesOptional;

  /// No description provided for @conditionImmunitiesOptional.
  ///
  /// In de, this message translates to:
  /// **'Zustandsimmunitäten (optional)'**
  String get conditionImmunitiesOptional;

  /// No description provided for @sensesOptional.
  ///
  /// In de, this message translates to:
  /// **'Sinne (optional)'**
  String get sensesOptional;

  /// No description provided for @languagesOptional.
  ///
  /// In de, this message translates to:
  /// **'Sprachen (optional)'**
  String get languagesOptional;

  /// No description provided for @speed.
  ///
  /// In de, this message translates to:
  /// **'Bewegung'**
  String get speed;

  /// No description provided for @addMonster.
  ///
  /// In de, this message translates to:
  /// **'Monster hinzufügen'**
  String get addMonster;

  /// No description provided for @addRace.
  ///
  /// In de, this message translates to:
  /// **'Spezies hinzufügen'**
  String get addRace;

  /// No description provided for @addBackground.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund hinzufügen'**
  String get addBackground;

  /// No description provided for @addClass.
  ///
  /// In de, this message translates to:
  /// **'Klasse hinzufügen'**
  String get addClass;

  /// No description provided for @addSpellWiki.
  ///
  /// In de, this message translates to:
  /// **'Zauber hinzufügen'**
  String get addSpellWiki;

  /// No description provided for @addTalent.
  ///
  /// In de, this message translates to:
  /// **'Merkmal hinzufügen'**
  String get addTalent;

  /// No description provided for @addFeat.
  ///
  /// In de, this message translates to:
  /// **'Merkmal hinzufügen'**
  String get addFeat;

  /// No description provided for @setHitPoints.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte festlegen'**
  String get setHitPoints;

  /// No description provided for @hitPoints.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte'**
  String get hitPoints;

  /// No description provided for @hpMethod.
  ///
  /// In de, this message translates to:
  /// **'TP-Methode'**
  String get hpMethod;

  /// No description provided for @rollHp.
  ///
  /// In de, this message translates to:
  /// **'Würfeln'**
  String get rollHp;

  /// No description provided for @medianHp.
  ///
  /// In de, this message translates to:
  /// **'Median'**
  String get medianHp;

  /// No description provided for @customHp.
  ///
  /// In de, this message translates to:
  /// **'Benutzerdefiniert'**
  String get customHp;

  /// No description provided for @hitDie.
  ///
  /// In de, this message translates to:
  /// **'Trefferwürfel'**
  String get hitDie;

  /// No description provided for @constitutionModifier.
  ///
  /// In de, this message translates to:
  /// **'Konstitutionsmodifikator'**
  String get constitutionModifier;

  /// No description provided for @reroll.
  ///
  /// In de, this message translates to:
  /// **'Neu würfeln'**
  String get reroll;

  /// TP für eine bestimmte Stufe
  ///
  /// In de, this message translates to:
  /// **'Stufe {level}: {hp} TP'**
  String levelHp(Object level, Object hp);

  /// No description provided for @maxLevel.
  ///
  /// In de, this message translates to:
  /// **'(Max)'**
  String get maxLevel;

  /// No description provided for @totalHp.
  ///
  /// In de, this message translates to:
  /// **'Gesamt-TP'**
  String get totalHp;

  /// Gesamt-TP Anzeige
  ///
  /// In de, this message translates to:
  /// **'Gesamt-TP: {hp}'**
  String totalHpValue(Object hp);

  /// No description provided for @pleaseSetValidHp.
  ///
  /// In de, this message translates to:
  /// **'Bitte gültige TP festlegen'**
  String get pleaseSetValidHp;

  /// TP Anzeige im Charakterersteller
  ///
  /// In de, this message translates to:
  /// **'TP: {hp}'**
  String hpDisplay(Object hp);

  /// No description provided for @joinFoundryVtt.
  ///
  /// In de, this message translates to:
  /// **'Foundry VTT beitreten'**
  String get joinFoundryVtt;

  /// No description provided for @foundryConnect.
  ///
  /// In de, this message translates to:
  /// **'Mit Foundry VTT verbinden'**
  String get foundryConnect;

  /// No description provided for @foundryUrl.
  ///
  /// In de, this message translates to:
  /// **'Foundry Server URL'**
  String get foundryUrl;

  /// No description provided for @foundryUrlHint.
  ///
  /// In de, this message translates to:
  /// **'z.B. 192.168.1.50:30000'**
  String get foundryUrlHint;

  /// No description provided for @foundryUserId.
  ///
  /// In de, this message translates to:
  /// **'Benutzer-ID'**
  String get foundryUserId;

  /// No description provided for @foundryPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get foundryPassword;

  /// No description provided for @foundryConnecting.
  ///
  /// In de, this message translates to:
  /// **'Verbinde...'**
  String get foundryConnecting;

  /// No description provided for @foundryConnected.
  ///
  /// In de, this message translates to:
  /// **'Mit Foundry VTT verbunden'**
  String get foundryConnected;

  /// No description provided for @foundryConnectionFailed.
  ///
  /// In de, this message translates to:
  /// **'Verbindung fehlgeschlagen'**
  String get foundryConnectionFailed;

  /// No description provided for @foundryAuthFailed.
  ///
  /// In de, this message translates to:
  /// **'Authentifizierung fehlgeschlagen'**
  String get foundryAuthFailed;

  /// No description provided for @foundryModuleNotActive.
  ///
  /// In de, this message translates to:
  /// **'BonoDND Bridge Modul nicht aktiv in Foundry'**
  String get foundryModuleNotActive;

  /// No description provided for @foundryDisconnect.
  ///
  /// In de, this message translates to:
  /// **'Trennen'**
  String get foundryDisconnect;

  /// No description provided for @foundryNoScene.
  ///
  /// In de, this message translates to:
  /// **'Keine aktive Szene'**
  String get foundryNoScene;

  /// No description provided for @foundryRound.
  ///
  /// In de, this message translates to:
  /// **'Runde {round}'**
  String foundryRound(Object round);

  /// No description provided for @foundryTurn.
  ///
  /// In de, this message translates to:
  /// **'Zug {turn}'**
  String foundryTurn(Object turn);

  /// No description provided for @foundryCombatActive.
  ///
  /// In de, this message translates to:
  /// **'Kampf: Runde {round}'**
  String foundryCombatActive(Object round);

  /// No description provided for @foundryTokenDetails.
  ///
  /// In de, this message translates to:
  /// **'Token-Details'**
  String get foundryTokenDetails;

  /// No description provided for @foundryDamage.
  ///
  /// In de, this message translates to:
  /// **'Schaden'**
  String get foundryDamage;

  /// No description provided for @foundryHeal.
  ///
  /// In de, this message translates to:
  /// **'Heilen'**
  String get foundryHeal;

  /// No description provided for @foundryApply.
  ///
  /// In de, this message translates to:
  /// **'Anwenden'**
  String get foundryApply;

  /// No description provided for @foundryConditions.
  ///
  /// In de, this message translates to:
  /// **'Zustände'**
  String get foundryConditions;

  /// No description provided for @foundryAmount.
  ///
  /// In de, this message translates to:
  /// **'Betrag'**
  String get foundryAmount;

  /// No description provided for @foundryCharacters.
  ///
  /// In de, this message translates to:
  /// **'Charaktere'**
  String get foundryCharacters;

  /// No description provided for @foundryNoCharacters.
  ///
  /// In de, this message translates to:
  /// **'Keine eigenen Charaktere gefunden'**
  String get foundryNoCharacters;

  /// No description provided for @foundryLoadingCharacters.
  ///
  /// In de, this message translates to:
  /// **'Lade Charaktere...'**
  String get foundryLoadingCharacters;

  /// No description provided for @foundrySpellSlots.
  ///
  /// In de, this message translates to:
  /// **'Zauberplätze'**
  String get foundrySpellSlots;

  /// No description provided for @foundryCurrency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get foundryCurrency;

  /// No description provided for @foundryAbilityScores.
  ///
  /// In de, this message translates to:
  /// **'Attributswerte'**
  String get foundryAbilityScores;

  /// No description provided for @foundryProfileDetails.
  ///
  /// In de, this message translates to:
  /// **'Charakterdetails'**
  String get foundryProfileDetails;

  /// No description provided for @foundryPersonality.
  ///
  /// In de, this message translates to:
  /// **'Persönlichkeit'**
  String get foundryPersonality;

  /// No description provided for @foundrySubclass.
  ///
  /// In de, this message translates to:
  /// **'Unterklasse'**
  String get foundrySubclass;

  /// No description provided for @foundrySize.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get foundrySize;

  /// No description provided for @foundryCreatureType.
  ///
  /// In de, this message translates to:
  /// **'Kreaturentyp'**
  String get foundryCreatureType;

  /// No description provided for @foundryIdeals.
  ///
  /// In de, this message translates to:
  /// **'Ideale'**
  String get foundryIdeals;

  /// No description provided for @foundryBonds.
  ///
  /// In de, this message translates to:
  /// **'Bindungen'**
  String get foundryBonds;

  /// No description provided for @foundryFlaws.
  ///
  /// In de, this message translates to:
  /// **'Makel'**
  String get foundryFlaws;

  /// No description provided for @foundryBiography.
  ///
  /// In de, this message translates to:
  /// **'Biografie'**
  String get foundryBiography;

  /// No description provided for @foundryProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Übung und Resistenzen'**
  String get foundryProficiencies;

  /// No description provided for @foundryLanguages.
  ///
  /// In de, this message translates to:
  /// **'Sprachen'**
  String get foundryLanguages;

  /// No description provided for @foundryWeaponProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Waffenübungen'**
  String get foundryWeaponProficiencies;

  /// No description provided for @foundryArmorProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Rüstungsübungen'**
  String get foundryArmorProficiencies;

  /// No description provided for @foundryToolProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Werkzeugübungen'**
  String get foundryToolProficiencies;

  /// No description provided for @foundryResistances.
  ///
  /// In de, this message translates to:
  /// **'Schadensresistenzen'**
  String get foundryResistances;

  /// No description provided for @foundryImmunities.
  ///
  /// In de, this message translates to:
  /// **'Schadensimmunitäten'**
  String get foundryImmunities;

  /// No description provided for @foundryVulnerabilities.
  ///
  /// In de, this message translates to:
  /// **'Schadensanfälligkeiten'**
  String get foundryVulnerabilities;

  /// No description provided for @foundryConditionImmunities.
  ///
  /// In de, this message translates to:
  /// **'Zustandsimmunitäten'**
  String get foundryConditionImmunities;

  /// No description provided for @foundryWeapons.
  ///
  /// In de, this message translates to:
  /// **'Waffen'**
  String get foundryWeapons;

  /// No description provided for @foundrySpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get foundrySpells;

  /// No description provided for @foundryExhaustion.
  ///
  /// In de, this message translates to:
  /// **'Erschöpfung'**
  String get foundryExhaustion;

  /// No description provided for @foundryInspiration.
  ///
  /// In de, this message translates to:
  /// **'Inspiration'**
  String get foundryInspiration;

  /// No description provided for @foundryDeathSaves.
  ///
  /// In de, this message translates to:
  /// **'Todesrettungswürfe'**
  String get foundryDeathSaves;

  /// No description provided for @foundrySenses.
  ///
  /// In de, this message translates to:
  /// **'Sinne'**
  String get foundrySenses;

  /// No description provided for @appTagline.
  ///
  /// In de, this message translates to:
  /// **'D&D Begleiter-Kompendium'**
  String get appTagline;

  /// No description provided for @homeHeroTitle.
  ///
  /// In de, this message translates to:
  /// **'Halle der Helden'**
  String get homeHeroTitle;

  /// No description provided for @homeHeroSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Verwalte deine Charaktere, dein Wissen und deine Spielrunden.'**
  String get homeHeroSubtitle;

  /// No description provided for @quickActions.
  ///
  /// In de, this message translates to:
  /// **'Schnellzugriff'**
  String get quickActions;

  /// No description provided for @characters.
  ///
  /// In de, this message translates to:
  /// **'Charaktere'**
  String get characters;

  /// No description provided for @searchCharacters.
  ///
  /// In de, this message translates to:
  /// **'Charaktere durchsuchen...'**
  String get searchCharacters;

  /// No description provided for @openCharacter.
  ///
  /// In de, this message translates to:
  /// **'Charakterbogen öffnen'**
  String get openCharacter;

  /// No description provided for @moreActions.
  ///
  /// In de, this message translates to:
  /// **'Weitere Aktionen'**
  String get moreActions;

  /// No description provided for @noCharactersMessage.
  ///
  /// In de, this message translates to:
  /// **'Erschaffe deinen ersten Helden oder importiere einen bestehenden Charakterbogen, um dein Abenteuer zu beginnen.'**
  String get noCharactersMessage;

  /// No description provided for @quickWikiSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Zauber, Gegenstände, Klassen & mehr'**
  String get quickWikiSubtitle;

  /// No description provided for @quickSessionSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Runde leiten oder beitreten'**
  String get quickSessionSubtitle;

  /// No description provided for @sessionHostingStatus.
  ///
  /// In de, this message translates to:
  /// **'Hostet: {name}'**
  String sessionHostingStatus(Object name);

  /// No description provided for @sessionConnectedStatus.
  ///
  /// In de, this message translates to:
  /// **'Verbunden: {name}'**
  String sessionConnectedStatus(Object name);

  /// No description provided for @quickSettingsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Darstellung, Sprache & Updates'**
  String get quickSettingsSubtitle;

  /// No description provided for @creationCreatorHint.
  ///
  /// In de, this message translates to:
  /// **'Schrittweise geführte Erstellung'**
  String get creationCreatorHint;

  /// No description provided for @creationBlankHint.
  ///
  /// In de, this message translates to:
  /// **'Mit einem leeren Charakterbogen beginnen'**
  String get creationBlankHint;

  /// No description provided for @appearance.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get appearance;

  /// No description provided for @appearanceSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wähle, wie BonoDND aussieht'**
  String get appearanceSubtitle;

  /// No description provided for @themeSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Dunkle Fantasie oder helles Pergament-Design'**
  String get themeSubtitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Sprache der Oberfläche'**
  String get languageSubtitle;

  /// No description provided for @updates.
  ///
  /// In de, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @updatesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Nach einer neueren Version von BonoDND suchen'**
  String get updatesSubtitle;

  /// No description provided for @aboutSection.
  ///
  /// In de, this message translates to:
  /// **'Über die App'**
  String get aboutSection;

  /// No description provided for @creditsLicenses.
  ///
  /// In de, this message translates to:
  /// **'Mitwirkende & Lizenzen'**
  String get creditsLicenses;

  /// No description provided for @iconAttribution.
  ///
  /// In de, this message translates to:
  /// **'Icons: Intrinsical\'s D&D 5e Icon Set von David Kor Kian Wei, lizenziert unter CC BY-SA 4.0.'**
  String get iconAttribution;

  /// No description provided for @fontsAttribution.
  ///
  /// In de, this message translates to:
  /// **'Schriftarten: Cinzel und Inter, lizenziert unter der SIL Open Font License 1.1.'**
  String get fontsAttribution;

  /// No description provided for @appDescription.
  ///
  /// In de, this message translates to:
  /// **'Ein Dungeons-&-Dragons-Begleiter für Charaktere, Kompendiumwissen und Spielrunden.'**
  String get appDescription;

  /// No description provided for @exportFormatHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle ein Exportformat'**
  String get exportFormatHint;

  /// No description provided for @tabCombat.
  ///
  /// In de, this message translates to:
  /// **'Kampf'**
  String get tabCombat;

  /// No description provided for @tabStats.
  ///
  /// In de, this message translates to:
  /// **'Werte'**
  String get tabStats;

  /// No description provided for @currency.
  ///
  /// In de, this message translates to:
  /// **'Währung'**
  String get currency;

  /// No description provided for @noItemsYet.
  ///
  /// In de, this message translates to:
  /// **'Dein Gepäck ist leer. Füge einen Gegenstand hinzu, um zu beginnen.'**
  String get noItemsYet;

  /// No description provided for @noWeaponsYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Waffen. Füge deinem Arsenal eine Waffe hinzu.'**
  String get noWeaponsYet;

  /// No description provided for @noSpellsYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Zauber. Füge deinem Zauberbuch einen Zauber hinzu.'**
  String get noSpellsYet;

  /// No description provided for @noNotesYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Notizen. Füge eine Notiz hinzu und dokumentiere dein Abenteuer.'**
  String get noNotesYet;

  /// No description provided for @searchSpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber durchsuchen...'**
  String get searchSpells;

  /// No description provided for @searchNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen durchsuchen...'**
  String get searchNotes;

  /// No description provided for @searchWeapons.
  ///
  /// In de, this message translates to:
  /// **'Waffen durchsuchen...'**
  String get searchWeapons;

  /// No description provided for @spellbook.
  ///
  /// In de, this message translates to:
  /// **'Zauberbuch'**
  String get spellbook;

  /// No description provided for @weaponsArsenal.
  ///
  /// In de, this message translates to:
  /// **'Waffen'**
  String get weaponsArsenal;

  /// No description provided for @journal.
  ///
  /// In de, this message translates to:
  /// **'Journal'**
  String get journal;

  /// No description provided for @itemsList.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände'**
  String get itemsList;

  /// No description provided for @spellcasting.
  ///
  /// In de, this message translates to:
  /// **'Zauberwirken'**
  String get spellcasting;

  /// No description provided for @lastPlayed.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gespielt'**
  String get lastPlayed;

  /// No description provided for @characterDeleted.
  ///
  /// In de, this message translates to:
  /// **'Charakter gelöscht'**
  String get characterDeleted;

  /// No description provided for @characterCreated.
  ///
  /// In de, this message translates to:
  /// **'Charakter erstellt'**
  String get characterCreated;

  /// No description provided for @saving.
  ///
  /// In de, this message translates to:
  /// **'Speichern...'**
  String get saving;

  /// No description provided for @saved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get saved;

  /// No description provided for @saveFailed.
  ///
  /// In de, this message translates to:
  /// **'Speichern fehlgeschlagen'**
  String get saveFailed;

  /// No description provided for @operationFailed.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen. Bitte erneut versuchen.'**
  String get operationFailed;

  /// No description provided for @deleted.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht'**
  String get deleted;

  /// No description provided for @clearSearch.
  ///
  /// In de, this message translates to:
  /// **'Suche löschen'**
  String get clearSearch;

  /// No description provided for @searchItems.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände durchsuchen...'**
  String get searchItems;

  /// No description provided for @searchWiki.
  ///
  /// In de, this message translates to:
  /// **'Wiki durchsuchen...'**
  String get searchWiki;

  /// No description provided for @compendium.
  ///
  /// In de, this message translates to:
  /// **'Kompendium'**
  String get compendium;

  /// No description provided for @compendiumSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Zauber, Monster, Gegenstände und mehr entdecken'**
  String get compendiumSubtitle;

  /// No description provided for @searchCompendium.
  ///
  /// In de, this message translates to:
  /// **'Kompendium durchsuchen...'**
  String get searchCompendium;

  /// No description provided for @browseCategories.
  ///
  /// In de, this message translates to:
  /// **'Kategorien'**
  String get browseCategories;

  /// No description provided for @continueReading.
  ///
  /// In de, this message translates to:
  /// **'Weiterlesen'**
  String get continueReading;

  /// No description provided for @favorites.
  ///
  /// In de, this message translates to:
  /// **'Favoriten'**
  String get favorites;

  /// No description provided for @addFavorite.
  ///
  /// In de, this message translates to:
  /// **'Zu Favoriten hinzufügen'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In de, this message translates to:
  /// **'Aus Favoriten entfernen'**
  String get removeFavorite;

  /// No description provided for @entryCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Einträge'**
  String entryCount(String count);

  /// No description provided for @showingResults.
  ///
  /// In de, this message translates to:
  /// **'{shown} von {total}'**
  String showingResults(String shown, String total);

  /// No description provided for @titleMatches.
  ///
  /// In de, this message translates to:
  /// **'Namensübereinstimmungen'**
  String get titleMatches;

  /// No description provided for @descriptionMatches.
  ///
  /// In de, this message translates to:
  /// **'In Beschreibungen'**
  String get descriptionMatches;

  /// No description provided for @clearFilters.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get clearFilters;

  /// No description provided for @compendiumEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Kompendium ist leer'**
  String get compendiumEmptyTitle;

  /// No description provided for @compendiumEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Importiere eine Wiki-XML-Datei, um loszulegen.'**
  String get compendiumEmptyMessage;

  /// No description provided for @startTypingSearch.
  ///
  /// In de, this message translates to:
  /// **'Tippe, um Namen und Beschreibungen zu durchsuchen.'**
  String get startTypingSearch;

  /// No description provided for @favoritesHint.
  ///
  /// In de, this message translates to:
  /// **'Markiere Einträge mit dem Stern, um sie griffbereit zu halten.'**
  String get favoritesHint;

  /// No description provided for @slotsUsed.
  ///
  /// In de, this message translates to:
  /// **'Verbraucht'**
  String get slotsUsed;

  /// No description provided for @useSpellSlot.
  ///
  /// In de, this message translates to:
  /// **'Slot als verbraucht markieren'**
  String get useSpellSlot;

  /// No description provided for @restoreSpellSlot.
  ///
  /// In de, this message translates to:
  /// **'Slot wiederherstellen'**
  String get restoreSpellSlot;

  /// No description provided for @currentTurn.
  ///
  /// In de, this message translates to:
  /// **'Aktueller Zug'**
  String get currentTurn;

  /// No description provided for @rest.
  ///
  /// In de, this message translates to:
  /// **'Rast'**
  String get rest;

  /// No description provided for @tapToEdit.
  ///
  /// In de, this message translates to:
  /// **'Zum Bearbeiten tippen'**
  String get tapToEdit;

  /// No description provided for @noConditionsYet.
  ///
  /// In de, this message translates to:
  /// **'Keine aktiven Zustände'**
  String get noConditionsYet;

  /// No description provided for @noTrackersYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tracker'**
  String get noTrackersYet;

  /// No description provided for @noCompanionsYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Begleiter oder Beschwörungen'**
  String get noCompanionsYet;

  /// No description provided for @chooseitems.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände wählen'**
  String get chooseitems;

  /// No description provided for @nameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Charakternamen eingeben'**
  String get nameRequired;

  /// No description provided for @itemNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Gegenstandsnamen eingeben'**
  String get itemNameRequired;

  /// No description provided for @weaponNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Waffennamen eingeben'**
  String get weaponNameRequired;

  /// No description provided for @spellNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Zauberspruch-Namen eingeben'**
  String get spellNameRequired;

  /// No description provided for @featNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Merkmalsnamen eingeben'**
  String get featNameRequired;

  /// No description provided for @stepsComplete.
  ///
  /// In de, this message translates to:
  /// **'Schritte abgeschlossen'**
  String get stepsComplete;

  /// No description provided for @wikiNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Wiki nicht verfügbar'**
  String get wikiNotAvailable;

  /// No description provided for @imported.
  ///
  /// In de, this message translates to:
  /// **'importiert'**
  String get imported;

  /// No description provided for @noSearchResultsHint.
  ///
  /// In de, this message translates to:
  /// **'Versuche einen anderen Suchbegriff.'**
  String get noSearchResultsHint;

  /// No description provided for @navCharacter.
  ///
  /// In de, this message translates to:
  /// **'Charakter'**
  String get navCharacter;

  /// No description provided for @navSpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get navSpells;

  /// No description provided for @navWeapons.
  ///
  /// In de, this message translates to:
  /// **'Waffen'**
  String get navWeapons;

  /// No description provided for @navEquipment.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung'**
  String get navEquipment;

  /// No description provided for @navMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get navMore;

  /// No description provided for @quickNotesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund, Persönlichkeit & Merkmale'**
  String get quickNotesSubtitle;

  /// No description provided for @appStatus.
  ///
  /// In de, this message translates to:
  /// **'App-Status'**
  String get appStatus;

  /// No description provided for @characterProfile.
  ///
  /// In de, this message translates to:
  /// **'Charakterprofil'**
  String get characterProfile;

  /// No description provided for @characterProfileSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Details, Aussehen & Biografie'**
  String get characterProfileSubtitle;

  /// No description provided for @notesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Charakternotizen, Quests & Erinnerungen'**
  String get notesSubtitle;

  /// No description provided for @profileDetailsTab.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get profileDetailsTab;

  /// No description provided for @profileAppearanceTab.
  ///
  /// In de, this message translates to:
  /// **'Erscheinung'**
  String get profileAppearanceTab;

  /// No description provided for @profilePersonalityTab.
  ///
  /// In de, this message translates to:
  /// **'Persönlichkeit'**
  String get profilePersonalityTab;

  /// No description provided for @profileBiographyTab.
  ///
  /// In de, this message translates to:
  /// **'Biografie'**
  String get profileBiographyTab;

  /// No description provided for @profileProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten'**
  String get profileProficiencies;

  /// No description provided for @profileAppearanceHint.
  ///
  /// In de, this message translates to:
  /// **'Beschreibe das Aussehen deines Charakters, besondere Merkmale, Kleidung, Narben und weitere Details...'**
  String get profileAppearanceHint;

  /// No description provided for @profilePersonalityTraitsHint.
  ///
  /// In de, this message translates to:
  /// **'Wie verhält sich dein Charakter? Welche Eigenschaften fallen anderen auf?'**
  String get profilePersonalityTraitsHint;

  /// No description provided for @profileIdealsHint.
  ///
  /// In de, this message translates to:
  /// **'Wofür steht dein Charakter? Welche Prinzipien leiten ihn?'**
  String get profileIdealsHint;

  /// No description provided for @profileBondsHint.
  ///
  /// In de, this message translates to:
  /// **'Mit wem oder was ist dein Charakter verbunden?'**
  String get profileBondsHint;

  /// No description provided for @profileFlawsHint.
  ///
  /// In de, this message translates to:
  /// **'Welche Schwächen, Ängste oder Fehler hat dein Charakter?'**
  String get profileFlawsHint;

  /// No description provided for @profileBiographyHint.
  ///
  /// In de, this message translates to:
  /// **'Schreibe die Hintergrundgeschichte deines Charakters...'**
  String get profileBiographyHint;

  /// No description provided for @newNote.
  ///
  /// In de, this message translates to:
  /// **'Neue Notiz'**
  String get newNote;

  /// No description provided for @editNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz bearbeiten'**
  String get editNote;

  /// No description provided for @deleteNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz löschen'**
  String get deleteNote;

  /// No description provided for @deleteNoteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Diese Notiz wirklich löschen?'**
  String get deleteNoteConfirm;

  /// No description provided for @noteTitleHint.
  ///
  /// In de, this message translates to:
  /// **'Notiztitel'**
  String get noteTitleHint;

  /// No description provided for @noteContentHint.
  ///
  /// In de, this message translates to:
  /// **'Schreibe deine Notiz...'**
  String get noteContentHint;

  /// No description provided for @noteCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get noteCategory;

  /// No description provided for @untitledNote.
  ///
  /// In de, this message translates to:
  /// **'Unbenannte Notiz'**
  String get untitledNote;

  /// No description provided for @noteNoContent.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Inhalt'**
  String get noteNoContent;

  /// No description provided for @pinNote.
  ///
  /// In de, this message translates to:
  /// **'Anheften'**
  String get pinNote;

  /// No description provided for @unpinNote.
  ///
  /// In de, this message translates to:
  /// **'Lösen'**
  String get unpinNote;

  /// No description provided for @noteSort.
  ///
  /// In de, this message translates to:
  /// **'Sortieren'**
  String get noteSort;

  /// No description provided for @noteSortModifiedNewest.
  ///
  /// In de, this message translates to:
  /// **'Geändert: neueste zuerst'**
  String get noteSortModifiedNewest;

  /// No description provided for @noteSortModifiedOldest.
  ///
  /// In de, this message translates to:
  /// **'Geändert: älteste zuerst'**
  String get noteSortModifiedOldest;

  /// No description provided for @noteSortCreatedNewest.
  ///
  /// In de, this message translates to:
  /// **'Erstellt: neueste zuerst'**
  String get noteSortCreatedNewest;

  /// No description provided for @noteSortCreatedOldest.
  ///
  /// In de, this message translates to:
  /// **'Erstellt: älteste zuerst'**
  String get noteSortCreatedOldest;

  /// No description provided for @allCategories.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get allCategories;

  /// No description provided for @noCategory.
  ///
  /// In de, this message translates to:
  /// **'Keine Kategorie'**
  String get noCategory;

  /// No description provided for @noteCategoryGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get noteCategoryGeneral;

  /// No description provided for @noteCategoryQuest.
  ///
  /// In de, this message translates to:
  /// **'Quest'**
  String get noteCategoryQuest;

  /// No description provided for @noteCategoryNpc.
  ///
  /// In de, this message translates to:
  /// **'NPC'**
  String get noteCategoryNpc;

  /// No description provided for @noteCategoryLocation.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get noteCategoryLocation;

  /// No description provided for @noteCategoryLore.
  ///
  /// In de, this message translates to:
  /// **'Weltwissen'**
  String get noteCategoryLore;

  /// No description provided for @noteCategorySession.
  ///
  /// In de, this message translates to:
  /// **'Sitzung'**
  String get noteCategorySession;

  /// No description provided for @noteCategoryItems.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände'**
  String get noteCategoryItems;

  /// No description provided for @noteCategoryMisc.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get noteCategoryMisc;

  /// No description provided for @noNotesFound.
  ///
  /// In de, this message translates to:
  /// **'Keine passenden Notizen gefunden.'**
  String get noNotesFound;

  /// No description provided for @noFeatsYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Merkmale.'**
  String get noFeatsYet;

  /// No description provided for @notesLoadError.
  ///
  /// In de, this message translates to:
  /// **'Notizen konnten nicht geladen werden.'**
  String get notesLoadError;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @wikiUnspecified.
  ///
  /// In de, this message translates to:
  /// **'Nicht angegeben'**
  String get wikiUnspecified;

  /// No description provided for @wikiCustomSource.
  ///
  /// In de, this message translates to:
  /// **'Benutzerdefiniert'**
  String get wikiCustomSource;

  /// No description provided for @wikiModified.
  ///
  /// In de, this message translates to:
  /// **'Geändert'**
  String get wikiModified;

  /// No description provided for @wikiEdition.
  ///
  /// In de, this message translates to:
  /// **'Edition'**
  String get wikiEdition;

  /// No description provided for @wikiAllEditions.
  ///
  /// In de, this message translates to:
  /// **'Alle Editionen'**
  String get wikiAllEditions;

  /// No description provided for @wikiAllSources.
  ///
  /// In de, this message translates to:
  /// **'Alle Quellen'**
  String get wikiAllSources;

  /// No description provided for @wikiSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle'**
  String get wikiSource;

  /// No description provided for @wikiRelated.
  ///
  /// In de, this message translates to:
  /// **'Verwandt'**
  String get wikiRelated;

  /// No description provided for @wikiOtherVersions.
  ///
  /// In de, this message translates to:
  /// **'Andere Versionen'**
  String get wikiOtherVersions;

  /// No description provided for @wikiOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get wikiOverview;

  /// No description provided for @wikiAtAGlance.
  ///
  /// In de, this message translates to:
  /// **'Auf einen Blick'**
  String get wikiAtAGlance;

  /// No description provided for @wikiContents.
  ///
  /// In de, this message translates to:
  /// **'Inhalt'**
  String get wikiContents;

  /// No description provided for @wikiFeatures.
  ///
  /// In de, this message translates to:
  /// **'Merkmale'**
  String get wikiFeatures;

  /// No description provided for @wikiClassFeatures.
  ///
  /// In de, this message translates to:
  /// **'Klassenmerkmale'**
  String get wikiClassFeatures;

  /// No description provided for @wikiSpellcasting.
  ///
  /// In de, this message translates to:
  /// **'Zauberwirken'**
  String get wikiSpellcasting;

  /// No description provided for @wikiStartingEquipment.
  ///
  /// In de, this message translates to:
  /// **'Startausrüstung'**
  String get wikiStartingEquipment;

  /// No description provided for @wikiStartingWealth.
  ///
  /// In de, this message translates to:
  /// **'Startvermögen'**
  String get wikiStartingWealth;

  /// No description provided for @wikiStatistics.
  ///
  /// In de, this message translates to:
  /// **'Werte'**
  String get wikiStatistics;

  /// No description provided for @wikiStealth.
  ///
  /// In de, this message translates to:
  /// **'Heimlichkeit'**
  String get wikiStealth;

  /// No description provided for @wikiDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get wikiDetails;

  /// No description provided for @wikiBenefits.
  ///
  /// In de, this message translates to:
  /// **'Vorteile'**
  String get wikiBenefits;

  /// No description provided for @wikiSpecialRules.
  ///
  /// In de, this message translates to:
  /// **'Besondere Regeln'**
  String get wikiSpecialRules;

  /// No description provided for @wikiEnvironment.
  ///
  /// In de, this message translates to:
  /// **'Umgebung'**
  String get wikiEnvironment;

  /// No description provided for @wikiSpellsForClass.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get wikiSpellsForClass;

  /// No description provided for @wikiImportPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Importvorschau'**
  String get wikiImportPreviewTitle;

  /// No description provided for @wikiImportPreparing.
  ///
  /// In de, this message translates to:
  /// **'Datei wird analysiert...'**
  String get wikiImportPreparing;

  /// No description provided for @wikiImportApplying.
  ///
  /// In de, this message translates to:
  /// **'Importiere...'**
  String get wikiImportApplying;

  /// No description provided for @wikiImportMerge.
  ///
  /// In de, this message translates to:
  /// **'Zusammenführen'**
  String get wikiImportMerge;

  /// No description provided for @wikiImportReplaceAll.
  ///
  /// In de, this message translates to:
  /// **'Alles ersetzen'**
  String get wikiImportReplaceAll;

  /// No description provided for @wikiImportMergeHint.
  ///
  /// In de, this message translates to:
  /// **'Fügt neue Einträge hinzu, aktualisiert importierte Einträge und schützt eigene oder geänderte Einträge.'**
  String get wikiImportMergeHint;

  /// No description provided for @wikiImportReplaceHint.
  ///
  /// In de, this message translates to:
  /// **'Löscht alle vorhandenen Kompendium-Einträge (auch eigene), bevor importiert wird. Eine Sicherung wird automatisch erstellt.'**
  String get wikiImportReplaceHint;

  /// No description provided for @wikiImportNew.
  ///
  /// In de, this message translates to:
  /// **'Neu'**
  String get wikiImportNew;

  /// No description provided for @wikiImportUpdated.
  ///
  /// In de, this message translates to:
  /// **'Aktualisiert'**
  String get wikiImportUpdated;

  /// No description provided for @wikiImportUnchanged.
  ///
  /// In de, this message translates to:
  /// **'Unverändert'**
  String get wikiImportUnchanged;

  /// No description provided for @wikiImportProtected.
  ///
  /// In de, this message translates to:
  /// **'Geschützte Konflikte'**
  String get wikiImportProtected;

  /// No description provided for @wikiImportSkipped.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen'**
  String get wikiImportSkipped;

  /// No description provided for @wikiImportSources.
  ///
  /// In de, this message translates to:
  /// **'Primärquellen'**
  String get wikiImportSources;

  /// No description provided for @wikiImportAdditionalSources.
  ///
  /// In de, this message translates to:
  /// **'Ebenfalls referenziert'**
  String get wikiImportAdditionalSources;

  /// No description provided for @wikiImportWarnings.
  ///
  /// In de, this message translates to:
  /// **'Warnungen'**
  String get wikiImportWarnings;

  /// No description provided for @wikiImportApply.
  ///
  /// In de, this message translates to:
  /// **'Importieren'**
  String get wikiImportApply;

  /// No description provided for @wikiImportCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get wikiImportCancel;

  /// No description provided for @wikiImportReplaceConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Alles ersetzen?'**
  String get wikiImportReplaceConfirmTitle;

  /// No description provided for @wikiImportReplaceConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Alle vorhandenen Kompendium-Einträge werden gelöscht. Vorher wird automatisch eine Sicherung erstellt.'**
  String get wikiImportReplaceConfirmMessage;

  /// No description provided for @wikiImportSuccess.
  ///
  /// In de, this message translates to:
  /// **'{added} neu, {updated} aktualisiert, {conflicts} geschützt'**
  String wikiImportSuccess(String added, String updated, String conflicts);

  /// No description provided for @wikiImportBackup.
  ///
  /// In de, this message translates to:
  /// **'Sicherung: {path}'**
  String wikiImportBackup(String path);

  /// No description provided for @noteAddText.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get noteAddText;

  /// No description provided for @noteAddImage.
  ///
  /// In de, this message translates to:
  /// **'Bild'**
  String get noteAddImage;

  /// No description provided for @noteAddDrawing.
  ///
  /// In de, this message translates to:
  /// **'Zeichnung'**
  String get noteAddDrawing;

  /// No description provided for @noteImage.
  ///
  /// In de, this message translates to:
  /// **'Bild'**
  String get noteImage;

  /// No description provided for @noteImages.
  ///
  /// In de, this message translates to:
  /// **'Bilder'**
  String get noteImages;

  /// No description provided for @noteDrawing.
  ///
  /// In de, this message translates to:
  /// **'Zeichnung'**
  String get noteDrawing;

  /// No description provided for @noteDrawings.
  ///
  /// In de, this message translates to:
  /// **'Zeichnungen'**
  String get noteDrawings;

  /// No description provided for @noteImageLoading.
  ///
  /// In de, this message translates to:
  /// **'Bild wird verarbeitet...'**
  String get noteImageLoading;

  /// No description provided for @noteImageUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Bild nicht verfügbar'**
  String get noteImageUnavailable;

  /// No description provided for @noteImageInsertFailed.
  ///
  /// In de, this message translates to:
  /// **'Bild konnte nicht eingefügt werden.'**
  String get noteImageInsertFailed;

  /// No description provided for @noteDrawingUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Zeichnung nicht verfügbar'**
  String get noteDrawingUnavailable;

  /// No description provided for @noteDrawingTitle.
  ///
  /// In de, this message translates to:
  /// **'Zeichnen'**
  String get noteDrawingTitle;

  /// No description provided for @noteDrawingToolPen.
  ///
  /// In de, this message translates to:
  /// **'Stift'**
  String get noteDrawingToolPen;

  /// No description provided for @noteDrawingToolEraser.
  ///
  /// In de, this message translates to:
  /// **'Radierer'**
  String get noteDrawingToolEraser;

  /// No description provided for @noteDrawingColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get noteDrawingColor;

  /// No description provided for @noteDrawingCustomColor.
  ///
  /// In de, this message translates to:
  /// **'Eigene Farbe'**
  String get noteDrawingCustomColor;

  /// No description provided for @noteDrawingPenSize.
  ///
  /// In de, this message translates to:
  /// **'Stiftgröße'**
  String get noteDrawingPenSize;

  /// No description provided for @noteDrawingHue.
  ///
  /// In de, this message translates to:
  /// **'Farbton'**
  String get noteDrawingHue;

  /// No description provided for @noteDrawingSaturation.
  ///
  /// In de, this message translates to:
  /// **'Sättigung'**
  String get noteDrawingSaturation;

  /// No description provided for @noteDrawingValue.
  ///
  /// In de, this message translates to:
  /// **'Helligkeit'**
  String get noteDrawingValue;

  /// No description provided for @reorderNoteBlock.
  ///
  /// In de, this message translates to:
  /// **'Block verschieben'**
  String get reorderNoteBlock;

  /// No description provided for @noteDrawingUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get noteDrawingUndo;

  /// No description provided for @noteDrawingRedo.
  ///
  /// In de, this message translates to:
  /// **'Wiederholen'**
  String get noteDrawingRedo;

  /// No description provided for @noteDrawingClear.
  ///
  /// In de, this message translates to:
  /// **'Leinwand leeren'**
  String get noteDrawingClear;

  /// No description provided for @noteDrawingSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Zeichnung konnte nicht gespeichert werden.'**
  String get noteDrawingSaveFailed;

  /// No description provided for @noteReplaceImage.
  ///
  /// In de, this message translates to:
  /// **'Bild ersetzen'**
  String get noteReplaceImage;

  /// No description provided for @noteReplaceAction.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen'**
  String get noteReplaceAction;

  /// No description provided for @noteReplaceAnnotatedImageConfirm.
  ///
  /// In de, this message translates to:
  /// **'Wenn du dieses Bild ersetzt, wird seine Annotation entfernt.'**
  String get noteReplaceAnnotatedImageConfirm;

  /// No description provided for @noteImageSourceTitle.
  ///
  /// In de, this message translates to:
  /// **'Bild hinzufügen'**
  String get noteImageSourceTitle;

  /// No description provided for @noteChooseFromGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus Galerie wählen'**
  String get noteChooseFromGallery;

  /// No description provided for @noteTakePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get noteTakePhoto;

  /// No description provided for @noteCameraPermissionDenied.
  ///
  /// In de, this message translates to:
  /// **'Für ein Foto wird Kamerazugriff benötigt.'**
  String get noteCameraPermissionDenied;

  /// No description provided for @noteCameraUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Kamera ist auf diesem Gerät nicht verfügbar.'**
  String get noteCameraUnavailable;

  /// No description provided for @noteAnnotateTitle.
  ///
  /// In de, this message translates to:
  /// **'Annotieren'**
  String get noteAnnotateTitle;

  /// No description provided for @noteAnnotateImage.
  ///
  /// In de, this message translates to:
  /// **'Bild annotieren'**
  String get noteAnnotateImage;

  /// No description provided for @noteEditAnnotation.
  ///
  /// In de, this message translates to:
  /// **'Annotation bearbeiten'**
  String get noteEditAnnotation;

  /// No description provided for @noteClearAnnotations.
  ///
  /// In de, this message translates to:
  /// **'Annotationen löschen'**
  String get noteClearAnnotations;

  /// No description provided for @noteAnnotationSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Annotation konnte nicht gespeichert werden.'**
  String get noteAnnotationSaveFailed;

  /// No description provided for @noteAnnotationHintTouch.
  ///
  /// In de, this message translates to:
  /// **'Mit einem Finger zeichnen · Mit zwei Fingern zoomen und verschieben'**
  String get noteAnnotationHintTouch;

  /// No description provided for @noteAnnotationHintDesktop.
  ///
  /// In de, this message translates to:
  /// **'Ziehen zum Zeichnen · Scrollen zum Zoomen · Leertaste halten und ziehen zum Verschieben'**
  String get noteAnnotationHintDesktop;

  /// No description provided for @noteRemoveAnnotation.
  ///
  /// In de, this message translates to:
  /// **'Annotation entfernen'**
  String get noteRemoveAnnotation;

  /// No description provided for @noteRemoveAnnotationTitle.
  ///
  /// In de, this message translates to:
  /// **'Annotation entfernen?'**
  String get noteRemoveAnnotationTitle;

  /// No description provided for @noteRemoveAnnotationConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Zeichnung über dem Bild wird entfernt. Das Bild selbst bleibt unverändert.'**
  String get noteRemoveAnnotationConfirm;

  /// No description provided for @noteRemoveAnnotatedImageTitle.
  ///
  /// In de, this message translates to:
  /// **'Annotiertes Bild entfernen?'**
  String get noteRemoveAnnotatedImageTitle;

  /// No description provided for @noteRemoveAnnotatedImageConfirm.
  ///
  /// In de, this message translates to:
  /// **'Das Bild und seine Annotation werden entfernt.'**
  String get noteRemoveAnnotatedImageConfirm;

  /// No description provided for @noteRemoveBlock.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get noteRemoveBlock;

  /// No description provided for @hpMaxInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib eine maximale Trefferpunktzahl von 0 oder mehr ein.'**
  String get hpMaxInvalid;

  /// No description provided for @hpValueInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Wert zwischen 0 und der maximalen Trefferpunktzahl ein.'**
  String get hpValueInvalid;

  /// No description provided for @noteCanvasClearConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die gesamte Zeichenfläche leeren? Dies kann nicht rückgängig gemacht werden.'**
  String get noteCanvasClearConfirm;

  /// No description provided for @noteRemoveBlockTitle.
  ///
  /// In de, this message translates to:
  /// **'Diesen Block entfernen?'**
  String get noteRemoveBlockTitle;

  /// No description provided for @noteRemoveBlockConfirm.
  ///
  /// In de, this message translates to:
  /// **'Dieser Block wird dauerhaft aus der Notiz entfernt. Dies kann nicht rückgängig gemacht werden.'**
  String get noteRemoveBlockConfirm;

  /// No description provided for @deleteNoteMediaConfirm.
  ///
  /// In de, this message translates to:
  /// **'\"{title}\" mit {images} Bild(ern) und {drawings} Zeichnung(en) löschen? Dies kann nicht rückgängig gemacht werden.'**
  String deleteNoteMediaConfirm(String title, Object images, Object drawings);

  /// No description provided for @noteImageSize.
  ///
  /// In de, this message translates to:
  /// **'Bildgröße'**
  String get noteImageSize;

  /// No description provided for @noteSizeSmall.
  ///
  /// In de, this message translates to:
  /// **'Klein'**
  String get noteSizeSmall;

  /// No description provided for @noteSizeMedium.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get noteSizeMedium;

  /// No description provided for @noteSizeFull.
  ///
  /// In de, this message translates to:
  /// **'Volle Breite'**
  String get noteSizeFull;

  /// No description provided for @noteEditDrawing.
  ///
  /// In de, this message translates to:
  /// **'Zeichnung bearbeiten'**
  String get noteEditDrawing;

  /// No description provided for @wikiSelect.
  ///
  /// In de, this message translates to:
  /// **'Auswählen'**
  String get wikiSelect;

  /// No description provided for @wikiSelected.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählt'**
  String get wikiSelected;

  /// No description provided for @wikiClearSelection.
  ///
  /// In de, this message translates to:
  /// **'Leeren'**
  String get wikiClearSelection;

  /// No description provided for @wikiSelectedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} ausgewählt'**
  String wikiSelectedCount(Object count);

  /// No description provided for @wikiImportCount.
  ///
  /// In de, this message translates to:
  /// **'{count} {items} importieren'**
  String wikiImportCount(Object count, Object items);

  /// No description provided for @wikiSelectCount.
  ///
  /// In de, this message translates to:
  /// **'{count} {items} auswählen'**
  String wikiSelectCount(Object count, Object items);

  /// No description provided for @wikiImportedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} {items} importiert'**
  String wikiImportedCount(Object count, Object items);

  /// No description provided for @wikiAddedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} {items} hinzugefügt'**
  String wikiAddedCount(Object count, Object items);

  /// No description provided for @wikiVersatile.
  ///
  /// In de, this message translates to:
  /// **'Vielseitig'**
  String get wikiVersatile;

  /// No description provided for @wikiProperties.
  ///
  /// In de, this message translates to:
  /// **'Eigenschaften'**
  String get wikiProperties;

  /// No description provided for @wikiMagicItem.
  ///
  /// In de, this message translates to:
  /// **'Magischer Gegenstand'**
  String get wikiMagicItem;

  /// No description provided for @wikiWeaponType.
  ///
  /// In de, this message translates to:
  /// **'Waffentyp'**
  String get wikiWeaponType;

  /// No description provided for @wikiMelee.
  ///
  /// In de, this message translates to:
  /// **'Nahkampf'**
  String get wikiMelee;

  /// No description provided for @wikiRanged.
  ///
  /// In de, this message translates to:
  /// **'Fernkampf'**
  String get wikiRanged;

  /// No description provided for @wikiImportSpellsTitle.
  ///
  /// In de, this message translates to:
  /// **'Zauber importieren'**
  String get wikiImportSpellsTitle;

  /// No description provided for @wikiImportItemsTitle.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände importieren'**
  String get wikiImportItemsTitle;

  /// No description provided for @wikiImportCreaturesTitle.
  ///
  /// In de, this message translates to:
  /// **'Kreaturen importieren'**
  String get wikiImportCreaturesTitle;

  /// No description provided for @wikiImportWeaponsTitle.
  ///
  /// In de, this message translates to:
  /// **'Waffen importieren'**
  String get wikiImportWeaponsTitle;

  /// No description provided for @wikiImportSpellsFromWiki.
  ///
  /// In de, this message translates to:
  /// **'Zauber aus Wiki importieren'**
  String get wikiImportSpellsFromWiki;

  /// No description provided for @wikiImportWeaponsFromWiki.
  ///
  /// In de, this message translates to:
  /// **'Waffen aus Wiki importieren'**
  String get wikiImportWeaponsFromWiki;

  /// No description provided for @wikiImportItemsFromWiki.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände aus Wiki importieren'**
  String get wikiImportItemsFromWiki;

  /// No description provided for @wikiNewSpell.
  ///
  /// In de, this message translates to:
  /// **'Neuer Zauber'**
  String get wikiNewSpell;

  /// No description provided for @wikiNewWeapon.
  ///
  /// In de, this message translates to:
  /// **'Neue Waffe'**
  String get wikiNewWeapon;

  /// No description provided for @wikiNewItem.
  ///
  /// In de, this message translates to:
  /// **'Neuer Gegenstand'**
  String get wikiNewItem;

  /// No description provided for @wikiCreatorSpellContext.
  ///
  /// In de, this message translates to:
  /// **'Es werden nur {className}-Zauber bis Grad {maxLevel} angezeigt'**
  String wikiCreatorSpellContext(Object className, Object maxLevel);

  /// No description provided for @archiveFormatTitle.
  ///
  /// In de, this message translates to:
  /// **'BonoDND-Archiv'**
  String get archiveFormatTitle;

  /// No description provided for @archiveFormatSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Charakter, Notizen und Medien (.bdnd.zip)'**
  String get archiveFormatSubtitle;

  /// No description provided for @whatsNew.
  ///
  /// In de, this message translates to:
  /// **'Was ist neu'**
  String get whatsNew;

  /// No description provided for @whatsNewSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Das ist neu in dieser Version.'**
  String get whatsNewSubtitle;

  /// No description provided for @whatsNewFeatures.
  ///
  /// In de, this message translates to:
  /// **'Neue Funktionen'**
  String get whatsNewFeatures;

  /// No description provided for @whatsNewImprovements.
  ///
  /// In de, this message translates to:
  /// **'Verbesserungen'**
  String get whatsNewImprovements;

  /// No description provided for @whatsNewFixes.
  ///
  /// In de, this message translates to:
  /// **'Fehlerbehebungen'**
  String get whatsNewFixes;

  /// No description provided for @whatsNewGotIt.
  ///
  /// In de, this message translates to:
  /// **'Verstanden'**
  String get whatsNewGotIt;

  /// No description provided for @whatsNewSettingsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle und frühere Versionen ansehen'**
  String get whatsNewSettingsSubtitle;

  /// No description provided for @creatorStepOf.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String creatorStepOf(Object current, Object total);

  /// No description provided for @creatorSteps.
  ///
  /// In de, this message translates to:
  /// **'Schritte'**
  String get creatorSteps;

  /// No description provided for @creatorBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get creatorBack;

  /// No description provided for @creatorContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get creatorContinue;

  /// No description provided for @creatorSkipForNow.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get creatorSkipForNow;

  /// No description provided for @creatorCreateCharacter.
  ///
  /// In de, this message translates to:
  /// **'Charakter erstellen'**
  String get creatorCreateCharacter;

  /// No description provided for @creatorStepOverviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Erstellungsschritte'**
  String get creatorStepOverviewTitle;

  /// No description provided for @creatorStepCompleted.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen'**
  String get creatorStepCompleted;

  /// No description provided for @creatorStepCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktuell'**
  String get creatorStepCurrent;

  /// No description provided for @creatorStepSkipped.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen'**
  String get creatorStepSkipped;

  /// No description provided for @creatorStepLocked.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht verfügbar'**
  String get creatorStepLocked;

  /// No description provided for @creatorStepIdentity.
  ///
  /// In de, this message translates to:
  /// **'Identität'**
  String get creatorStepIdentity;

  /// No description provided for @creatorStepOrigin.
  ///
  /// In de, this message translates to:
  /// **'Herkunft'**
  String get creatorStepOrigin;

  /// No description provided for @creatorStepFeat.
  ///
  /// In de, this message translates to:
  /// **'Merkmal'**
  String get creatorStepFeat;

  /// No description provided for @creatorStepAbilities.
  ///
  /// In de, this message translates to:
  /// **'Attributwerte'**
  String get creatorStepAbilities;

  /// No description provided for @creatorStepSkills.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten'**
  String get creatorStepSkills;

  /// No description provided for @creatorStepSpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get creatorStepSpells;

  /// No description provided for @creatorStepEquipment.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung'**
  String get creatorStepEquipment;

  /// No description provided for @creatorStepHitPoints.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte'**
  String get creatorStepHitPoints;

  /// No description provided for @creatorStepReview.
  ///
  /// In de, this message translates to:
  /// **'Prüfen & Erstellen'**
  String get creatorStepReview;

  /// No description provided for @creatorOptional.
  ///
  /// In de, this message translates to:
  /// **'Optional'**
  String get creatorOptional;

  /// No description provided for @creatorRequired.
  ///
  /// In de, this message translates to:
  /// **'Erforderlich'**
  String get creatorRequired;

  /// No description provided for @creatorInvalidationTitle.
  ///
  /// In de, this message translates to:
  /// **'Abhängige Auswahlen ersetzen?'**
  String get creatorInvalidationTitle;

  /// No description provided for @creatorInvalidationMessage.
  ///
  /// In de, this message translates to:
  /// **'Durch diese Änderung werden folgende abgeschlossene Schritte geleert:\n{steps}'**
  String creatorInvalidationMessage(Object steps);

  /// No description provided for @creatorReplace.
  ///
  /// In de, this message translates to:
  /// **'Auswahlen ersetzen'**
  String get creatorReplace;

  /// No description provided for @creatorNameTooLong.
  ///
  /// In de, this message translates to:
  /// **'Der Name ist zu lang.'**
  String get creatorNameTooLong;

  /// No description provided for @creatorCharacterExists.
  ///
  /// In de, this message translates to:
  /// **'Ein Charakter mit diesem Namen existiert bereits.'**
  String get creatorCharacterExists;

  /// No description provided for @creatorOriginIntro.
  ///
  /// In de, this message translates to:
  /// **'Wähle die Grundlage deines Charakters. Alle Quellenbücher können kombiniert werden.'**
  String get creatorOriginIntro;

  /// No description provided for @creatorChange.
  ///
  /// In de, this message translates to:
  /// **'Ändern'**
  String get creatorChange;

  /// No description provided for @creatorChoose.
  ///
  /// In de, this message translates to:
  /// **'Wählen'**
  String get creatorChoose;

  /// No description provided for @creatorSelected.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählt'**
  String get creatorSelected;

  /// No description provided for @creatorOriginRuleNote.
  ///
  /// In de, this message translates to:
  /// **'Hintergrundboni aus 2024 ersetzen feste Volksboni aus älteren Regeln.'**
  String get creatorOriginRuleNote;

  /// No description provided for @creatorFeatOptionalHint.
  ///
  /// In de, this message translates to:
  /// **'Du kannst diesen Schritt überspringen. Merkmale aus allen Quellenbüchern werden unterstützt.'**
  String get creatorFeatOptionalHint;

  /// No description provided for @creatorRemoveFeat.
  ///
  /// In de, this message translates to:
  /// **'Merkmal entfernen'**
  String get creatorRemoveFeat;

  /// No description provided for @creatorManualChecklist.
  ///
  /// In de, this message translates to:
  /// **'Manuell klären'**
  String get creatorManualChecklist;

  /// No description provided for @creatorManualChecklistHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Effekte sind nicht automatisiert. Kläre sie mit deiner Gruppe; sie blockieren die Erstellung nicht.'**
  String get creatorManualChecklistHint;

  /// No description provided for @creatorManualResolved.
  ///
  /// In de, this message translates to:
  /// **'Geklärt'**
  String get creatorManualResolved;

  /// No description provided for @creatorAbilityMethod.
  ///
  /// In de, this message translates to:
  /// **'Methode'**
  String get creatorAbilityMethod;

  /// No description provided for @creatorBaseScore.
  ///
  /// In de, this message translates to:
  /// **'Basis'**
  String get creatorBaseScore;

  /// No description provided for @creatorBonusColumn.
  ///
  /// In de, this message translates to:
  /// **'Bonus'**
  String get creatorBonusColumn;

  /// No description provided for @creatorTotalScore.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get creatorTotalScore;

  /// No description provided for @creatorModifier.
  ///
  /// In de, this message translates to:
  /// **'Modifikator'**
  String get creatorModifier;

  /// No description provided for @creatorAbilityOriginBonuses.
  ///
  /// In de, this message translates to:
  /// **'Boni durch {source}'**
  String creatorAbilityOriginBonuses(Object source);

  /// No description provided for @creatorCustomizeBonuses.
  ///
  /// In de, this message translates to:
  /// **'Boni anpassen'**
  String get creatorCustomizeBonuses;

  /// No description provided for @creatorCustomizeHint.
  ///
  /// In de, this message translates to:
  /// **'Die gleichen Bonuswerte beliebigen Attributen zuweisen.'**
  String get creatorCustomizeHint;

  /// No description provided for @creatorBonusPattern.
  ///
  /// In de, this message translates to:
  /// **'Bonusaufteilung'**
  String get creatorBonusPattern;

  /// No description provided for @creatorBonusPatternPlusTwoPlusOne.
  ///
  /// In de, this message translates to:
  /// **'+2 / +1'**
  String get creatorBonusPatternPlusTwoPlusOne;

  /// No description provided for @creatorBonusPatternThreePlusOne.
  ///
  /// In de, this message translates to:
  /// **'+1 / +1 / +1'**
  String get creatorBonusPatternThreePlusOne;

  /// No description provided for @creatorBonusSlot.
  ///
  /// In de, this message translates to:
  /// **'+{amount}'**
  String creatorBonusSlot(Object amount);

  /// No description provided for @creatorFeatBonuses.
  ///
  /// In de, this message translates to:
  /// **'Attributserhöhungen durch {feat}'**
  String creatorFeatBonuses(Object feat);

  /// No description provided for @creatorAbilityStandardInvalid.
  ///
  /// In de, this message translates to:
  /// **'Ordne die sechs Standardwerte genau einmal zu.'**
  String get creatorAbilityStandardInvalid;

  /// No description provided for @creatorAbilityPointBuyInvalid.
  ///
  /// In de, this message translates to:
  /// **'Attributwerte müssen zwischen 8 und 15 liegen und höchstens 27 Punkte verbrauchen.'**
  String get creatorAbilityPointBuyInvalid;

  /// No description provided for @creatorAbilityRolledInvalid.
  ///
  /// In de, this message translates to:
  /// **'Würfle sechs Werte und ordne jeden einem anderen Attribut zu.'**
  String get creatorAbilityRolledInvalid;

  /// No description provided for @creatorAbilityCustomInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib für jedes Attribut eine ganze Zahl von 3 bis 18 ein.'**
  String get creatorAbilityCustomInvalid;

  /// No description provided for @creatorAbilityBonusAssignmentsRequired.
  ///
  /// In de, this message translates to:
  /// **'Ordne jeden Herkunftsbonus einem anderen Attribut zu.'**
  String get creatorAbilityBonusAssignmentsRequired;

  /// No description provided for @creatorAbilityFeatBonusesRequired.
  ///
  /// In de, this message translates to:
  /// **'Ordne jede Attributserhöhung durch Merkmale einem anderen Attribut zu.'**
  String get creatorAbilityFeatBonusesRequired;

  /// No description provided for @creatorClassSkillChoices.
  ///
  /// In de, this message translates to:
  /// **'Klassen-Fertigkeitsauswahl'**
  String get creatorClassSkillChoices;

  /// No description provided for @creatorChooseRemaining.
  ///
  /// In de, this message translates to:
  /// **'{remaining} von {total} übrig'**
  String creatorChooseRemaining(Object remaining, Object total);

  /// No description provided for @creatorAutoGranted.
  ///
  /// In de, this message translates to:
  /// **'Automatisch erhalten'**
  String get creatorAutoGranted;

  /// No description provided for @creatorGrantedProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Übungen durch Spezies, Hintergrund und Merkmale'**
  String get creatorGrantedProficiencies;

  /// No description provided for @creatorChooseOptions.
  ///
  /// In de, this message translates to:
  /// **'{count} wählen: {label}'**
  String creatorChooseOptions(Object count, Object label);

  /// No description provided for @creatorExpertise.
  ///
  /// In de, this message translates to:
  /// **'Expertise'**
  String get creatorExpertise;

  /// No description provided for @creatorOtherProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Weitere Übungen'**
  String get creatorOtherProficiencies;

  /// No description provided for @creatorSelectOptionsTitle.
  ///
  /// In de, this message translates to:
  /// **'{count} auswählen'**
  String creatorSelectOptionsTitle(Object count);

  /// No description provided for @creatorSelectedCount.
  ///
  /// In de, this message translates to:
  /// **'{selected} / {count} ausgewählt'**
  String creatorSelectedCount(Object selected, Object count);

  /// No description provided for @creatorNoChoicesNeeded.
  ///
  /// In de, this message translates to:
  /// **'Keine weiteren Auswahlen nötig.'**
  String get creatorNoChoicesNeeded;

  /// No description provided for @creatorSkillsRequiredHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle die volle Anzahl der Klassenfertigkeiten und schließe jede gewährte Auswahl ab.'**
  String get creatorSkillsRequiredHint;

  /// No description provided for @creatorToolProficiency.
  ///
  /// In de, this message translates to:
  /// **'Werkzeuge'**
  String get creatorToolProficiency;

  /// No description provided for @creatorLanguageProficiency.
  ///
  /// In de, this message translates to:
  /// **'Sprachen'**
  String get creatorLanguageProficiency;

  /// No description provided for @creatorArmorProficiency.
  ///
  /// In de, this message translates to:
  /// **'Rüstungen'**
  String get creatorArmorProficiency;

  /// No description provided for @creatorWeaponProficiency.
  ///
  /// In de, this message translates to:
  /// **'Waffen'**
  String get creatorWeaponProficiency;

  /// No description provided for @creatorSavingThrowProficiency.
  ///
  /// In de, this message translates to:
  /// **'Rettungswürfe'**
  String get creatorSavingThrowProficiency;

  /// No description provided for @creatorSkills.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten'**
  String get creatorSkills;

  /// No description provided for @creatorSpellsIntro.
  ///
  /// In de, this message translates to:
  /// **'Wähle die Zauber, die dein Charakter jetzt wirken kann. Die Anzahl ergibt sich aus Klasse, Merkmalen, Spezies und Hintergrund.'**
  String get creatorSpellsIntro;

  /// No description provided for @creatorChangeSpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber ändern'**
  String get creatorChangeSpells;

  /// No description provided for @creatorNoEligibleSpells.
  ///
  /// In de, this message translates to:
  /// **'Keine passenden Zauber gefunden.'**
  String get creatorNoEligibleSpells;

  /// No description provided for @creatorBackToReview.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Zusammenfassung'**
  String get creatorBackToReview;

  /// No description provided for @creatorSpellNoEligibleData.
  ///
  /// In de, this message translates to:
  /// **'Das Kompendium enthält keine passenden Zauber für diese Anforderung. Du kannst ohne Zauberauswahl fortfahren.'**
  String get creatorSpellNoEligibleData;

  /// No description provided for @creatorChangeClass.
  ///
  /// In de, this message translates to:
  /// **'Klasse ändern'**
  String get creatorChangeClass;

  /// No description provided for @creatorSkipSpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber überspringen'**
  String get creatorSkipSpells;

  /// No description provided for @creatorSpellGrantVariant.
  ///
  /// In de, this message translates to:
  /// **'Zauberliste'**
  String get creatorSpellGrantVariant;

  /// No description provided for @creatorSpellAbilityChoice.
  ///
  /// In de, this message translates to:
  /// **'Zauberattribut'**
  String get creatorSpellAbilityChoice;

  /// No description provided for @creatorSpellQuotaPrepared.
  ///
  /// In de, this message translates to:
  /// **'Vorbereitete Zauber'**
  String get creatorSpellQuotaPrepared;

  /// No description provided for @creatorSpellQuotaKnown.
  ///
  /// In de, this message translates to:
  /// **'Bekannte Zauber'**
  String get creatorSpellQuotaKnown;

  /// No description provided for @creatorSpellQuotaCantrips.
  ///
  /// In de, this message translates to:
  /// **'Zaubertricks'**
  String get creatorSpellQuotaCantrips;

  /// No description provided for @creatorSpellQuotaSpells.
  ///
  /// In de, this message translates to:
  /// **'Zauber'**
  String get creatorSpellQuotaSpells;

  /// No description provided for @creatorSpellQuotaLevel.
  ///
  /// In de, this message translates to:
  /// **'Zauber Grad {level}'**
  String creatorSpellQuotaLevel(Object level);

  /// No description provided for @creatorSpellQuotaFrequencyDaily.
  ///
  /// In de, this message translates to:
  /// **'Einmal pro lange Rast wirkbar'**
  String get creatorSpellQuotaFrequencyDaily;

  /// No description provided for @creatorSpellQuotaNoteFallback.
  ///
  /// In de, this message translates to:
  /// **'Das Kompendium enthält keine genaue Anzahl für diese Klasse. Wähle mindestens einen passenden Zauber.'**
  String get creatorSpellQuotaNoteFallback;

  /// No description provided for @creatorSpellSelectedCount.
  ///
  /// In de, this message translates to:
  /// **'{selected} ausgewählt'**
  String creatorSpellSelectedCount(Object selected);

  /// No description provided for @creatorSpellCountError.
  ///
  /// In de, this message translates to:
  /// **'Wähle genau {count}.'**
  String creatorSpellCountError(Object count);

  /// No description provided for @creatorSpellMinError.
  ///
  /// In de, this message translates to:
  /// **'Wähle mindestens einen.'**
  String get creatorSpellMinError;

  /// No description provided for @creatorSpellRequiredHint.
  ///
  /// In de, this message translates to:
  /// **'Vervollständige jede Zauberquelle, bevor du fortfährst.'**
  String get creatorSpellRequiredHint;

  /// No description provided for @creatorEquipmentOptionalHint.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung ist optional. Wähle ein vorgeschlagenes Paket, füge Gegenstände manuell hinzu oder überspringe den Schritt.'**
  String get creatorEquipmentOptionalHint;

  /// No description provided for @creatorLoadoutSuggestions.
  ///
  /// In de, this message translates to:
  /// **'Vorgeschlagene Ausrüstungspakete'**
  String get creatorLoadoutSuggestions;

  /// No description provided for @creatorNoLoadoutSuggestions.
  ///
  /// In de, this message translates to:
  /// **'Für die aktuelle Herkunft ist keine strukturierte Startausrüstung verfügbar.'**
  String get creatorNoLoadoutSuggestions;

  /// No description provided for @creatorNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get creatorNone;

  /// No description provided for @creatorQuantity.
  ///
  /// In de, this message translates to:
  /// **'Anz. {quantity}'**
  String creatorQuantity(Object quantity);

  /// No description provided for @creatorCurrencySummary.
  ///
  /// In de, this message translates to:
  /// **'{gp} GM, {sp} SM, {cp} KM'**
  String creatorCurrencySummary(Object gp, Object sp, Object cp);

  /// No description provided for @creatorFlexibleCount.
  ///
  /// In de, this message translates to:
  /// **'{label} ×{count}'**
  String creatorFlexibleCount(Object label, Object count);

  /// No description provided for @creatorChooseFlexible.
  ///
  /// In de, this message translates to:
  /// **'Wählen'**
  String get creatorChooseFlexible;

  /// No description provided for @creatorFlexibleIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Wähle genau {count} für: {label}'**
  String creatorFlexibleIncomplete(Object count, Object label);

  /// No description provided for @creatorManualItems.
  ///
  /// In de, this message translates to:
  /// **'Manuelle Gegenstände'**
  String get creatorManualItems;

  /// No description provided for @creatorNoManualItems.
  ///
  /// In de, this message translates to:
  /// **'Noch keine manuellen Gegenstände ausgewählt.'**
  String get creatorNoManualItems;

  /// No description provided for @creatorAddItems.
  ///
  /// In de, this message translates to:
  /// **'Gegenstände hinzufügen'**
  String get creatorAddItems;

  /// No description provided for @creatorChangeItems.
  ///
  /// In de, this message translates to:
  /// **'Manuelle Gegenstände ändern'**
  String get creatorChangeItems;

  /// No description provided for @creatorLoadoutManaged.
  ///
  /// In de, this message translates to:
  /// **'Durch das gewählte Paket enthalten'**
  String get creatorLoadoutManaged;

  /// No description provided for @creatorStartingCurrency.
  ///
  /// In de, this message translates to:
  /// **'Startgeld'**
  String get creatorStartingCurrency;

  /// No description provided for @creatorRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get creatorRemove;

  /// No description provided for @creatorHpHint.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte werden aus Trefferwürfel der Klasse, Stufe und Konstitutionsmodifikator berechnet.'**
  String get creatorHpHint;

  /// No description provided for @creatorConModifier.
  ///
  /// In de, this message translates to:
  /// **'Konstitutionsmodifikator'**
  String get creatorConModifier;

  /// No description provided for @creatorHpPerLevel.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte pro Stufe'**
  String get creatorHpPerLevel;

  /// No description provided for @creatorHpRoll.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte würfeln'**
  String get creatorHpRoll;

  /// No description provided for @creatorHpCustomHint.
  ///
  /// In de, this message translates to:
  /// **'Gesamte Trefferpunkte eingeben'**
  String get creatorHpCustomHint;

  /// No description provided for @creatorHpCustomInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Wert größer als null ein.'**
  String get creatorHpCustomInvalid;

  /// No description provided for @creatorHpRollInvalid.
  ///
  /// In de, this message translates to:
  /// **'Würfle die Trefferpunkte, bevor du fortfährst.'**
  String get creatorHpRollInvalid;

  /// No description provided for @creatorHpInvalid.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte müssen größer als null sein.'**
  String get creatorHpInvalid;

  /// No description provided for @creatorReviewIntro.
  ///
  /// In de, this message translates to:
  /// **'Prüfe jede Auswahl, bevor du den Charakter erstellst.'**
  String get creatorReviewIntro;

  /// No description provided for @creatorNoSelection.
  ///
  /// In de, this message translates to:
  /// **'Nicht ausgewählt'**
  String get creatorNoSelection;

  /// No description provided for @creatorFinalStats.
  ///
  /// In de, this message translates to:
  /// **'Endwerte'**
  String get creatorFinalStats;

  /// No description provided for @creatorHPValue.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte'**
  String get creatorHPValue;

  /// No description provided for @creatorHitDieValue.
  ///
  /// In de, this message translates to:
  /// **'Trefferwürfel d{faces}'**
  String creatorHitDieValue(Object faces);

  /// No description provided for @creatorFeatsSummary.
  ///
  /// In de, this message translates to:
  /// **'Merkmale & Klassenmerkmale'**
  String get creatorFeatsSummary;

  /// No description provided for @creatorBackgroundFeat.
  ///
  /// In de, this message translates to:
  /// **'Hintergrundmerkmal'**
  String get creatorBackgroundFeat;

  /// No description provided for @creatorSaving.
  ///
  /// In de, this message translates to:
  /// **'Charakter wird erstellt…'**
  String get creatorSaving;

  /// No description provided for @creatorSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Charakter konnte nicht gespeichert werden. Es wurde nichts erstellt.'**
  String get creatorSaveFailed;

  /// No description provided for @creatorFeatPicker.
  ///
  /// In de, this message translates to:
  /// **'Merkmal wählen'**
  String get creatorFeatPicker;

  /// No description provided for @creatorSpellPickerBanner.
  ///
  /// In de, this message translates to:
  /// **'Wähle {count} für {label}'**
  String creatorSpellPickerBanner(Object count, Object label);

  /// No description provided for @creatorSpellPickerUncapped.
  ///
  /// In de, this message translates to:
  /// **'Wähle einen oder mehrere für {label}'**
  String creatorSpellPickerUncapped(Object label);

  /// No description provided for @creatorEquipmentPickerBanner.
  ///
  /// In de, this message translates to:
  /// **'Auswahl für {label}'**
  String creatorEquipmentPickerBanner(Object label);

  /// No description provided for @creatorRemoveItem.
  ///
  /// In de, this message translates to:
  /// **'Gegenstand entfernen'**
  String get creatorRemoveItem;

  /// No description provided for @creatorSubtitle.
  ///
  /// In de, this message translates to:
  /// **'{step} · {current} von {total}'**
  String creatorSubtitle(Object step, Object current, Object total);

  /// No description provided for @creatorLevelOption.
  ///
  /// In de, this message translates to:
  /// **'Stufe {level}'**
  String creatorLevelOption(Object level);

  /// No description provided for @creatorLevelShort.
  ///
  /// In de, this message translates to:
  /// **'Stufe {level}'**
  String creatorLevelShort(Object level);

  /// No description provided for @creatorRequiredSummary.
  ///
  /// In de, this message translates to:
  /// **'Erforderlich'**
  String get creatorRequiredSummary;

  /// No description provided for @creatorSkippedSummary.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen'**
  String get creatorSkippedSummary;

  /// No description provided for @creatorNoSpellsSelected.
  ///
  /// In de, this message translates to:
  /// **'Keine Zauber ausgewählt'**
  String get creatorNoSpellsSelected;

  /// No description provided for @creatorNoEquipmentSelected.
  ///
  /// In de, this message translates to:
  /// **'Keine Ausrüstung ausgewählt'**
  String get creatorNoEquipmentSelected;

  /// No description provided for @creatorTotalSpells.
  ///
  /// In de, this message translates to:
  /// **'{count} Zauber'**
  String creatorTotalSpells(Object count);

  /// No description provided for @creatorWillBeSkipped.
  ///
  /// In de, this message translates to:
  /// **'Dieser optionale Schritt wird übersprungen.'**
  String get creatorWillBeSkipped;

  /// No description provided for @creatorSpellDuplicateError.
  ///
  /// In de, this message translates to:
  /// **'Wähle unterschiedliche Zauber; zwei Editionen desselben Zaubers zählen nur einmal.'**
  String get creatorSpellDuplicateError;

  /// No description provided for @creatorSpellEligibleNone.
  ///
  /// In de, this message translates to:
  /// **'{eligible} verfügbar · keine ausgewählt'**
  String creatorSpellEligibleNone(Object eligible);

  /// No description provided for @wikiDescriptionMatches.
  ///
  /// In de, this message translates to:
  /// **'Keine Namensübereinstimmung – zeige Treffer aus Beschreibungen'**
  String get wikiDescriptionMatches;

  /// No description provided for @rollTrayTitle.
  ///
  /// In de, this message translates to:
  /// **'Würfelbecher'**
  String get rollTrayTitle;

  /// No description provided for @rollTraySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Echte Würfe, automatisch in der Historie gespeichert'**
  String get rollTraySubtitle;

  /// No description provided for @rollContextCustom.
  ///
  /// In de, this message translates to:
  /// **'Freier Wurf'**
  String get rollContextCustom;

  /// No description provided for @rollContextAbilityCheck.
  ///
  /// In de, this message translates to:
  /// **'Attributsprobe'**
  String get rollContextAbilityCheck;

  /// No description provided for @rollContextSavingThrow.
  ///
  /// In de, this message translates to:
  /// **'Rettungswurf'**
  String get rollContextSavingThrow;

  /// No description provided for @rollContextSkillCheck.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeitsprobe'**
  String get rollContextSkillCheck;

  /// No description provided for @rollContextInitiative.
  ///
  /// In de, this message translates to:
  /// **'Initiative'**
  String get rollContextInitiative;

  /// No description provided for @rollContextWeaponAttack.
  ///
  /// In de, this message translates to:
  /// **'Waffenangriff'**
  String get rollContextWeaponAttack;

  /// No description provided for @rollContextWeaponDamage.
  ///
  /// In de, this message translates to:
  /// **'Waffenschaden'**
  String get rollContextWeaponDamage;

  /// No description provided for @rollContextSpellAttack.
  ///
  /// In de, this message translates to:
  /// **'Zauberangriff'**
  String get rollContextSpellAttack;

  /// No description provided for @rollContextSpellDamage.
  ///
  /// In de, this message translates to:
  /// **'Zauberschaden'**
  String get rollContextSpellDamage;

  /// No description provided for @rollPoolTitle.
  ///
  /// In de, this message translates to:
  /// **'Würfelpool zusammenstellen'**
  String get rollPoolTitle;

  /// No description provided for @rollPoolHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf Würfel zum Hinzufügen und passe dann Anzahl und Modifikator an.'**
  String get rollPoolHint;

  /// No description provided for @rollReset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get rollReset;

  /// No description provided for @rollModifierLabel.
  ///
  /// In de, this message translates to:
  /// **'Modifikator'**
  String get rollModifierLabel;

  /// No description provided for @rollModeLabel.
  ///
  /// In de, this message translates to:
  /// **'Wurfmodus'**
  String get rollModeLabel;

  /// No description provided for @rollNormal.
  ///
  /// In de, this message translates to:
  /// **'Normal'**
  String get rollNormal;

  /// No description provided for @rollAdvantage.
  ///
  /// In de, this message translates to:
  /// **'Vorteil'**
  String get rollAdvantage;

  /// No description provided for @rollDisadvantage.
  ///
  /// In de, this message translates to:
  /// **'Nachteil'**
  String get rollDisadvantage;

  /// No description provided for @rollModeHint.
  ///
  /// In de, this message translates to:
  /// **'Vorteil und Nachteil benötigen genau einen W20 und gelten nur für W20-Proben oder Angriffe.'**
  String get rollModeHint;

  /// No description provided for @rollAdjustmentsTitle.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Wurf anpassen'**
  String get rollAdjustmentsTitle;

  /// No description provided for @rollAdjustmentsHint.
  ///
  /// In de, this message translates to:
  /// **'Vorübergehender Modifikator oder Bonuszusatzwürfel wie Segnen. Der Charakterbogen bleibt unverändert.'**
  String get rollAdjustmentsHint;

  /// No description provided for @rollSituationalModifier.
  ///
  /// In de, this message translates to:
  /// **'Situationsmodifikator'**
  String get rollSituationalModifier;

  /// No description provided for @rollBonusDice.
  ///
  /// In de, this message translates to:
  /// **'Bonuszusatzwürfel'**
  String get rollBonusDice;

  /// No description provided for @rollClearAdjustments.
  ///
  /// In de, this message translates to:
  /// **'Leeren'**
  String get rollClearAdjustments;

  /// No description provided for @rollActionAttack.
  ///
  /// In de, this message translates to:
  /// **'Angriff'**
  String get rollActionAttack;

  /// No description provided for @rollActionDamage.
  ///
  /// In de, this message translates to:
  /// **'Schaden'**
  String get rollActionDamage;

  /// No description provided for @rollSpellAttackAction.
  ///
  /// In de, this message translates to:
  /// **'Zauberangriff'**
  String get rollSpellAttackAction;

  /// No description provided for @rollSpellDamageAction.
  ///
  /// In de, this message translates to:
  /// **'Schaden / Heilung'**
  String get rollSpellDamageAction;

  /// No description provided for @rollSetupTitle.
  ///
  /// In de, this message translates to:
  /// **'Wurfeinstellungen'**
  String get rollSetupTitle;

  /// No description provided for @rollSetupAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Automatisch aus Eintragsdaten'**
  String get rollSetupAutomatic;

  /// No description provided for @rollSetupResetAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Auf Automatik zurücksetzen'**
  String get rollSetupResetAutomatic;

  /// No description provided for @rollSetupSaved.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Eintrag gespeichert'**
  String get rollSetupSaved;

  /// No description provided for @rollSetupUnsaved.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht gespeichert'**
  String get rollSetupUnsaved;

  /// No description provided for @rollSetupTemporary.
  ///
  /// In de, this message translates to:
  /// **'Vorübergehend (schreibgeschützte Quelle)'**
  String get rollSetupTemporary;

  /// No description provided for @rollSetupSave.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen speichern'**
  String get rollSetupSave;

  /// No description provided for @rollWeaponOneHanded.
  ///
  /// In de, this message translates to:
  /// **'Einhändig'**
  String get rollWeaponOneHanded;

  /// No description provided for @rollWeaponTwoHanded.
  ///
  /// In de, this message translates to:
  /// **'Zweihändig'**
  String get rollWeaponTwoHanded;

  /// No description provided for @rollSpellCastLevel.
  ///
  /// In de, this message translates to:
  /// **'Zaubergrad'**
  String get rollSpellCastLevel;

  /// No description provided for @rollSpellSaveHint.
  ///
  /// In de, this message translates to:
  /// **'Rettungswurf {saves} · SG {dc}'**
  String rollSpellSaveHint(Object saves, Object dc);

  /// No description provided for @rollSetupAttackAbility.
  ///
  /// In de, this message translates to:
  /// **'Angriffsattribut'**
  String get rollSetupAttackAbility;

  /// No description provided for @rollSetupDamageAbility.
  ///
  /// In de, this message translates to:
  /// **'Schadensattribut'**
  String get rollSetupDamageAbility;

  /// No description provided for @rollSetupNone.
  ///
  /// In de, this message translates to:
  /// **'Keines'**
  String get rollSetupNone;

  /// No description provided for @rollSetupProficient.
  ///
  /// In de, this message translates to:
  /// **'Übungsbonus hinzufügen'**
  String get rollSetupProficient;

  /// No description provided for @rollSetupAttackBonus.
  ///
  /// In de, this message translates to:
  /// **'Fester Angriffsbonus'**
  String get rollSetupAttackBonus;

  /// No description provided for @rollSetupDamageBonus.
  ///
  /// In de, this message translates to:
  /// **'Fester Schadensmodifikator'**
  String get rollSetupDamageBonus;

  /// No description provided for @rollSetupDamageDice.
  ///
  /// In de, this message translates to:
  /// **'Schadenswürfel'**
  String get rollSetupDamageDice;

  /// No description provided for @rollSetupAttackEnabled.
  ///
  /// In de, this message translates to:
  /// **'Dieser Zauber hat einen Angriffswurf'**
  String get rollSetupAttackEnabled;

  /// No description provided for @rollSetupDamageEnabled.
  ///
  /// In de, this message translates to:
  /// **'Dieser Zauber hat einen Schadens- oder Heilungswurf'**
  String get rollSetupDamageEnabled;

  /// No description provided for @rollSetupRequired.
  ///
  /// In de, this message translates to:
  /// **'Aktiviere einen Zauberangriff oder lege Schadenswürfel fest, bevor du würfelst.'**
  String get rollSetupRequired;

  /// No description provided for @rollSetupDamageRequired.
  ///
  /// In de, this message translates to:
  /// **'Füge in den Wurfeinstellungen Schadenswürfel hinzu, bevor du würfelst.'**
  String get rollSetupDamageRequired;

  /// No description provided for @rollRollButton.
  ///
  /// In de, this message translates to:
  /// **'Würfeln'**
  String get rollRollButton;

  /// No description provided for @rollRolling.
  ///
  /// In de, this message translates to:
  /// **'Wird gewürfelt…'**
  String get rollRolling;

  /// No description provided for @rollEmptyPool.
  ///
  /// In de, this message translates to:
  /// **'Wähle mindestens einen Würfel aus.'**
  String get rollEmptyPool;

  /// No description provided for @rollSelectAction.
  ///
  /// In de, this message translates to:
  /// **'Wurf'**
  String get rollSelectAction;

  /// No description provided for @rollStageEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Bereit für den nächsten Wurf'**
  String get rollStageEmptyTitle;

  /// No description provided for @rollStageEmptyBody.
  ///
  /// In de, this message translates to:
  /// **'Füge oben Würfel hinzu und tippe auf Würfeln. Einzelergebnisse und Gesamtsumme erscheinen hier.'**
  String get rollStageEmptyBody;

  /// No description provided for @rollStageEmptyConfiguredBody.
  ///
  /// In de, this message translates to:
  /// **'Prüfe die Optionen oben und tippe auf Würfeln. Ergebnis und Aufschlüsselung erscheinen hier.'**
  String get rollStageEmptyConfiguredBody;

  /// No description provided for @rollTotal.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get rollTotal;

  /// No description provided for @rollKept.
  ///
  /// In de, this message translates to:
  /// **'behalten'**
  String get rollKept;

  /// No description provided for @rollDropped.
  ///
  /// In de, this message translates to:
  /// **'verworfen'**
  String get rollDropped;

  /// No description provided for @rollCriticalHit.
  ///
  /// In de, this message translates to:
  /// **'Kritischer Treffer'**
  String get rollCriticalHit;

  /// No description provided for @rollCriticalMiss.
  ///
  /// In de, this message translates to:
  /// **'Kritischer Fehlschlag'**
  String get rollCriticalMiss;

  /// No description provided for @rollNatural20.
  ///
  /// In de, this message translates to:
  /// **'Natürliche 20'**
  String get rollNatural20;

  /// No description provided for @rollNatural1.
  ///
  /// In de, this message translates to:
  /// **'Natürliche 1'**
  String get rollNatural1;

  /// No description provided for @rollCriticalDamage.
  ///
  /// In de, this message translates to:
  /// **'Kritischer Schaden'**
  String get rollCriticalDamage;

  /// No description provided for @rollRollCriticalDamage.
  ///
  /// In de, this message translates to:
  /// **'Kritischen Schaden würfeln'**
  String get rollRollCriticalDamage;

  /// No description provided for @rollRepeatRoll.
  ///
  /// In de, this message translates to:
  /// **'Wurf wiederholen'**
  String get rollRepeatRoll;

  /// No description provided for @rollPreviousRolls.
  ///
  /// In de, this message translates to:
  /// **'Frühere Würfe'**
  String get rollPreviousRolls;

  /// No description provided for @rollFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get rollFilterAll;

  /// No description provided for @rollFilterCharacter.
  ///
  /// In de, this message translates to:
  /// **'Dieser Charakter'**
  String get rollFilterCharacter;

  /// No description provided for @rollFilterSession.
  ///
  /// In de, this message translates to:
  /// **'Diese Sitzung'**
  String get rollFilterSession;

  /// No description provided for @rollClearHistory.
  ///
  /// In de, this message translates to:
  /// **'Wurfhistorie löschen'**
  String get rollClearHistory;

  /// No description provided for @rollClearHistoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Wurfhistorie löschen?'**
  String get rollClearHistoryTitle;

  /// No description provided for @rollClearHistoryMessage.
  ///
  /// In de, this message translates to:
  /// **'{count} Wurf/Würfe aus dem aktiven Historienfilter entfernen? Dies kann nicht rückgängig gemacht werden.'**
  String rollClearHistoryMessage(Object count);

  /// No description provided for @rollClearHistoryConfirm.
  ///
  /// In de, this message translates to:
  /// **'Historie löschen'**
  String get rollClearHistoryConfirm;

  /// No description provided for @rollClearAllHistoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Gesamte Wurfhistorie löschen?'**
  String get rollClearAllHistoryTitle;

  /// No description provided for @rollClearAllHistoryMessage.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Wurf/Würfe für alle Charaktere und Sitzungen löschen? Dies kann nicht rückgängig gemacht werden.'**
  String rollClearAllHistoryMessage(Object count);

  /// No description provided for @rollClearCharacterHistoryMessage.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Wurf/Würfe dieses Charakters löschen? Dies kann nicht rückgängig gemacht werden.'**
  String rollClearCharacterHistoryMessage(Object count);

  /// No description provided for @rollClearSessionHistoryMessage.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Wurf/Würfe dieser Sitzung löschen? Dies kann nicht rückgängig gemacht werden.'**
  String rollClearSessionHistoryMessage(Object count);

  /// No description provided for @rollClearAllHistoryConfirm.
  ///
  /// In de, this message translates to:
  /// **'Gesamte Historie löschen'**
  String get rollClearAllHistoryConfirm;

  /// No description provided for @rollResultAnnouncement.
  ///
  /// In de, this message translates to:
  /// **'Wurfergebnis: {context}, Gesamt {total}'**
  String rollResultAnnouncement(Object context, Object total);

  /// No description provided for @rollLoadOlder.
  ///
  /// In de, this message translates to:
  /// **'Ältere Würfe laden'**
  String get rollLoadOlder;

  /// No description provided for @rollLoadingOlder.
  ///
  /// In de, this message translates to:
  /// **'Ältere Würfe werden geladen...'**
  String get rollLoadingOlder;

  /// No description provided for @rollHistoryEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Würfe vorhanden'**
  String get rollHistoryEmpty;

  /// No description provided for @rollHistoryEmptyHint.
  ///
  /// In de, this message translates to:
  /// **'Jeder Wurf wird automatisch gespeichert.'**
  String get rollHistoryEmptyHint;

  /// No description provided for @rollHistoryLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Wurfhistorie konnte nicht geladen werden.'**
  String get rollHistoryLoadFailed;

  /// No description provided for @rollNoEarlierRolls.
  ///
  /// In de, this message translates to:
  /// **'Keine früheren Würfe in dieser Ansicht.'**
  String get rollNoEarlierRolls;

  /// No description provided for @rollSourceProficiency.
  ///
  /// In de, this message translates to:
  /// **'Übung'**
  String get rollSourceProficiency;

  /// No description provided for @rollSourceExpertise.
  ///
  /// In de, this message translates to:
  /// **'Expertise'**
  String get rollSourceExpertise;

  /// No description provided for @rollSourceJack.
  ///
  /// In de, this message translates to:
  /// **'Alleskönner'**
  String get rollSourceJack;

  /// No description provided for @rollSourceSituational.
  ///
  /// In de, this message translates to:
  /// **'Situation'**
  String get rollSourceSituational;

  /// No description provided for @rollSourceWeaponBonus.
  ///
  /// In de, this message translates to:
  /// **'Waffenbonus'**
  String get rollSourceWeaponBonus;

  /// No description provided for @rollSourceSpellAttack.
  ///
  /// In de, this message translates to:
  /// **'Zauberangriff'**
  String get rollSourceSpellAttack;

  /// No description provided for @rollSourceDamageBonus.
  ///
  /// In de, this message translates to:
  /// **'Schadensbonus'**
  String get rollSourceDamageBonus;

  /// No description provided for @rollSourceInitiative.
  ///
  /// In de, this message translates to:
  /// **'Initiative'**
  String get rollSourceInitiative;

  /// No description provided for @rollSourceInitiativeBonus.
  ///
  /// In de, this message translates to:
  /// **'Initiativebonus'**
  String get rollSourceInitiativeBonus;

  /// No description provided for @rollSourceFoundryTotal.
  ///
  /// In de, this message translates to:
  /// **'Gesamtbonus'**
  String get rollSourceFoundryTotal;

  /// No description provided for @rollSourceSkill.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeitsbonus'**
  String get rollSourceSkill;

  /// No description provided for @rollSourceModifier.
  ///
  /// In de, this message translates to:
  /// **'Modifikator'**
  String get rollSourceModifier;

  /// No description provided for @rollSourceBonus.
  ///
  /// In de, this message translates to:
  /// **'Bonus'**
  String get rollSourceBonus;

  /// No description provided for @rollSourceOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get rollSourceOther;

  /// No description provided for @rollBonusDiceLabel.
  ///
  /// In de, this message translates to:
  /// **'Bonuszusatzwürfel'**
  String get rollBonusDiceLabel;

  /// No description provided for @rollSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Wurf konnte nicht gespeichert werden. Bitte versuche es erneut.'**
  String get rollSaveFailed;

  /// No description provided for @rollFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Wurf konnte nicht ausgeführt werden. Prüfe den Würfelausdruck und versuche es erneut.'**
  String get rollFailed;

  /// No description provided for @rollSetupSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Wurf-Konfiguration konnte nicht gespeichert werden. Bitte versuche es erneut.'**
  String get rollSetupSaveFailed;

  /// No description provided for @rollOpenTray.
  ///
  /// In de, this message translates to:
  /// **'Würfel & Wurfhistorie'**
  String get rollOpenTray;

  /// No description provided for @rollOpenTraySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Würfeln und letzte Ergebnisse ansehen'**
  String get rollOpenTraySubtitle;

  /// No description provided for @rollQuickRoll.
  ///
  /// In de, this message translates to:
  /// **'{name} würfeln'**
  String rollQuickRoll(Object name);

  /// No description provided for @rollSpellRoll.
  ///
  /// In de, this message translates to:
  /// **'Zauber würfeln'**
  String get rollSpellRoll;

  /// No description provided for @wikiVersionPreference.
  ///
  /// In de, this message translates to:
  /// **'Versionspriorität'**
  String get wikiVersionPreference;

  /// No description provided for @wikiVersionPreferenceOff.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get wikiVersionPreferenceOff;

  /// No description provided for @wikiVersionPreference2014.
  ///
  /// In de, this message translates to:
  /// **'2014 bevorzugen'**
  String get wikiVersionPreference2014;

  /// No description provided for @wikiVersionPreference2024.
  ///
  /// In de, this message translates to:
  /// **'2024 bevorzugen'**
  String get wikiVersionPreference2024;

  /// No description provided for @wikiVersionsTitle.
  ///
  /// In de, this message translates to:
  /// **'Versionen'**
  String get wikiVersionsTitle;

  /// No description provided for @wikiVersionsHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle die anzuzeigende Version'**
  String get wikiVersionsHint;

  /// No description provided for @wikiCurrentVersion.
  ///
  /// In de, this message translates to:
  /// **'Aktuell'**
  String get wikiCurrentVersion;

  /// No description provided for @wikiSwitchVersionTooltip.
  ///
  /// In de, this message translates to:
  /// **'Andere Versionen anzeigen'**
  String get wikiSwitchVersionTooltip;

  /// No description provided for @wikiVersionsCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Versionen'**
  String wikiVersionsCount(Object count);

  /// No description provided for @whatsNewHistoryTitle.
  ///
  /// In de, this message translates to:
  /// **'Versionsverlauf'**
  String get whatsNewHistoryTitle;

  /// No description provided for @whatsNewHistorySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Versionshinweise aller verfügbaren Versionen.'**
  String get whatsNewHistorySubtitle;

  /// No description provided for @whatsNewCurrentVersion.
  ///
  /// In de, this message translates to:
  /// **'Aktuell'**
  String get whatsNewCurrentVersion;

  /// No description provided for @whatsNewChangesCount.
  ///
  /// In de, this message translates to:
  /// **'Änderungen: {count}'**
  String whatsNewChangesCount(Object count);

  /// No description provided for @weaponDetails.
  ///
  /// In de, this message translates to:
  /// **'Waffendetails'**
  String get weaponDetails;

  /// No description provided for @spellDetails.
  ///
  /// In de, this message translates to:
  /// **'Zauberdetails'**
  String get spellDetails;

  /// No description provided for @attackBonus.
  ///
  /// In de, this message translates to:
  /// **'Angriffsbonus'**
  String get attackBonus;

  /// No description provided for @propertiesInputHint.
  ///
  /// In de, this message translates to:
  /// **'Eigene Eigenschaft hinzufügen...'**
  String get propertiesInputHint;

  /// No description provided for @suggestedProperties.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge'**
  String get suggestedProperties;

  /// No description provided for @attunedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} eingestimmt'**
  String attunedCount(Object count);

  /// No description provided for @preparedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} vorbereitet'**
  String preparedCount(Object count);

  /// No description provided for @filterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get filterAll;

  /// No description provided for @filterPrepared.
  ///
  /// In de, this message translates to:
  /// **'Vorbereitet'**
  String get filterPrepared;

  /// No description provided for @filterKnown.
  ///
  /// In de, this message translates to:
  /// **'Bekannt'**
  String get filterKnown;

  /// No description provided for @markPrepared.
  ///
  /// In de, this message translates to:
  /// **'Als vorbereitet markieren'**
  String get markPrepared;

  /// No description provided for @markKnown.
  ///
  /// In de, this message translates to:
  /// **'Als bekannt markieren'**
  String get markKnown;

  /// No description provided for @removeProperty.
  ///
  /// In de, this message translates to:
  /// **'{property} entfernen'**
  String removeProperty(Object property);

  /// No description provided for @rollButton.
  ///
  /// In de, this message translates to:
  /// **'Würfeln'**
  String get rollButton;

  /// No description provided for @manageSlots.
  ///
  /// In de, this message translates to:
  /// **'Plätze verwalten'**
  String get manageSlots;

  /// No description provided for @noSpellSlotsYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Zauberplätze eingerichtet.'**
  String get noSpellSlotsYet;

  /// No description provided for @expandLevel.
  ///
  /// In de, this message translates to:
  /// **'Level aufklappen'**
  String get expandLevel;

  /// No description provided for @collapseLevel.
  ///
  /// In de, this message translates to:
  /// **'Level einklappen'**
  String get collapseLevel;

  /// No description provided for @units.
  ///
  /// In de, this message translates to:
  /// **'Einheiten'**
  String get units;

  /// No description provided for @unitsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Maßeinheiten für Gewicht, Größe und Entfernung'**
  String get unitsSubtitle;

  /// No description provided for @unitImperial.
  ///
  /// In de, this message translates to:
  /// **'Imperial (ft, lb)'**
  String get unitImperial;

  /// No description provided for @unitMetric.
  ///
  /// In de, this message translates to:
  /// **'Metrisch (m, kg)'**
  String get unitMetric;

  /// No description provided for @weaponDamageInvalid.
  ///
  /// In de, this message translates to:
  /// **'Verwende eine Würfelformel wie 1d8 oder 1d8 + 2.'**
  String get weaponDamageInvalid;

  /// No description provided for @weaponBonusInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib einen numerischen Angriffsbonus wie +5 ein.'**
  String get weaponBonusInvalid;

  /// No description provided for @invalidWeight.
  ///
  /// In de, this message translates to:
  /// **'Gib ein gültiges Gewicht ein.'**
  String get invalidWeight;

  /// No description provided for @invalidValue.
  ///
  /// In de, this message translates to:
  /// **'Gib einen gültigen Wert ein.'**
  String get invalidValue;

  /// No description provided for @weaponDamageHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 1d8'**
  String get weaponDamageHint;

  /// No description provided for @weaponDamageTypeHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Hieb'**
  String get weaponDamageTypeHint;

  /// No description provided for @weaponAttributeHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. STR'**
  String get weaponAttributeHint;

  /// No description provided for @reachHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. {example}'**
  String reachHint(Object example);

  /// No description provided for @spellDurationHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Sofort'**
  String get spellDurationHint;

  /// No description provided for @levelResetsXpWarning.
  ///
  /// In de, this message translates to:
  /// **'Eine Änderung der Stufe setzt die XP auf den Mindestwert dieser Stufe ({xp}) zurück.'**
  String levelResetsXpWarning(Object xp);

  /// No description provided for @levelUpdatedSummary.
  ///
  /// In de, this message translates to:
  /// **'Stufe {level} · XP {xp}'**
  String levelUpdatedSummary(Object level, Object xp);

  /// No description provided for @xpChangesLevelWarning.
  ///
  /// In de, this message translates to:
  /// **'Dieser XP-Wert ändert deine Stufe von {oldLevel} auf {newLevel}.'**
  String xpChangesLevelWarning(Object oldLevel, Object newLevel);

  /// No description provided for @xpUpdatedSummary.
  ///
  /// In de, this message translates to:
  /// **'XP auf {xp} aktualisiert (Stufe {level})'**
  String xpUpdatedSummary(Object xp, Object level);

  /// No description provided for @restComplete.
  ///
  /// In de, this message translates to:
  /// **'Rast abgeschlossen'**
  String get restComplete;

  /// No description provided for @longRestSummary.
  ///
  /// In de, this message translates to:
  /// **'Trefferpunkte auf {hp} wiederhergestellt. Trefferwürfel: {hitDice}. Zauberplätze und {trackers} Tracker wiederhergestellt.'**
  String longRestSummary(Object hp, Object hitDice, Object trackers);

  /// No description provided for @shortRestSummary.
  ///
  /// In de, this message translates to:
  /// **'{trackers} Tracker für kurze Rast wiederhergestellt.'**
  String shortRestSummary(Object trackers);

  /// No description provided for @spellReachInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib eine Reichweite wie 18 m, Selbst oder Berührung ein.'**
  String get spellReachInvalid;

  /// No description provided for @creatorStandardSwapNotice.
  ///
  /// In de, this message translates to:
  /// **'{ability} auf {value} gesetzt. {other} hat jetzt {otherValue}.'**
  String creatorStandardSwapNotice(
    Object ability,
    Object value,
    Object other,
    Object otherValue,
  );

  /// No description provided for @creatorLevelNeedsClass.
  ///
  /// In de, this message translates to:
  /// **'Wähle zuerst eine Klasse, um deine Stufe festzulegen.'**
  String get creatorLevelNeedsClass;

  /// No description provided for @creatorLevelClampWarning.
  ///
  /// In de, this message translates to:
  /// **'Diese Klasse unterstützt maximal Stufe {max}. Deine Stufe wird von {current} auf {max} gesenkt.'**
  String creatorLevelClampWarning(Object max, Object current);

  /// No description provided for @creatorOriginNeedsSpecies.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Spezies.'**
  String get creatorOriginNeedsSpecies;

  /// No description provided for @creatorOriginNeedsClass.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Klasse.'**
  String get creatorOriginNeedsClass;

  /// No description provided for @creatorOriginNeedsBackground.
  ///
  /// In de, this message translates to:
  /// **'Wähle einen Hintergrund.'**
  String get creatorOriginNeedsBackground;

  /// No description provided for @creatorSpeciesLegacyHint.
  ///
  /// In de, this message translates to:
  /// **'Einige Quellenbücher von 2014 nennen Spezies \"Rasse\".'**
  String get creatorSpeciesLegacyHint;

  /// No description provided for @creatorClassSpellsTitle.
  ///
  /// In de, this message translates to:
  /// **'{className}-Zauber'**
  String creatorClassSpellsTitle(Object className);

  /// No description provided for @creatorPickerLimitReached.
  ///
  /// In de, this message translates to:
  /// **'Du kannst höchstens {count} auswählen.'**
  String creatorPickerLimitReached(Object count);

  /// No description provided for @creatorAbilityFieldRange.
  ///
  /// In de, this message translates to:
  /// **'3 bis 18'**
  String get creatorAbilityFieldRange;

  /// No description provided for @wikiNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get wikiNameRequired;

  /// No description provided for @wikiDescriptionRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Beschreibung eingeben.'**
  String get wikiDescriptionRequired;

  /// No description provided for @wikiSchoolRequired.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Schule.'**
  String get wikiSchoolRequired;

  /// No description provided for @editRace.
  ///
  /// In de, this message translates to:
  /// **'Spezies bearbeiten'**
  String get editRace;

  /// No description provided for @editBackground.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund bearbeiten'**
  String get editBackground;

  /// No description provided for @editClass.
  ///
  /// In de, this message translates to:
  /// **'Klasse bearbeiten'**
  String get editClass;

  /// No description provided for @editMonster.
  ///
  /// In de, this message translates to:
  /// **'Monster/NSC bearbeiten'**
  String get editMonster;

  /// No description provided for @wikiSpellcastingAbilityHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Charisma, Intelligenz'**
  String get wikiSpellcastingAbilityHint;

  /// No description provided for @wikiSelectProficiencies.
  ///
  /// In de, this message translates to:
  /// **'Fertigkeiten auswählen...'**
  String get wikiSelectProficiencies;

  /// No description provided for @wikiSelectSavingThrowsAndSkills.
  ///
  /// In de, this message translates to:
  /// **'Rettungswürfe und Fertigkeiten auswählen...'**
  String get wikiSelectSavingThrowsAndSkills;

  /// No description provided for @wikiSelectAbilityIncreases.
  ///
  /// In de, this message translates to:
  /// **'Attributserhöhungen auswählen...'**
  String get wikiSelectAbilityIncreases;

  /// No description provided for @wikiLevelHasSpellSlots.
  ///
  /// In de, this message translates to:
  /// **'Hat Zauberplätze'**
  String get wikiLevelHasSpellSlots;

  /// No description provided for @wikiLevelFeatureCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Merkmale'**
  String wikiLevelFeatureCount(Object count);

  /// No description provided for @cloudBackup.
  ///
  /// In de, this message translates to:
  /// **'Cloud-Backup'**
  String get cloudBackup;

  /// No description provided for @cloudBackupSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Charaktere, Notizen und Kompendium sichern und wiederherstellen'**
  String get cloudBackupSubtitle;

  /// No description provided for @backupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Backups'**
  String get backupsTitle;

  /// No description provided for @backupsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherungen auf diesem Gerät und in deinem Backup-Ordner'**
  String get backupsSubtitle;

  /// No description provided for @backupNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt sichern'**
  String get backupNow;

  /// No description provided for @backupNowSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellen und möglichst hochladen'**
  String get backupNowSubtitle;

  /// No description provided for @restoreFromFile.
  ///
  /// In de, this message translates to:
  /// **'Aus Datei wiederherstellen'**
  String get restoreFromFile;

  /// No description provided for @syncNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt synchronisieren'**
  String get syncNow;

  /// No description provided for @connectProvider.
  ///
  /// In de, this message translates to:
  /// **'{provider} verbinden'**
  String connectProvider(Object provider);

  /// No description provided for @connectProviderHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um Backups in deinem eigenen Cloud-Speicher zu halten.'**
  String get connectProviderHint;

  /// No description provided for @connectedAs.
  ///
  /// In de, this message translates to:
  /// **'Verbunden als {account}'**
  String connectedAs(Object account);

  /// No description provided for @disconnect.
  ///
  /// In de, this message translates to:
  /// **'Trennen'**
  String get disconnect;

  /// No description provided for @disconnectTitle.
  ///
  /// In de, this message translates to:
  /// **'{provider} trennen?'**
  String disconnectTitle(Object provider);

  /// No description provided for @disconnectBody.
  ///
  /// In de, this message translates to:
  /// **'Bestehende Cloud-Backups bleiben in deinem Konto. BonoDND lädt erst wieder hoch, wenn du dich erneut verbindest.'**
  String get disconnectBody;

  /// No description provided for @lastBackupNever.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Backup hochgeladen'**
  String get lastBackupNever;

  /// No description provided for @lastBackupAt.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt hochgeladen: {time}'**
  String lastBackupAt(Object time);

  /// No description provided for @statusSyncing.
  ///
  /// In de, this message translates to:
  /// **'Wird mit der Cloud synchronisiert…'**
  String get statusSyncing;

  /// No description provided for @statusPendingUploads.
  ///
  /// In de, this message translates to:
  /// **'{count} warten auf den Upload'**
  String statusPendingUploads(Object count);

  /// No description provided for @statusAllProtected.
  ///
  /// In de, this message translates to:
  /// **'Alle aktuellen Backups sind hochgeladen'**
  String get statusAllProtected;

  /// No description provided for @statusWifiOnly.
  ///
  /// In de, this message translates to:
  /// **'Automatische Uploads warten auf WLAN'**
  String get statusWifiOnly;

  /// No description provided for @statusError.
  ///
  /// In de, this message translates to:
  /// **'Die letzte Cloud-Aktion ist fehlgeschlagen'**
  String get statusError;

  /// No description provided for @localSnapshots.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät'**
  String get localSnapshots;

  /// No description provided for @cloudSnapshots.
  ///
  /// In de, this message translates to:
  /// **'In {provider}'**
  String cloudSnapshots(Object provider);

  /// No description provided for @noBackupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Backups'**
  String get noBackupsTitle;

  /// No description provided for @noBackupsBody.
  ///
  /// In de, this message translates to:
  /// **'Erstelle jetzt ein Backup. BonoDND legt beim Spielen auch automatisch Backups an.'**
  String get noBackupsBody;

  /// No description provided for @backupAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get backupAutomatic;

  /// No description provided for @backupManual.
  ///
  /// In de, this message translates to:
  /// **'Manuell'**
  String get backupManual;

  /// No description provided for @backupSafety.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellungskopie'**
  String get backupSafety;

  /// No description provided for @backupContentsSummary.
  ///
  /// In de, this message translates to:
  /// **'Charaktere: {characters} · Kompendium: {compendium} · Medien: {media}'**
  String backupContentsSummary(
    Object characters,
    Object compendium,
    Object media,
  );

  /// No description provided for @backupNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz: {note}'**
  String backupNote(Object note);

  /// No description provided for @backupNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get backupNoteLabel;

  /// No description provided for @backupNoteHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Vor Stufe 5'**
  String get backupNoteHint;

  /// No description provided for @backupSummaryIncludedHint.
  ///
  /// In de, this message translates to:
  /// **'Eine Übersicht über Charaktere, Kompendium-Einträge und Medien wird automatisch hinzugefügt.'**
  String get backupSummaryIncludedHint;

  /// No description provided for @backupFromDevice.
  ///
  /// In de, this message translates to:
  /// **'Von {device}'**
  String backupFromDevice(Object device);

  /// No description provided for @backupFromThisDevice.
  ///
  /// In de, this message translates to:
  /// **'Von diesem Gerät'**
  String get backupFromThisDevice;

  /// No description provided for @restoreAction.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get restoreAction;

  /// No description provided for @restoreReviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Dieses Backup wiederherstellen?'**
  String get restoreReviewTitle;

  /// No description provided for @restoreReviewBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch werden alle BonoDND-Daten durch das Backup von {device} vom {time} ersetzt.'**
  String restoreReviewBody(Object device, Object time);

  /// No description provided for @restoreReviewBodyThisDevice.
  ///
  /// In de, this message translates to:
  /// **'Dadurch werden alle BonoDND-Daten durch das Backup von diesem Gerät vom {time} ersetzt.'**
  String restoreReviewBodyThisDevice(Object time);

  /// No description provided for @restoreWarning.
  ///
  /// In de, this message translates to:
  /// **'Deine aktuellen Daten werden ersetzt. Auf diesem Gerät bleibt eine Wiederherstellungskopie erhalten.'**
  String get restoreWarning;

  /// No description provided for @restoreConfirm.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen und wiederherstellen'**
  String get restoreConfirm;

  /// No description provided for @restorePreparing.
  ///
  /// In de, this message translates to:
  /// **'Backup wird geprüft…'**
  String get restorePreparing;

  /// No description provided for @restoreReadyTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung vorbereitet'**
  String get restoreReadyTitle;

  /// No description provided for @restoreReadyBody.
  ///
  /// In de, this message translates to:
  /// **'Schließe BonoDND und öffne die App erneut, um die Wiederherstellung abzuschließen. Bis dahin bleiben deine aktuellen Daten unverändert.'**
  String get restoreReadyBody;

  /// No description provided for @restoreFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung konnte nicht vorbereitet werden'**
  String get restoreFailedTitle;

  /// No description provided for @invalidBackup.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei ist kein gültiges BonoDND-Backup oder sie ist beschädigt.'**
  String get invalidBackup;

  /// No description provided for @backupCreated.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellt'**
  String get backupCreated;

  /// No description provided for @backupFailed.
  ///
  /// In de, this message translates to:
  /// **'Backup konnte nicht erstellt werden'**
  String get backupFailed;

  /// No description provided for @uploadFailed.
  ///
  /// In de, this message translates to:
  /// **'Cloud-Upload fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut.'**
  String get uploadFailed;

  /// No description provided for @cloudNotConfigured.
  ///
  /// In de, this message translates to:
  /// **'In diesem Build ist keine {provider}-Anmeldung konfiguriert.'**
  String cloudNotConfigured(Object provider);

  /// No description provided for @cloudSignInFailed.
  ///
  /// In de, this message translates to:
  /// **'{provider} konnte nicht verbunden werden.'**
  String cloudSignInFailed(Object provider);

  /// No description provided for @saveCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopie speichern'**
  String get saveCopy;

  /// No description provided for @deleteBackupTitle.
  ///
  /// In de, this message translates to:
  /// **'Dieses Backup löschen?'**
  String get deleteBackupTitle;

  /// No description provided for @deleteEverywhereTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup überall löschen?'**
  String get deleteEverywhereTitle;

  /// No description provided for @deleteEverywhere.
  ///
  /// In de, this message translates to:
  /// **'Überall löschen'**
  String get deleteEverywhere;

  /// No description provided for @deleteBackupBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup dauerhaft entfernt.'**
  String get deleteBackupBody;

  /// No description provided for @deleteBackupLocalBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup dauerhaft von diesem Gerät entfernt.'**
  String get deleteBackupLocalBody;

  /// No description provided for @deleteBackupFolderBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup dauerhaft aus {location} entfernt.'**
  String deleteBackupFolderBody(Object location);

  /// No description provided for @deleteBackupLocalAndFolderBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup dauerhaft von diesem Gerät und aus {location} entfernt.'**
  String deleteBackupLocalAndFolderBody(Object location);

  /// No description provided for @deleteBackupEverywhereLocalAndFolderBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup von diesem Gerät, aus {location} und von anderen mit diesem Ordner synchronisierten Geräten entfernt. Dies kann nicht rückgängig gemacht werden.'**
  String deleteBackupEverywhereLocalAndFolderBody(Object location);

  /// No description provided for @deleteBackupEverywhereFolderBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup aus {location} und von anderen mit diesem Ordner synchronisierten Geräten entfernt. Dies kann nicht rückgängig gemacht werden.'**
  String deleteBackupEverywhereFolderBody(Object location);

  /// No description provided for @deleteBackupEverywhereCloudBody.
  ///
  /// In de, this message translates to:
  /// **'Dadurch wird das Backup vom Ziel und von anderen synchronisierten Geräten entfernt. Dies kann nicht rückgängig gemacht werden.'**
  String get deleteBackupEverywhereCloudBody;

  /// No description provided for @deleteBackupFailed.
  ///
  /// In de, this message translates to:
  /// **'Backup konnte nicht gelöscht werden. Prüfe den Backup-Ordner und versuche es erneut.'**
  String get deleteBackupFailed;

  /// No description provided for @remoteBackupRemovedNotice.
  ///
  /// In de, this message translates to:
  /// **'Auf einem anderen Gerät gelöscht: {count} lokale Backup-Kopien entfernt.'**
  String remoteBackupRemovedNotice(Object count);

  /// No description provided for @backupFileDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'BonoDND-Backup speichern'**
  String get backupFileDialogTitle;

  /// No description provided for @cloudFolderGoogle.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert in Mein Drive / BonoDND / Backups'**
  String get cloudFolderGoogle;

  /// No description provided for @cloudFolderOneDrive.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert in OneDrive / Apps / BonoDND / Backups'**
  String get cloudFolderOneDrive;

  /// No description provided for @wifiOnlyTitle.
  ///
  /// In de, this message translates to:
  /// **'Nur über WLAN hochladen'**
  String get wifiOnlyTitle;

  /// No description provided for @wifiOnlySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Manuelle Backups dürfen mobile Daten verwenden'**
  String get wifiOnlySubtitle;

  /// No description provided for @autoBackupInfo.
  ///
  /// In de, this message translates to:
  /// **'Automatische Backups werden auf diesem Gerät erstellt und bei Verbindung hochgeladen.'**
  String get autoBackupInfo;

  /// No description provided for @restoreFilePickerTitle.
  ///
  /// In de, this message translates to:
  /// **'BonoDND-Backup auswählen'**
  String get restoreFilePickerTitle;

  /// No description provided for @cloudNoAccount.
  ///
  /// In de, this message translates to:
  /// **'Nicht verbunden'**
  String get cloudNoAccount;

  /// No description provided for @backupUploaded.
  ///
  /// In de, this message translates to:
  /// **'Hochgeladen'**
  String get backupUploaded;

  /// No description provided for @backupWaitingWifi.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf WLAN'**
  String get backupWaitingWifi;

  /// No description provided for @backupPending.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf Upload'**
  String get backupPending;

  /// No description provided for @restoreFailedBody.
  ///
  /// In de, this message translates to:
  /// **'Deine aktuellen Daten wurden nicht verändert. Versuche es erneut oder wähle ein anderes Backup.'**
  String get restoreFailedBody;

  /// No description provided for @copySaved.
  ///
  /// In de, this message translates to:
  /// **'Backup-Kopie gespeichert'**
  String get copySaved;

  /// No description provided for @copySaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Backup-Kopie konnte nicht gespeichert werden'**
  String get copySaveFailed;

  /// No description provided for @backupsSyncSection.
  ///
  /// In de, this message translates to:
  /// **'Sicherungen'**
  String get backupsSyncSection;

  /// No description provided for @backupsSettingsRow.
  ///
  /// In de, this message translates to:
  /// **'Sichern & Wiederherstellen'**
  String get backupsSettingsRow;

  /// No description provided for @backupsSyncSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Lokal sichern oder mit einem Ordner synchronisieren'**
  String get backupsSyncSubtitle;

  /// No description provided for @deviceNameTitle.
  ///
  /// In de, this message translates to:
  /// **'Gerätename'**
  String get deviceNameTitle;

  /// No description provided for @deviceNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Gerätename'**
  String get deviceNameLabel;

  /// No description provided for @deviceNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Henriks Handy'**
  String get deviceNameHint;

  /// No description provided for @deviceNameHelper.
  ///
  /// In de, this message translates to:
  /// **'Wird auf Backups dieses Geräts und für Geräte mit demselben Backup-Ordner angezeigt.'**
  String get deviceNameHelper;

  /// No description provided for @autoBackupInfoLong.
  ///
  /// In de, this message translates to:
  /// **'Automatische Backups werden auf diesem Gerät erstellt und in deinen Backup-Ordner kopiert, wenn einer ausgewählt ist.'**
  String get autoBackupInfoLong;

  /// No description provided for @lastSyncNever.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Backup synchronisiert'**
  String get lastSyncNever;

  /// No description provided for @lastSyncAt.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt synchronisiert: {time}'**
  String lastSyncAt(Object time);

  /// No description provided for @connectGoogleHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um eine Kopie in deinem eigenen Google Drive zu halten.'**
  String get connectGoogleHint;

  /// No description provided for @wifiGoogleOnly.
  ///
  /// In de, this message translates to:
  /// **'Automatische Google-Drive-Uploads warten auf WLAN'**
  String get wifiGoogleOnly;

  /// No description provided for @syncFailedGeneric.
  ///
  /// In de, this message translates to:
  /// **'Synchronisierung fehlgeschlagen. Prüfe den Backup-Ordner und versuche es erneut.'**
  String get syncFailedGeneric;

  /// No description provided for @statusSyncError.
  ///
  /// In de, this message translates to:
  /// **'Die letzte Synchronisierung ist fehlgeschlagen'**
  String get statusSyncError;

  /// No description provided for @folderDestination.
  ///
  /// In de, this message translates to:
  /// **'Ordner'**
  String get folderDestination;

  /// No description provided for @chooseFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner auswählen'**
  String get chooseFolder;

  /// No description provided for @changeFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner ändern'**
  String get changeFolder;

  /// No description provided for @chooseFolderAgain.
  ///
  /// In de, this message translates to:
  /// **'Ordner erneut auswählen'**
  String get chooseFolderAgain;

  /// No description provided for @chooseFolderTitle.
  ///
  /// In de, this message translates to:
  /// **'Ordner für Backups auswählen'**
  String get chooseFolderTitle;

  /// No description provided for @folderOptionalTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup-Ordner (optional)'**
  String get folderOptionalTitle;

  /// No description provided for @folderOptionalBody.
  ///
  /// In de, this message translates to:
  /// **'Kopiere Backups optional in einen Ordner deiner Wahl. BonoDND erstellt oder verwendet darin BonoDND/Backups und lässt andere Dateien unberührt.'**
  String get folderOptionalBody;

  /// No description provided for @folderStoredIn.
  ///
  /// In de, this message translates to:
  /// **'BonoDND/Backups in {label}'**
  String folderStoredIn(Object label);

  /// No description provided for @folderUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Der ausgewählte Ordner ist nicht verfügbar oder die Berechtigung wurde entzogen. Wähle ihn erneut aus.'**
  String get folderUnavailable;

  /// No description provided for @folderPickFailed.
  ///
  /// In de, this message translates to:
  /// **'Der ausgewählte Ordner konnte nicht verwendet werden. Wähle einen anderen Ordner.'**
  String get folderPickFailed;

  /// No description provided for @folderStorageFull.
  ///
  /// In de, this message translates to:
  /// **'Im ausgewählten Ordner ist nicht genug Speicherplatz. Gib Speicher frei und versuche es erneut.'**
  String get folderStorageFull;

  /// No description provided for @folderConnectionFailed.
  ///
  /// In de, this message translates to:
  /// **'Der ausgewählte Ordner ist nicht erreichbar. Prüfe die Verbindung oder den Ordnerzugriff und versuche es erneut.'**
  String get folderConnectionFailed;

  /// No description provided for @removeFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner entfernen'**
  String get removeFolder;

  /// No description provided for @removeFolderTitle.
  ///
  /// In de, this message translates to:
  /// **'Ordnerziel entfernen?'**
  String get removeFolderTitle;

  /// No description provided for @removeFolderBody.
  ///
  /// In de, this message translates to:
  /// **'Bereits gespeicherte Dateien in BonoDND/Backups bleiben im Ordner. BonoDND kopiert keine neuen Backups mehr dorthin.'**
  String get removeFolderBody;

  /// No description provided for @folderSelected.
  ///
  /// In de, this message translates to:
  /// **'Ordner ausgewählt'**
  String get folderSelected;

  /// No description provided for @folderBackupsFoundTitle.
  ///
  /// In de, this message translates to:
  /// **'Backups in diesem Ordner gefunden'**
  String get folderBackupsFoundTitle;

  /// No description provided for @folderBackupsFoundBody.
  ///
  /// In de, this message translates to:
  /// **'In diesem Ordner wurden {count} Backups gefunden. Das neueste ist von {device}, erstellt am {time}.'**
  String folderBackupsFoundBody(Object count, Object device, Object time);

  /// No description provided for @restoreNewestBackup.
  ///
  /// In de, this message translates to:
  /// **'Neuestes wiederherstellen'**
  String get restoreNewestBackup;

  /// No description provided for @notNow.
  ///
  /// In de, this message translates to:
  /// **'Nicht jetzt'**
  String get notNow;

  /// No description provided for @recoveryCopiesTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellungskopien ({count})'**
  String recoveryCopiesTitle(Object count);

  /// No description provided for @recoveryCopiesSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Nur lokal aufbewahrte Kopien vor einer Wiederherstellung. Die neuesten 3 bleiben auf diesem Gerät und werden nie in deinen Ordner kopiert.'**
  String get recoveryCopiesSubtitle;

  /// No description provided for @restoreInProgress.
  ///
  /// In de, this message translates to:
  /// **'Backup wird wiederhergestellt…'**
  String get restoreInProgress;

  /// No description provided for @restoreCompletedSnackbar.
  ///
  /// In de, this message translates to:
  /// **'Backup wiederhergestellt'**
  String get restoreCompletedSnackbar;

  /// No description provided for @restoreStartupFailedSnackbar.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung fehlgeschlagen. Deine aktuellen Daten sind unverändert.'**
  String get restoreStartupFailedSnackbar;

  /// No description provided for @dismiss.
  ///
  /// In de, this message translates to:
  /// **'Ausblenden'**
  String get dismiss;

  /// No description provided for @openBackups.
  ///
  /// In de, this message translates to:
  /// **'Backups öffnen'**
  String get openBackups;

  /// No description provided for @googleSignInReauth.
  ///
  /// In de, this message translates to:
  /// **'Google hat die Anmeldung abgelehnt, weil dieses Konto erneut bestätigt werden muss. Melde dich in den Android-Einstellungen erneut bei diesem Konto an und versuche es dann noch einmal.'**
  String get googleSignInReauth;

  /// No description provided for @googleSignInConfiguration.
  ///
  /// In de, this message translates to:
  /// **'Die Google-Anmeldung ist für diesen Build oder dieses Signaturzertifikat nicht korrekt konfiguriert.'**
  String get googleSignInConfiguration;

  /// No description provided for @googleSignInFailed.
  ///
  /// In de, this message translates to:
  /// **'Google-Anmeldung fehlgeschlagen. Prüfe das ausgewählte Konto und versuche es erneut.'**
  String get googleSignInFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
