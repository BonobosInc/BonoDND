// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get settings => 'Einstellungen';

  @override
  String get shareAppTitle => 'BonoDND teilen';

  @override
  String get shareAppSubtitle => 'Play-Store-Link an Freunde senden';

  @override
  String shareAppMessage(Object url) {
    return 'Schau dir BonoDND an – ein D&D-Begleiter für Charaktere, Kompendium und Spielrunden: $url';
  }

  @override
  String get shareLinkCopied => 'Link in die Zwischenablage kopiert';

  @override
  String get shareAppFailed =>
      'BonoDND konnte nicht geteilt werden. Bitte versuche es erneut.';

  @override
  String get rateAppTitle => 'BonoDND bewerten';

  @override
  String get rateAppSubtitle => 'Play-Store-Eintrag öffnen';

  @override
  String get rateAppFailed =>
      'Der Play Store konnte nicht geöffnet werden. Bitte versuche es erneut.';

  @override
  String get darkMode => 'Dunkelmodus';

  @override
  String get language => 'Sprache';

  @override
  String get close => 'Schließen';

  @override
  String get bonodnd => 'Für Bonobos, von Bonobos';

  @override
  String get equipments => 'Gegenstände/Ausrüstung';

  @override
  String get additem => 'Gegenstand hinzufügen';

  @override
  String get edititem => 'Gegenstand bearbeiten';

  @override
  String get importitem => 'Aus Wiki importieren';

  @override
  String get item => 'Gegenstand';

  @override
  String get equipment => 'Ausrüstung';

  @override
  String get other => 'Sonstiges';

  @override
  String get gold => 'GM';

  @override
  String get silver => 'SM';

  @override
  String get copper => 'KM';

  @override
  String get platinum => 'PM';

  @override
  String get electrum => 'EM';

  @override
  String get amount => 'Menge';

  @override
  String get abort => 'Abbrechen';

  @override
  String get noteLoadFailedTitle => 'Notiz konnte nicht geladen werden';

  @override
  String get noteLoadFailedMessage =>
      'Deine Notiz wurde nicht verändert. Versuche es erneut oder öffne sie schreibgeschützt, ohne zu speichern.';

  @override
  String get noteLoadReadOnly => 'Schreibgeschützt fortsetzen';

  @override
  String get noteReadOnlyBanner =>
      'Schreibgeschützt — Änderungen werden nicht gespeichert.';

  @override
  String get noteUnsavedChangesMessage =>
      'Deine letzten Änderungen konnten nicht gespeichert werden. Wenn du jetzt gehst, gehen sie verloren.';

  @override
  String get discardChangesTitle => '?nderungen verwerfen?';

  @override
  String get discardChangesMessage =>
      'Deine nicht gespeicherten ?nderungen gehen verloren.';

  @override
  String get discard => 'Verwerfen';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String get save => 'Speichern';

  @override
  String get nodescription => 'Keine Beschreibung vorhanden';

  @override
  String get description => 'Beschreibung';

  @override
  String get name => 'Name';

  @override
  String get confirmdelete => 'Löschen bestätigen';

  @override
  String get delete => 'Löschen';

  @override
  String confirmItemDelete(Object itemName) {
    return 'Bist du sicher, dass du \"$itemName\" löschen möchtest?';
  }

  @override
  String get type => 'Typ';

  @override
  String get itemdetails => 'Gegenstandsdetails';

  @override
  String get allitems => 'Alle Gegenstände';

  @override
  String get items => 'Gegenstände';

  @override
  String get sortbytype => 'Nach Typ sortieren';

  @override
  String get edit => 'Bearbeite';

  @override
  String get itemTypeCurrency => 'Währung';

  @override
  String get itemTypeAmmunition => 'Munition';

  @override
  String get itemTypeLightArmor => 'Leichte Rüstung';

  @override
  String get itemTypeMediumArmor => 'Mittlere Rüstung';

  @override
  String get itemTypeHeavyArmor => 'Schwere Rüstung';

  @override
  String get itemTypeMeleeWeapon => 'Nahkampfwaffe';

  @override
  String get itemTypePotion => 'Trank';

  @override
  String get itemTypeRangedWeapon => 'Fernkampfwaffe';

  @override
  String get itemTypeRod => 'Stab';

  @override
  String get itemTypeRing => 'Ring';

  @override
  String get itemTypeScroll => 'Schriftrolle';

  @override
  String get itemTypeShield => 'Schild';

  @override
  String get itemTypeWondrousItem => 'Wundersamer Gegenstand';

  @override
  String get itemTypeAdventuringGear => 'Abenteuerausrüstung';

  @override
  String get itemTypeTools => 'Werkzeuge';

  @override
  String get itemTypeArtisanFocus => 'Handwerkerfokus';

  @override
  String get itemTypeTradeGoods => 'Handelswaren';

  @override
  String get manageItemTypes => 'Gegenstands-Typen verwalten';

  @override
  String get newTypeName => 'Neuer Typname';

  @override
  String get defaultType => 'Standard';

  @override
  String get customType => 'Benutzerdefiniert';

  @override
  String get addType => 'Typ hinzufügen';

  @override
  String get deleteType => 'Typ löschen';

  @override
  String get unknownchar => 'Unbekannter Charakter';

  @override
  String get createnewchar => 'Neuen Charakter erstellen';

  @override
  String get importchar => 'Charakter aus Datei importieren';

  @override
  String get newchar => 'Neuer Charakter';

  @override
  String get entercharactername => 'Charakternamen eingeben';

  @override
  String get changeName => 'Charakter umbenennen';

  @override
  String get enternewname => 'Neuen Charakternamen eingeben';

  @override
  String get deletechar => 'Charakter löschen';

  @override
  String deletecharconfirm(Object profileName) {
    return 'Bist du sicher, dass du den Charakter \"$profileName\" löschen möchtest?';
  }

  @override
  String get rename => 'Umbenennen';

  @override
  String get saveto => 'Speichern unter';

  @override
  String characterExists(Object profileName) {
    return 'Der Charakter \"$profileName\" existiert bereits. Bitte wähle einen anderen Namen.';
  }

  @override
  String get create => 'Erstellen';

  @override
  String get level => 'Level';

  @override
  String get xp => 'XP';

  @override
  String get enterxpamount => 'Gib die Anzahl deiner XP ein';

  @override
  String get longrest => 'Lange Rast';

  @override
  String get shortrest => 'Kurze Rast';

  @override
  String get never => 'Niemals';

  @override
  String get longrestconfirm =>
      'Bist du sicher, dass du eine lange Rast machen möchtest?';

  @override
  String get shortrestconfirm =>
      'Bist du sicher, dass du eine kurze Rast machen möchtest?';

  @override
  String get yes => 'Ja';

  @override
  String get no => 'Nein';

  @override
  String get addimage => 'Bild hinzufügen';

  @override
  String get deleteimage => 'Bild entfernen';

  @override
  String get deleteimageconfirm =>
      'Bist du sicher, dass du das Bild entfernen möchtest?';

  @override
  String get spells => 'Zauber';

  @override
  String get weapons => 'Waffen';

  @override
  String get notes => 'Notizen';

  @override
  String get featsAndDetails => 'Merkmale & Details';

  @override
  String get wiki => 'Wiki';

  @override
  String get newFeat => 'neues Merkmal';

  @override
  String get importfeatfromwiki => 'Merkmal aus Wiki importieren';

  @override
  String get editFeat => 'Merkmal bearbeiten';

  @override
  String get deleteFeat => 'Merkmal löschen';

  @override
  String get feats => 'Merkmale';

  @override
  String get feat => 'Merkmal';

  @override
  String get classKey => 'Klasse';

  @override
  String get classesKey => 'Klassen';

  @override
  String get race => 'Spezies';

  @override
  String get races => 'Spezies';

  @override
  String get background => 'Hintergrund';

  @override
  String get backgrounds => 'Hintergründe';

  @override
  String get abilities => 'Fähigkeiten';

  @override
  String get ability => 'Fähigkeit';

  @override
  String get talents => 'Merkmale';

  @override
  String get monster => 'Monster';

  @override
  String get monsters => 'Monster';

  @override
  String get folk => 'Volk';

  @override
  String get origin => 'Herkunft';

  @override
  String get age => 'Alter';

  @override
  String get sex => 'Geschlecht';

  @override
  String get height => 'Größe';

  @override
  String get weight => 'Gewicht';

  @override
  String get eyecolor => 'Augenfarbe';

  @override
  String get haircolor => 'Haarfarbe';

  @override
  String get skincolor => 'Hautfarbe';

  @override
  String get faith => 'Glaube/Gottheit';

  @override
  String get sizecat => 'Größenkategorie';

  @override
  String get size => 'Größe';

  @override
  String get alignment => 'Gesinnung';

  @override
  String get look => 'Aussehen';

  @override
  String get personalitytraits => 'Persönlichkeitsmerkmale';

  @override
  String get ideals => 'Ideale';

  @override
  String get bonds => 'Bindungen';

  @override
  String get flaws => 'Makel';

  @override
  String get backstory => 'Hintergrundgeschichte';

  @override
  String get otherNotes => 'Sonstige Notizen';

  @override
  String get armors => 'Rüstungen';

  @override
  String get tools => 'Werkzeuge';

  @override
  String get languages => 'Sprachen';

  @override
  String get cleardatabase => 'Datenbank leeren';

  @override
  String get cleardatabaseconfirm =>
      'Bist du sicher, dass du die Datenbank leeren möchtest? Alle Charaktere und Einstellungen gehen verloren.';

  @override
  String clearDatabaseConfirmCount(Object count) {
    return 'Alle $count Charakter(e) inklusive Notizen, Medien, Gegenstände und Zauber löschen? Dies kann nicht rückgängig gemacht werden. Das Kompendium bleibt erhalten.';
  }

  @override
  String get exportgood => 'Export erfolgreich';

  @override
  String get exportbad => 'Export fehlgeschlagen';

  @override
  String get nosavelocation => 'Keine Speicherorte ausgewählt';

  @override
  String get exportedto => 'Exportiert nach';

  @override
  String get exportformat => 'Exportformat';

  @override
  String get noexportfilefound =>
      'Keine XML-Datei wurde zum Exportieren geladen.';

  @override
  String get onlyxmlallowed => 'Nur XML-Dateien sind erlaubt';

  @override
  String get importgood => 'Import erfolgreich';

  @override
  String get importbad => 'Import fehlgeschlagen';

  @override
  String get noimportfiles => 'Keine Datei zum importieren ausgewählt.';

  @override
  String get export => 'Exportieren';

  @override
  String get nocharfound => 'Kein Charakter vorhanden.';

  @override
  String get knownSpell => 'bekannter Zauber';

  @override
  String get preparedSpell => 'vorbereiteter Zauber';

  @override
  String get unknown => 'nicht bekannt';

  @override
  String get editspells => 'Zauber bearbeiten';

  @override
  String get editSpell => 'Zauber bearbeiten';

  @override
  String get deleteSpell => 'Zauber löschen';

  @override
  String get addSpell => 'Zauber hinzufügen';

  @override
  String get cantrip => 'Zaubertrick';

  @override
  String get reach => 'Reichweite';

  @override
  String get duration => 'Dauer';

  @override
  String get spellname => 'Zaubername';

  @override
  String get status => 'Status';

  @override
  String get spell => 'Zauber';

  @override
  String get spellattack => 'Zauberangriff';

  @override
  String get spelldc => 'Zauber-SG';

  @override
  String get spellclass => 'Zauberklasse';

  @override
  String get spellcastingability => 'Zauberattribut';

  @override
  String get spellslotsforlevel => 'Zauberplätze für Stufe';

  @override
  String get total => 'Gesamt';

  @override
  String get current => 'Aktuell';

  @override
  String get addweapon => 'Waffe hinzufügen';

  @override
  String get editweapon => 'Waffe bearbeiten';

  @override
  String get weapon => 'Waffe';

  @override
  String get damagetype => 'Schadenstyp';

  @override
  String get damage => 'Schaden';

  @override
  String get bonus => 'Bonus';

  @override
  String get attribute => 'Attribut';

  @override
  String get search => 'Suchen';

  @override
  String get importwiki => 'Wiki importieren';

  @override
  String get exportwiki => 'Wiki exportieren';

  @override
  String get deletewiki => 'Wiki löschen';

  @override
  String get wikiDeleteConfirmMessage =>
      'Alle Kompendium-Einträge inklusive eigener Einträge werden gelöscht. Vorher wird automatisch eine Sicherung erstellt.';

  @override
  String get noresultfound => 'Keine Ergebnisse gefunden';

  @override
  String get allspells => 'Alle Zauber';

  @override
  String get allmonster => 'Alle Monster';

  @override
  String get hitdice => 'Trefferwürfel';

  @override
  String get currenthitdice => 'Aktuelle Trefferwürfel';

  @override
  String get maxhitdice => 'Maximale Trefferwürfel';

  @override
  String get healfactor => 'Heilfaktor';

  @override
  String get numskills => 'Anzahl Skills';

  @override
  String get spellslots => 'Zauberplätze';

  @override
  String get sortbycr => 'Nach CR sortieren';

  @override
  String get sortbyname => 'Nach Name sortieren';

  @override
  String get filterandsort => 'Filtern und Sortieren';

  @override
  String get importselectedcompanion => 'Ausgewählten Begleiter importieren';

  @override
  String get createnewcompanion => 'Neuen Begleiter erstellen';

  @override
  String get editcompanion => 'Begleiter bearbeiten';

  @override
  String get addcompanion => 'Begleiter hinzufügen';

  @override
  String addcompanionConfirmation(Object creatureName) {
    return 'Möchtest du \"$creatureName\" hinzufügen?';
  }

  @override
  String get deletecompanion => 'Begleiter löschen';

  @override
  String get companion => 'Begleiter';

  @override
  String get ac => 'Rüstungsklasse';

  @override
  String get hp => 'Trefferpunkte';

  @override
  String get movement => 'Bewegungsrate';

  @override
  String get cr => 'Herausforderungsgrad';

  @override
  String get strength => 'Stärke';

  @override
  String get dexterity => 'Geschicklichkeit';

  @override
  String get constitution => 'Konstitution';

  @override
  String get intelligence => 'Intelligenz';

  @override
  String get wisdom => 'Weisheit';

  @override
  String get charisma => 'Charisma';

  @override
  String get strengthShort => 'STÄ';

  @override
  String get dexterityShort => 'GES';

  @override
  String get constitutionShort => 'KON';

  @override
  String get intelligenceShort => 'INT';

  @override
  String get wisdomShort => 'WEI';

  @override
  String get charismaShort => 'CHA';

  @override
  String get initiative => 'Initiative';

  @override
  String get proficiencyBonus => 'ÜbungsBonus';

  @override
  String get savingThrows => 'Rettungswürfe';

  @override
  String get savingThrow => 'Rettungswurf';

  @override
  String get savingThrowfor => 'Rettungswurf für';

  @override
  String get skills => 'Fertigkeiten';

  @override
  String get skill => 'Fertigkeit';

  @override
  String get editskillfor => 'Bearbeite Fertigkeit für';

  @override
  String get resistances => 'Resistenzen';

  @override
  String get vulnerabilities => 'Verwundbarkeiten';

  @override
  String get immunities => 'Immunitäten';

  @override
  String get conditionImmunities => 'Zustandsimmunitäten';

  @override
  String get senses => 'Sinneswahrnehmungen';

  @override
  String get passivePerception => 'Passive Wahrnehmung';

  @override
  String get addtraits => 'Merkmale hinzufügen';

  @override
  String get action => 'Aktion';

  @override
  String get actions => 'Aktionen';

  @override
  String get addaction => 'Aktion hinzufügen';

  @override
  String get legendaryaction => 'Legendäre Aktion';

  @override
  String get legendaryActions => 'Legendäre Aktionen';

  @override
  String get addlegendaryaction => 'Legendäre Aktion hinzufügen';

  @override
  String get editlegendaryaction => 'Legendäre Aktion bearbeiten';

  @override
  String get editattack => 'Angriff bearbeiten';

  @override
  String get attack => 'Angriff';

  @override
  String get attackvalue => 'Angriffswert';

  @override
  String get requirement => 'Voraussetzung';

  @override
  String get modifier => 'Modifikator';

  @override
  String get abilityscoreincrease => 'Fähigkeitspunktsteigerung';

  @override
  String addTraitDialog(Object traitName) {
    return 'Merkmal \"$traitName\" erfolgreich hinzugefügt';
  }

  @override
  String get schoolTransmutation => 'Verwandlungszauber';

  @override
  String get schoolDivination => 'Weissagung';

  @override
  String get schoolEvocation => 'Hervorrufungszauber';

  @override
  String get schoolEnchantment => 'Verzauberungen';

  @override
  String get schoolConjuration => 'Beschwörung';

  @override
  String get schoolAbjuration => 'Bannmagie';

  @override
  String get schoolIllusion => 'Illusion';

  @override
  String get schoolNecromancy => 'Nekromantiezauber';

  @override
  String get schoolNone => 'Keine Schule';

  @override
  String get school => 'Schule';

  @override
  String get castingtime => 'Zauberzeit';

  @override
  String get range => 'Reichweite';

  @override
  String get components => 'Komponenten';

  @override
  String get ritual => 'Ritual';

  @override
  String get chooseclass => 'Klasse auswählen';

  @override
  String get conditionBlind => 'Blind';

  @override
  String get conditionRestrained => 'Festgesetzt';

  @override
  String get conditionStunned => 'Betäubt';

  @override
  String get conditionParalyzed => 'Gelähmt';

  @override
  String get conditionExhaustion => 'Erschöpfung';

  @override
  String get conditionPoisoned => 'Vergiftet';

  @override
  String get conditionFrightened => 'Verängstigt';

  @override
  String get conditionGrappled => 'Gepackt';

  @override
  String get conditionPetrified => 'Versteinert';

  @override
  String get conditionCharmed => 'Bezaubert';

  @override
  String get conditionDeafened => 'Taub';

  @override
  String get conditionUnconscious => 'Bewusstlos';

  @override
  String get conditionProne => 'Liegend';

  @override
  String get conditionIncapacitated => 'Kampfunfähig';

  @override
  String get conditionInvisible => 'Unsichtbar';

  @override
  String get conditionSilenced => 'Stumm';

  @override
  String get conditionSleep => 'Schlafend';

  @override
  String get value => 'Wert';

  @override
  String get hpfor => 'HP für';

  @override
  String get currenthp => 'Aktuelle HP';

  @override
  String get maxhp => 'Maximale HP';

  @override
  String get temphp => 'Temporäre HP';

  @override
  String get addtracker => 'Neuen Tracker erstellen';

  @override
  String get edittracker => 'Tracker bearbeiten';

  @override
  String get tracker => 'Tracker';

  @override
  String get trackers => 'Trackers';

  @override
  String get deletetracker => 'Tracker löschen';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get maximumvalue => 'Maximaler Wert';

  @override
  String get currentvalue => 'Aktueller Wert';

  @override
  String get entertrackername => 'Trackername eingeben';

  @override
  String get trackername => 'Trackername';

  @override
  String get increaseTrackerValue => 'Wert erhöhen';

  @override
  String get decreaseTrackerValue => 'Wert verringern';

  @override
  String get trackerValueAtMaximum => 'Maximum erreicht';

  @override
  String get trackerValueExceedsMaximum =>
      'Aktueller Wert übersteigt das Maximum';

  @override
  String get resetsOnLongRest => 'Wird bei einer langen Rast zurückgesetzt';

  @override
  String get resetsOnShortRest => 'Wird bei einer kurzen Rast zurückgesetzt';

  @override
  String get addcondition => 'Zustand hinzufügen';

  @override
  String get choosecondition => 'Zustand auswählen';

  @override
  String get editcondition => 'Zustand bearbeiten';

  @override
  String get statistic => 'Statistik';

  @override
  String get inspiration => 'Inspiration';

  @override
  String get statuseffects => 'Status-Effekte';

  @override
  String get deletestatuseffect => 'Status-Effekt löschen';

  @override
  String get add => 'Hinzufügen';

  @override
  String get trait => 'Merkmal';

  @override
  String get traits => 'Merkmale';

  @override
  String get editTrait => 'Merkmal bearbeiten';

  @override
  String get addTrait => 'Merkmal hinzufügen';

  @override
  String get feature => 'Klassenmerkmal';

  @override
  String get addFeature => 'Klassenmerkmal hinzufügen';

  @override
  String get editFeature => 'Klassenmerkmal bearbeiten';

  @override
  String get proficiency => 'Übung';

  @override
  String get expertise => 'Expertise';

  @override
  String get jack => 'Alleskönner';

  @override
  String get skillAcrobatics => 'Akrobatik';

  @override
  String get skillArcana => 'Arkane Kenntnis';

  @override
  String get skillAthletics => 'Athletik';

  @override
  String get skillPerformance => 'Auftreten';

  @override
  String get skillIntimidation => 'Einschüchtern';

  @override
  String get skillSleightOfHand => 'Fingerfertigkeit';

  @override
  String get skillHistory => 'Geschichte';

  @override
  String get skillMedicine => 'Heilkunde';

  @override
  String get skillStealth => 'Heimlichkeit';

  @override
  String get skillAnimalHandling => 'Mit Tieren umgehen';

  @override
  String get skillInsight => 'Motiv erkennen';

  @override
  String get skillInvestigation => 'Nachforschung';

  @override
  String get skillNature => 'Naturkunde';

  @override
  String get skillReligion => 'Religion';

  @override
  String get skillDeception => 'Täuschen';

  @override
  String get skillSurvival => 'Überlebenskunst';

  @override
  String get skillPersuasion => 'Überzeugen';

  @override
  String get skillPerception => 'Wahrnehmung';

  @override
  String get updateAvailableTitle => 'Aktualisierung verfügbar';

  @override
  String updateAvailableContent(Object latestVersion, Object currentVersion) {
    return 'Eine neue Version ($latestVersion) ist erhältlich. Du verwendest Version $currentVersion.';
  }

  @override
  String get checkForUpdate => 'Auf Updates prüfen';

  @override
  String get checkingForUpdates => 'Suche nach Updates...';

  @override
  String get updateUpToDate => 'Du bist auf dem neuesten Stand.';

  @override
  String get updateCheckFailed =>
      'Updates konnten nicht geprüft werden. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String get updateNotNow => 'Später';

  @override
  String get updateVerifying => 'Download wird überprüft...';

  @override
  String get updateVerificationFailed =>
      'Die heruntergeladene Aktualisierung konnte nicht überprüft werden. Bitte versuche es erneut.';

  @override
  String get skip => 'Überspringen';

  @override
  String updateSkipNote(Object version) {
    return 'Für Version $version wirst du nicht erneut gefragt. Du kannst weiterhin manuell prüfen.';
  }

  @override
  String get update => 'Aktualisieren';

  @override
  String get downloadingTitle => 'Herunterladen...';

  @override
  String get downloadingContent =>
      'Bitte warten, die neue Version wird heruntergeladen.';

  @override
  String downloadProgress(String received, String total, String percent) {
    return '$received / $total ($percent%)';
  }

  @override
  String downloadProgressUnknown(String received) {
    return '$received heruntergeladen';
  }

  @override
  String get installPermissionTitle => 'Installation nicht erlaubt';

  @override
  String get installPermissionContent =>
      'Bitte erlaube dieser App die Installation von unbekannten Quellen in den Systemeinstellungen.';

  @override
  String get openSettings => 'Einstellungen öffnen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get updateFailedTitle => 'Aktualisierung fehlgeschlagen';

  @override
  String get updateFailedContent =>
      'Die Aktualisierung konnte nicht heruntergeladen oder installiert werden. Bitte versuche es später erneut.';

  @override
  String get ok => 'OK';

  @override
  String get attunement => 'Einstimmung';

  @override
  String get attunementLimit =>
      'Du kannst dich nur auf maximal 3 Gegenstände einstimmen.';

  @override
  String get attunementlimitReached => 'Einstimmungsgrenze erreicht.';

  @override
  String get skillAcrobaticsDescription =>
      'Führe agile Stunts und Manöver aus und behalte dabei Gleichgewicht und Koordination.';

  @override
  String get skillAnimalHandlingDescription =>
      'Beruhige, kontrolliere oder verstehe intuitiv das Verhalten von Tieren, um sie zu führen oder zu beeinflussen.';

  @override
  String get skillArcanaDescription =>
      'Erinnere dich an und wende Wissen über Magie, mystische Traditionen und alte Überlieferungen an.';

  @override
  String get skillAthleticsDescription =>
      'Führe körperliche Leistungen wie Klettern, Schwimmen, Springen und andere Kraft- und Ausdauerleistungen aus.';

  @override
  String get skillDeceptionDescription =>
      'Täusche andere überzeugend, indem du lügst, irreführst oder manipulativ handelst.';

  @override
  String get skillHistoryDescription =>
      'Erinnere dich an und interpretiere bedeutende historische Ereignisse, Kulturen und Legenden.';

  @override
  String get skillInsightDescription =>
      'Erkenne die wahren Absichten, Emotionen oder Motive anderer durch das Lesen ihrer Körpersprache und Sprache.';

  @override
  String get skillIntimidationDescription =>
      'Setze Drohungen, Gewalt oder eine einschüchternde Präsenz ein, um andere zu beeinflussen oder zu zwingen.';

  @override
  String get skillInvestigationDescription =>
      'Suche nach, analysiere und füge Hinweise zusammen, um Geheimnisse oder Rätsel zu lösen.';

  @override
  String get skillMedicineDescription =>
      'Diagnostiziere Krankheiten, behandle Wunden und leiste grundlegende medizinische Versorgung zur Stabilisierung Verletzter.';

  @override
  String get skillNatureDescription =>
      'Verstehe Pflanzen, Tiere, natürliche Zyklen und Überlebenstaktiken in der Wildnis.';

  @override
  String get skillPerceptionDescription =>
      'Erkenne versteckte Details, leise Geräusche oder Bewegungen, die anderen entgehen könnten.';

  @override
  String get skillPerformanceDescription =>
      'Unterhalte oder fessle ein Publikum durch Musik, Tanz, Schauspiel oder andere Ausdrucksformen.';

  @override
  String get skillPersuasionDescription =>
      'Überzeuge oder beeinflusse andere durch Vernunft, Charme oder ehrliche Appelle.';

  @override
  String get skillReligionDescription =>
      'Besitze Wissen über Götter, heilige Rituale, religiöse Bräuche und spirituelle Überlieferungen.';

  @override
  String get skillSleightOfHandDescription =>
      'Führe schnelle, präzise oder verdeckte manuelle Tricks aus, wie Taschendiebstahl oder Zauberkunststücke.';

  @override
  String get skillStealthDescription =>
      'Bewege dich lautlos und bleibe ungesehen, um einer Entdeckung zu entgehen.';

  @override
  String get skillSurvivalDescription =>
      'Spüre Kreaturen auf, jage nach Nahrung, finde Unterschlupf und navigiere in rauer Natur.';

  @override
  String get chooseCreationMethod =>
      'Wähle, wie du deinen Charakter erstellen möchtest:';

  @override
  String get blankCharacter => 'Leerer Charakterbogen';

  @override
  String get characterCreator => 'Charaktererstellung';

  @override
  String get confirmTooltip => 'Bestätigen';

  @override
  String get selectMethodHint => 'Methode auswählen';

  @override
  String get standardArray => 'Standardwerte';

  @override
  String get pointBuy => 'Punktekauf';

  @override
  String get roll4d6 => '4d6 würfeln, niedrigsten verwerfen';

  @override
  String get custom => 'Benutzerdefiniert';

  @override
  String get assignRacialBonuses => 'Volksbonus zuweisen:';

  @override
  String get assignBonusHint => 'Bonus zuweisen';

  @override
  String get selectValue => 'Wert auswählen';

  @override
  String get selectRoll => 'Wurf auswählen';

  @override
  String get roll => 'Wurf';

  @override
  String pointsUsed(Object pool, Object used) {
    return 'Punkte verwendet: $used / $pool';
  }

  @override
  String get pleaseAssignAll =>
      'Bitte weisen Sie alle sechs Fähigkeitswerte zu.';

  @override
  String rolledValuesLabel(Object values) {
    return 'Gewürfelte Werte: $values';
  }

  @override
  String get assignRolledValues => 'Gewürfelte Werte den Fähigkeiten zuweisen:';

  @override
  String get rollAllTooltip => 'Alle würfeln';

  @override
  String get chooserace => 'Spezies auswählen';

  @override
  String get choosebackground => 'Hintergrund auswählen';

  @override
  String get completeallsteps =>
      'Bitte schließe alle Schritte ab, bevor du den Charakter erstellst.';

  @override
  String get choosefeat => 'Wähle ein Merkmal';

  @override
  String get chooseskills => 'Wähle Fertigkeiten';

  @override
  String get setabilityscores => 'Attributswerte festlegen';

  @override
  String get selectSkillProficiencies => 'Wähle Fertigkeitsübungen';

  @override
  String get selectSkillExpertise => 'Wähle Fertigkeitsexpertisen';

  @override
  String availableSkillChoices(Object count) {
    return 'Verfügbare Fertigkeitsauswahlen: $count';
  }

  @override
  String selectUpToSkills(Object count) {
    return 'Wähle bis zu $count Fertigkeiten';
  }

  @override
  String get fromBackground => 'Vom Hintergrund';

  @override
  String get fromRace => 'Von der Spezies';

  @override
  String get choosespells => 'Zauber wählen';

  @override
  String get maximumspelllevel => 'Maximales Zauberstufe';

  @override
  String get nospellsavailable =>
      'Keine Zauber für diese Klasse und Stufe verfügbar.';

  @override
  String get done => 'Fertig';

  @override
  String usedpoints(Object used, Object pool) {
    return 'Verwendete Punkte: $used / $pool';
  }

  @override
  String rolledstats(Object values) {
    return 'Gewürfelte Werte: $values';
  }

  @override
  String get notrolledyet => 'Noch nicht gewürfelt';

  @override
  String get exitConfirmationMessage =>
      'Bist du sicher, dass du abbrechen möchtest? Dein Fortschritt geht verloren.';

  @override
  String get pressBackAgainToExit => 'Zum Beenden erneut zurückdrücken';

  @override
  String get exitCharacterCreator => 'Charaktererstellung beenden';

  @override
  String get session => 'Sitzung';

  @override
  String get hostSession => 'Sitzung hosten';

  @override
  String get joinedSession => 'Beigetretene Sitzung';

  @override
  String get sessionSettings => 'Sitzungseinstellungen';

  @override
  String get showPlayerHP => 'Spieler HP für Clients anzeigen';

  @override
  String get showPlayerAC => 'Spieler AC für Clients anzeigen';

  @override
  String get unnamedSession => 'Unbenannte Sitzung';

  @override
  String hostingSessionMessage(Object sessionName) {
    return 'Hoste \"$sessionName\"';
  }

  @override
  String get chooseCharacter => 'Charakter wählen';

  @override
  String get noCharactersFound =>
      'Keine Charaktere gefunden. Bitte erstelle zuerst einen.';

  @override
  String get selectYourCharacter => 'Wähle deinen Charakter';

  @override
  String get pleaseSelectCharacter => 'Bitte wähle einen Charakter!';

  @override
  String get join => 'Beitreten';

  @override
  String get enterSessionNameHint => 'Sitzungsname eingeben...';

  @override
  String get serverRunning => 'Server läuft...';

  @override
  String get startHosting => 'Hosting starten';

  @override
  String get searchingForSessions => 'Suche nach Sitzungen...';

  @override
  String get hostStartFailed =>
      'Hosting konnte nicht gestartet werden. Möglicherweise wird der Port bereits verwendet.';

  @override
  String get joinConnectionFailed =>
      'Verbindung zur Sitzung fehlgeschlagen. Prüfe Adresse, Port und Netzwerk.';

  @override
  String get joinRejected => 'Der Host hat die Verbindung abgelehnt.';

  @override
  String get discoveryFailed =>
      'Die Suche nach Sitzungen im Netzwerk ist fehlgeschlagen.';

  @override
  String get discoveryEmptyTitle => 'Keine Sitzungen gefunden';

  @override
  String get discoveryEmptyMessage =>
      'Stelle sicher, dass der Host im selben Netzwerk ist und hostet, und versuche es erneut oder verbinde per IP.';

  @override
  String get connectByIp => 'Per IP verbinden';

  @override
  String get creatorNeedsCompendium =>
      'Die geführte Erstellung benötigt Klassen, Spezies und Hintergründe im Kompendium. Importiere ein Kompendium, um sie zu aktivieren.';

  @override
  String get unknownPlayer => 'Unbekannter Spieler';

  @override
  String get wikiSaveDialogTitle => 'Kompendium speichern';

  @override
  String featureAdded(String name) {
    return 'Merkmal $name erfolgreich hinzugefügt!';
  }

  @override
  String get selectAbilityIncreases => 'Attributserhöhungen auswählen';

  @override
  String get selectAbilities => 'Attribute auswählen';

  @override
  String get selectSavingThrowsAndSkills =>
      'Rettungswürfe & Fertigkeiten auswählen';

  @override
  String get sizeTiny => 'Winzig';

  @override
  String get sizeSmall => 'Klein';

  @override
  String get sizeMedium => 'Mittelgroß';

  @override
  String get sizeLarge => 'Groß';

  @override
  String get sizeHuge => 'Riesig';

  @override
  String get sizeGargantuan => 'Gewaltig';

  @override
  String wikiImportFileInfo(String name, String size, Object entries) {
    return 'Datei: $name · $size · $entries Einträge';
  }

  @override
  String get removePlayer => 'Spieler entfernen';

  @override
  String removePlayerConfirm(String name) {
    return '$name aus der Initiativliste entfernen?';
  }

  @override
  String get sessionEndedTitle => 'Sitzung beendet';

  @override
  String get sessionEndedMessage => 'Die Verbindung zum Host wurde getrennt.';

  @override
  String get backToHome => 'Zurück zur Startseite';

  @override
  String get rejoin => 'Erneut beitreten';

  @override
  String get quitSessionConfirm => 'Sitzung verlassen?';

  @override
  String get quitSessionConfirmMessage =>
      'Du verlässt die Sitzung und teilst deine Charakterwerte nicht mehr.';

  @override
  String get combatantNameRequired => 'Gib einen Namen ein.';

  @override
  String get invalidNumber => 'Gib eine gültige Zahl ein.';

  @override
  String get acInvalid => 'Gib eine Rüstungsklasse von 0 oder mehr ein.';

  @override
  String get ipAddressLabel => 'IP-Adresse';

  @override
  String get portLabel => 'Port';

  @override
  String get invalidAddress =>
      'Gib eine gültige IP-Adresse und einen Port ein.';

  @override
  String get connectingToSession => 'Verbinde...';

  @override
  String get unknownSession => 'Unbekannte Sitzung';

  @override
  String get hostGame => 'Spiel hosten';

  @override
  String get joinGame => 'Spiel beitreten';

  @override
  String get sessionLobby => 'D&D Sitzungslobby';

  @override
  String get confirmStopHosting => 'Hosting beenden bestätigen';

  @override
  String get stopHostingWarning =>
      'Möchtest du das Hosting dieser Sitzung wirklich beenden? Alle Spieler werden getrennt.';

  @override
  String get stopHosting => 'Hosting beenden';

  @override
  String setInitiativeFor(Object playerName) {
    return 'Initiative festlegen für $playerName';
  }

  @override
  String hostingSessionTitle(Object sessionName) {
    return 'Hosting: $sessionName';
  }

  @override
  String get sessionInfo => 'Sitzungsinformationen';

  @override
  String get connectedPlayers => 'Verbundene Spieler:';

  @override
  String get nextTurn => 'Nächster Zug';

  @override
  String get noPlayersConnected => 'Noch keine Spieler verbunden.';

  @override
  String get initiativeLabel => 'Initiative: ';

  @override
  String get addMonsterNpc => 'Monster/NPC hinzufügen';

  @override
  String get viewFullDetails => 'Alle Details anzeigen';

  @override
  String get editName => 'Name bearbeiten';

  @override
  String get editHp => 'Trefferpunkte bearbeiten';

  @override
  String get decreaseHp => 'HP verringern';

  @override
  String get increaseHp => 'HP erhöhen (gedrückt halten)';

  @override
  String get editProfileImage => 'Profilbild bearbeiten';

  @override
  String get editAc => 'AC bearbeiten';

  @override
  String editNameFor(Object name) {
    return 'Name bearbeiten für $name';
  }

  @override
  String editHpFor(Object name) {
    return 'HP bearbeiten für $name';
  }

  @override
  String editAcFor(Object name) {
    return 'AC bearbeiten für $name';
  }

  @override
  String get armorClass => 'Rüstungsklasse';

  @override
  String sessionTitle(Object sessionName) {
    return 'Sitzung: $sessionName';
  }

  @override
  String get loading => 'Lädt...';

  @override
  String get quitSession => 'Sitzung verlassen';

  @override
  String get playersAndInitiative => 'Spieler & Initiative:';

  @override
  String get you => 'Du';

  @override
  String get monsterNpc => 'Monster/NPC';

  @override
  String get player => 'Spieler';

  @override
  String get basicInfo => 'Grundinformationen';

  @override
  String get combatStats => 'Kampfwerte';

  @override
  String get abilityScores => 'Attributswerte';

  @override
  String get otherStats => 'Weitere Werte';

  @override
  String get str => 'STÄ';

  @override
  String get dex => 'GES';

  @override
  String get con => 'KON';

  @override
  String get int => 'INT';

  @override
  String get wis => 'WEI';

  @override
  String get cha => 'CHA';

  @override
  String get savesOptional => 'Rettungswürfe (optional)';

  @override
  String get skillsOptional => 'Fertigkeiten (optional)';

  @override
  String get resistancesOptional => 'Resistenzen (optional)';

  @override
  String get vulnerabilitiesOptional => 'Anfälligkeiten (optional)';

  @override
  String get immunitiesOptional => 'Immunitäten (optional)';

  @override
  String get conditionImmunitiesOptional => 'Zustandsimmunitäten (optional)';

  @override
  String get sensesOptional => 'Sinne (optional)';

  @override
  String get languagesOptional => 'Sprachen (optional)';

  @override
  String get speed => 'Bewegung';

  @override
  String get addMonster => 'Monster hinzufügen';

  @override
  String get addRace => 'Spezies hinzufügen';

  @override
  String get addBackground => 'Hintergrund hinzufügen';

  @override
  String get addClass => 'Klasse hinzufügen';

  @override
  String get addSpellWiki => 'Zauber hinzufügen';

  @override
  String get addTalent => 'Merkmal hinzufügen';

  @override
  String get addFeat => 'Merkmal hinzufügen';

  @override
  String get setHitPoints => 'Trefferpunkte festlegen';

  @override
  String get hitPoints => 'Trefferpunkte';

  @override
  String get hpMethod => 'TP-Methode';

  @override
  String get rollHp => 'Würfeln';

  @override
  String get medianHp => 'Median';

  @override
  String get customHp => 'Benutzerdefiniert';

  @override
  String get hitDie => 'Trefferwürfel';

  @override
  String get constitutionModifier => 'Konstitutionsmodifikator';

  @override
  String get reroll => 'Neu würfeln';

  @override
  String levelHp(Object level, Object hp) {
    return 'Stufe $level: $hp TP';
  }

  @override
  String get maxLevel => '(Max)';

  @override
  String get totalHp => 'Gesamt-TP';

  @override
  String totalHpValue(Object hp) {
    return 'Gesamt-TP: $hp';
  }

  @override
  String get pleaseSetValidHp => 'Bitte gültige TP festlegen';

  @override
  String hpDisplay(Object hp) {
    return 'TP: $hp';
  }

  @override
  String get joinFoundryVtt => 'Foundry VTT beitreten';

  @override
  String get foundryConnect => 'Mit Foundry VTT verbinden';

  @override
  String get foundryUrl => 'Foundry Server URL';

  @override
  String get foundryUrlHint => 'z.B. 192.168.1.50:30000';

  @override
  String get foundryUserId => 'Benutzer-ID';

  @override
  String get foundryPassword => 'Passwort';

  @override
  String get foundryConnecting => 'Verbinde...';

  @override
  String get foundryConnected => 'Mit Foundry VTT verbunden';

  @override
  String get foundryConnectionFailed => 'Verbindung fehlgeschlagen';

  @override
  String get foundryAuthFailed => 'Authentifizierung fehlgeschlagen';

  @override
  String get foundryModuleNotActive =>
      'BonoDND Bridge Modul nicht aktiv in Foundry';

  @override
  String get foundryDisconnect => 'Trennen';

  @override
  String get foundryNoScene => 'Keine aktive Szene';

  @override
  String foundryRound(Object round) {
    return 'Runde $round';
  }

  @override
  String foundryTurn(Object turn) {
    return 'Zug $turn';
  }

  @override
  String foundryCombatActive(Object round) {
    return 'Kampf: Runde $round';
  }

  @override
  String get foundryTokenDetails => 'Token-Details';

  @override
  String get foundryDamage => 'Schaden';

  @override
  String get foundryHeal => 'Heilen';

  @override
  String get foundryApply => 'Anwenden';

  @override
  String get foundryConditions => 'Zustände';

  @override
  String get foundryAmount => 'Betrag';

  @override
  String get foundryCharacters => 'Charaktere';

  @override
  String get foundryNoCharacters => 'Keine eigenen Charaktere gefunden';

  @override
  String get foundryLoadingCharacters => 'Lade Charaktere...';

  @override
  String get foundrySpellSlots => 'Zauberplätze';

  @override
  String get foundryCurrency => 'Währung';

  @override
  String get foundryAbilityScores => 'Attributswerte';

  @override
  String get foundryProfileDetails => 'Charakterdetails';

  @override
  String get foundryPersonality => 'Persönlichkeit';

  @override
  String get foundrySubclass => 'Unterklasse';

  @override
  String get foundrySize => 'Größe';

  @override
  String get foundryCreatureType => 'Kreaturentyp';

  @override
  String get foundryIdeals => 'Ideale';

  @override
  String get foundryBonds => 'Bindungen';

  @override
  String get foundryFlaws => 'Makel';

  @override
  String get foundryBiography => 'Biografie';

  @override
  String get foundryProficiencies => 'Übung und Resistenzen';

  @override
  String get foundryLanguages => 'Sprachen';

  @override
  String get foundryWeaponProficiencies => 'Waffenübungen';

  @override
  String get foundryArmorProficiencies => 'Rüstungsübungen';

  @override
  String get foundryToolProficiencies => 'Werkzeugübungen';

  @override
  String get foundryResistances => 'Schadensresistenzen';

  @override
  String get foundryImmunities => 'Schadensimmunitäten';

  @override
  String get foundryVulnerabilities => 'Schadensanfälligkeiten';

  @override
  String get foundryConditionImmunities => 'Zustandsimmunitäten';

  @override
  String get foundryWeapons => 'Waffen';

  @override
  String get foundrySpells => 'Zauber';

  @override
  String get foundryExhaustion => 'Erschöpfung';

  @override
  String get foundryInspiration => 'Inspiration';

  @override
  String get foundryDeathSaves => 'Todesrettungswürfe';

  @override
  String get foundrySenses => 'Sinne';

  @override
  String get appTagline => 'D&D Begleiter-Kompendium';

  @override
  String get homeHeroTitle => 'Halle der Helden';

  @override
  String get homeHeroSubtitle =>
      'Verwalte deine Charaktere, dein Wissen und deine Spielrunden.';

  @override
  String get quickActions => 'Schnellzugriff';

  @override
  String get characters => 'Charaktere';

  @override
  String get searchCharacters => 'Charaktere durchsuchen...';

  @override
  String get openCharacter => 'Charakterbogen öffnen';

  @override
  String get moreActions => 'Weitere Aktionen';

  @override
  String get noCharactersMessage =>
      'Erschaffe deinen ersten Helden oder importiere einen bestehenden Charakterbogen, um dein Abenteuer zu beginnen.';

  @override
  String get quickWikiSubtitle => 'Zauber, Gegenstände, Klassen & mehr';

  @override
  String get quickSessionSubtitle => 'Runde leiten oder beitreten';

  @override
  String sessionHostingStatus(Object name) {
    return 'Hostet: $name';
  }

  @override
  String sessionConnectedStatus(Object name) {
    return 'Verbunden: $name';
  }

  @override
  String get quickSettingsSubtitle => 'Darstellung, Sprache & Updates';

  @override
  String get creationCreatorHint => 'Schrittweise geführte Erstellung';

  @override
  String get creationBlankHint => 'Mit einem leeren Charakterbogen beginnen';

  @override
  String get appearance => 'Darstellung';

  @override
  String get appearanceSubtitle => 'Wähle, wie BonoDND aussieht';

  @override
  String get themeSubtitle => 'Dunkle Fantasie oder helles Pergament-Design';

  @override
  String get languageSubtitle => 'Sprache der Oberfläche';

  @override
  String get updates => 'Updates';

  @override
  String get updatesSubtitle => 'Nach einer neueren Version von BonoDND suchen';

  @override
  String get aboutSection => 'Über die App';

  @override
  String get creditsLicenses => 'Mitwirkende & Lizenzen';

  @override
  String get iconAttribution =>
      'Icons: Intrinsical\'s D&D 5e Icon Set von David Kor Kian Wei, lizenziert unter CC BY-SA 4.0.';

  @override
  String get fontsAttribution =>
      'Schriftarten: Cinzel und Inter, lizenziert unter der SIL Open Font License 1.1.';

  @override
  String get appDescription =>
      'Ein Dungeons-&-Dragons-Begleiter für Charaktere, Kompendiumwissen und Spielrunden.';

  @override
  String get exportFormatHint => 'Wähle ein Exportformat';

  @override
  String get tabCombat => 'Kampf';

  @override
  String get tabStats => 'Werte';

  @override
  String get currency => 'Währung';

  @override
  String get noItemsYet =>
      'Dein Gepäck ist leer. Füge einen Gegenstand hinzu, um zu beginnen.';

  @override
  String get noWeaponsYet =>
      'Noch keine Waffen. Füge deinem Arsenal eine Waffe hinzu.';

  @override
  String get noSpellsYet =>
      'Noch keine Zauber. Füge deinem Zauberbuch einen Zauber hinzu.';

  @override
  String get noNotesYet =>
      'Noch keine Notizen. Füge eine Notiz hinzu und dokumentiere dein Abenteuer.';

  @override
  String get searchSpells => 'Zauber durchsuchen...';

  @override
  String get searchNotes => 'Notizen durchsuchen...';

  @override
  String get searchWeapons => 'Waffen durchsuchen...';

  @override
  String get spellbook => 'Zauberbuch';

  @override
  String get weaponsArsenal => 'Waffen';

  @override
  String get journal => 'Journal';

  @override
  String get itemsList => 'Gegenstände';

  @override
  String get spellcasting => 'Zauberwirken';

  @override
  String get lastPlayed => 'Zuletzt gespielt';

  @override
  String get characterDeleted => 'Charakter gelöscht';

  @override
  String get characterCreated => 'Charakter erstellt';

  @override
  String get saving => 'Speichern...';

  @override
  String get saved => 'Gespeichert';

  @override
  String get saveFailed => 'Speichern fehlgeschlagen';

  @override
  String get operationFailed =>
      'Etwas ist schiefgelaufen. Bitte erneut versuchen.';

  @override
  String get deleted => 'Gelöscht';

  @override
  String get clearSearch => 'Suche löschen';

  @override
  String get searchItems => 'Gegenstände durchsuchen...';

  @override
  String get searchWiki => 'Wiki durchsuchen...';

  @override
  String get compendium => 'Kompendium';

  @override
  String get compendiumSubtitle =>
      'Zauber, Monster, Gegenstände und mehr entdecken';

  @override
  String get searchCompendium => 'Kompendium durchsuchen...';

  @override
  String get browseCategories => 'Kategorien';

  @override
  String get continueReading => 'Weiterlesen';

  @override
  String get favorites => 'Favoriten';

  @override
  String get addFavorite => 'Zu Favoriten hinzufügen';

  @override
  String get removeFavorite => 'Aus Favoriten entfernen';

  @override
  String entryCount(String count) {
    return '$count Einträge';
  }

  @override
  String showingResults(String shown, String total) {
    return '$shown von $total';
  }

  @override
  String get titleMatches => 'Namensübereinstimmungen';

  @override
  String get descriptionMatches => 'In Beschreibungen';

  @override
  String get clearFilters => 'Filter zurücksetzen';

  @override
  String get compendiumEmptyTitle => 'Kompendium ist leer';

  @override
  String get compendiumEmptyMessage =>
      'Importiere eine Wiki-XML-Datei, um loszulegen.';

  @override
  String get startTypingSearch =>
      'Tippe, um Namen und Beschreibungen zu durchsuchen.';

  @override
  String get favoritesHint =>
      'Markiere Einträge mit dem Stern, um sie griffbereit zu halten.';

  @override
  String get slotsUsed => 'Verbraucht';

  @override
  String get useSpellSlot => 'Slot als verbraucht markieren';

  @override
  String get restoreSpellSlot => 'Slot wiederherstellen';

  @override
  String get currentTurn => 'Aktueller Zug';

  @override
  String get rest => 'Rast';

  @override
  String get tapToEdit => 'Zum Bearbeiten tippen';

  @override
  String get noConditionsYet => 'Keine aktiven Zustände';

  @override
  String get noTrackersYet => 'Noch keine Tracker';

  @override
  String get noCompanionsYet => 'Noch keine Begleiter oder Beschwörungen';

  @override
  String get chooseitems => 'Gegenstände wählen';

  @override
  String get nameRequired => 'Bitte einen Charakternamen eingeben';

  @override
  String get itemNameRequired => 'Bitte einen Gegenstandsnamen eingeben';

  @override
  String get weaponNameRequired => 'Bitte einen Waffennamen eingeben';

  @override
  String get spellNameRequired => 'Bitte einen Zauberspruch-Namen eingeben';

  @override
  String get featNameRequired => 'Bitte einen Merkmalsnamen eingeben';

  @override
  String get stepsComplete => 'Schritte abgeschlossen';

  @override
  String get wikiNotAvailable => 'Wiki nicht verfügbar';

  @override
  String get imported => 'importiert';

  @override
  String get noSearchResultsHint => 'Versuche einen anderen Suchbegriff.';

  @override
  String get navCharacter => 'Charakter';

  @override
  String get navSpells => 'Zauber';

  @override
  String get navWeapons => 'Waffen';

  @override
  String get navEquipment => 'Ausrüstung';

  @override
  String get navMore => 'Mehr';

  @override
  String get quickNotesSubtitle => 'Hintergrund, Persönlichkeit & Merkmale';

  @override
  String get appStatus => 'App-Status';

  @override
  String get characterProfile => 'Charakterprofil';

  @override
  String get characterProfileSubtitle => 'Details, Aussehen & Biografie';

  @override
  String get notesSubtitle => 'Charakternotizen, Quests & Erinnerungen';

  @override
  String get profileDetailsTab => 'Details';

  @override
  String get profileAppearanceTab => 'Erscheinung';

  @override
  String get profilePersonalityTab => 'Persönlichkeit';

  @override
  String get profileBiographyTab => 'Biografie';

  @override
  String get profileProficiencies => 'Fertigkeiten';

  @override
  String get profileAppearanceHint =>
      'Beschreibe das Aussehen deines Charakters, besondere Merkmale, Kleidung, Narben und weitere Details...';

  @override
  String get profilePersonalityTraitsHint =>
      'Wie verhält sich dein Charakter? Welche Eigenschaften fallen anderen auf?';

  @override
  String get profileIdealsHint =>
      'Wofür steht dein Charakter? Welche Prinzipien leiten ihn?';

  @override
  String get profileBondsHint =>
      'Mit wem oder was ist dein Charakter verbunden?';

  @override
  String get profileFlawsHint =>
      'Welche Schwächen, Ängste oder Fehler hat dein Charakter?';

  @override
  String get profileBiographyHint =>
      'Schreibe die Hintergrundgeschichte deines Charakters...';

  @override
  String get newNote => 'Neue Notiz';

  @override
  String get editNote => 'Notiz bearbeiten';

  @override
  String get deleteNote => 'Notiz löschen';

  @override
  String get deleteNoteConfirm => 'Diese Notiz wirklich löschen?';

  @override
  String get noteTitleHint => 'Notiztitel';

  @override
  String get noteContentHint => 'Schreibe deine Notiz...';

  @override
  String get noteCategory => 'Kategorie';

  @override
  String get untitledNote => 'Unbenannte Notiz';

  @override
  String get noteNoContent => 'Noch kein Inhalt';

  @override
  String get pinNote => 'Anheften';

  @override
  String get unpinNote => 'Lösen';

  @override
  String get noteSort => 'Sortieren';

  @override
  String get noteSortModifiedNewest => 'Geändert: neueste zuerst';

  @override
  String get noteSortModifiedOldest => 'Geändert: älteste zuerst';

  @override
  String get noteSortCreatedNewest => 'Erstellt: neueste zuerst';

  @override
  String get noteSortCreatedOldest => 'Erstellt: älteste zuerst';

  @override
  String get allCategories => 'Alle';

  @override
  String get noCategory => 'Keine Kategorie';

  @override
  String get noteCategoryGeneral => 'Allgemein';

  @override
  String get noteCategoryQuest => 'Quest';

  @override
  String get noteCategoryNpc => 'NPC';

  @override
  String get noteCategoryLocation => 'Ort';

  @override
  String get noteCategoryLore => 'Weltwissen';

  @override
  String get noteCategorySession => 'Sitzung';

  @override
  String get noteCategoryItems => 'Gegenstände';

  @override
  String get noteCategoryMisc => 'Sonstiges';

  @override
  String get noNotesFound => 'Keine passenden Notizen gefunden.';

  @override
  String get noFeatsYet => 'Noch keine Merkmale.';

  @override
  String get notesLoadError => 'Notizen konnten nicht geladen werden.';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get wikiUnspecified => 'Nicht angegeben';

  @override
  String get wikiCustomSource => 'Benutzerdefiniert';

  @override
  String get wikiModified => 'Geändert';

  @override
  String get wikiEdition => 'Edition';

  @override
  String get wikiAllEditions => 'Alle Editionen';

  @override
  String get wikiAllSources => 'Alle Quellen';

  @override
  String get wikiSource => 'Quelle';

  @override
  String get wikiRelated => 'Verwandt';

  @override
  String get wikiOtherVersions => 'Andere Versionen';

  @override
  String get wikiOverview => 'Übersicht';

  @override
  String get wikiAtAGlance => 'Auf einen Blick';

  @override
  String get wikiContents => 'Inhalt';

  @override
  String get wikiFeatures => 'Merkmale';

  @override
  String get wikiClassFeatures => 'Klassenmerkmale';

  @override
  String get wikiSpellcasting => 'Zauberwirken';

  @override
  String get wikiStartingEquipment => 'Startausrüstung';

  @override
  String get wikiStartingWealth => 'Startvermögen';

  @override
  String get wikiStatistics => 'Werte';

  @override
  String get wikiStealth => 'Heimlichkeit';

  @override
  String get wikiDetails => 'Details';

  @override
  String get wikiBenefits => 'Vorteile';

  @override
  String get wikiSpecialRules => 'Besondere Regeln';

  @override
  String get wikiEnvironment => 'Umgebung';

  @override
  String get wikiSpellsForClass => 'Zauber';

  @override
  String get wikiImportPreviewTitle => 'Importvorschau';

  @override
  String get wikiImportPreparing => 'Datei wird analysiert...';

  @override
  String get wikiImportApplying => 'Importiere...';

  @override
  String get wikiImportMerge => 'Zusammenführen';

  @override
  String get wikiImportReplaceAll => 'Alles ersetzen';

  @override
  String get wikiImportMergeHint =>
      'Fügt neue Einträge hinzu, aktualisiert importierte Einträge und schützt eigene oder geänderte Einträge.';

  @override
  String get wikiImportReplaceHint =>
      'Löscht alle vorhandenen Kompendium-Einträge (auch eigene), bevor importiert wird. Eine Sicherung wird automatisch erstellt.';

  @override
  String get wikiImportNew => 'Neu';

  @override
  String get wikiImportUpdated => 'Aktualisiert';

  @override
  String get wikiImportUnchanged => 'Unverändert';

  @override
  String get wikiImportProtected => 'Geschützte Konflikte';

  @override
  String get wikiImportSkipped => 'Übersprungen';

  @override
  String get wikiImportSources => 'Primärquellen';

  @override
  String get wikiImportAdditionalSources => 'Ebenfalls referenziert';

  @override
  String get wikiImportWarnings => 'Warnungen';

  @override
  String get wikiImportApply => 'Importieren';

  @override
  String get wikiImportCancel => 'Abbrechen';

  @override
  String get wikiImportReplaceConfirmTitle => 'Alles ersetzen?';

  @override
  String get wikiImportReplaceConfirmMessage =>
      'Alle vorhandenen Kompendium-Einträge werden gelöscht. Vorher wird automatisch eine Sicherung erstellt.';

  @override
  String wikiImportSuccess(String added, String updated, String conflicts) {
    return '$added neu, $updated aktualisiert, $conflicts geschützt';
  }

  @override
  String wikiImportBackup(String path) {
    return 'Sicherung: $path';
  }

  @override
  String get noteAddText => 'Text';

  @override
  String get noteAddImage => 'Bild';

  @override
  String get noteAddDrawing => 'Zeichnung';

  @override
  String get noteImage => 'Bild';

  @override
  String get noteImages => 'Bilder';

  @override
  String get noteDrawing => 'Zeichnung';

  @override
  String get noteDrawings => 'Zeichnungen';

  @override
  String get noteImageLoading => 'Bild wird verarbeitet...';

  @override
  String get noteImageUnavailable => 'Bild nicht verfügbar';

  @override
  String get noteImageInsertFailed => 'Bild konnte nicht eingefügt werden.';

  @override
  String get noteDrawingUnavailable => 'Zeichnung nicht verfügbar';

  @override
  String get noteDrawingTitle => 'Zeichnen';

  @override
  String get noteDrawingToolPen => 'Stift';

  @override
  String get noteDrawingToolEraser => 'Radierer';

  @override
  String get noteDrawingColor => 'Farbe';

  @override
  String get noteDrawingCustomColor => 'Eigene Farbe';

  @override
  String get noteDrawingPenSize => 'Stiftgröße';

  @override
  String get noteDrawingHue => 'Farbton';

  @override
  String get noteDrawingSaturation => 'Sättigung';

  @override
  String get noteDrawingValue => 'Helligkeit';

  @override
  String get reorderNoteBlock => 'Block verschieben';

  @override
  String get noteDrawingUndo => 'Rückgängig';

  @override
  String get noteDrawingRedo => 'Wiederholen';

  @override
  String get noteDrawingClear => 'Leinwand leeren';

  @override
  String get noteDrawingSaveFailed =>
      'Zeichnung konnte nicht gespeichert werden.';

  @override
  String get noteReplaceImage => 'Bild ersetzen';

  @override
  String get noteReplaceAction => 'Ersetzen';

  @override
  String get noteReplaceAnnotatedImageConfirm =>
      'Wenn du dieses Bild ersetzt, wird seine Annotation entfernt.';

  @override
  String get noteImageSourceTitle => 'Bild hinzufügen';

  @override
  String get noteChooseFromGallery => 'Aus Galerie wählen';

  @override
  String get noteTakePhoto => 'Foto aufnehmen';

  @override
  String get noteCameraPermissionDenied =>
      'Für ein Foto wird Kamerazugriff benötigt.';

  @override
  String get noteCameraUnavailable =>
      'Kamera ist auf diesem Gerät nicht verfügbar.';

  @override
  String get noteAnnotateTitle => 'Annotieren';

  @override
  String get noteAnnotateImage => 'Bild annotieren';

  @override
  String get noteEditAnnotation => 'Annotation bearbeiten';

  @override
  String get noteClearAnnotations => 'Annotationen löschen';

  @override
  String get noteAnnotationSaveFailed =>
      'Annotation konnte nicht gespeichert werden.';

  @override
  String get noteAnnotationHintTouch =>
      'Mit einem Finger zeichnen · Mit zwei Fingern zoomen und verschieben';

  @override
  String get noteAnnotationHintDesktop =>
      'Ziehen zum Zeichnen · Scrollen zum Zoomen · Leertaste halten und ziehen zum Verschieben';

  @override
  String get noteRemoveAnnotation => 'Annotation entfernen';

  @override
  String get noteRemoveAnnotationTitle => 'Annotation entfernen?';

  @override
  String get noteRemoveAnnotationConfirm =>
      'Die Zeichnung über dem Bild wird entfernt. Das Bild selbst bleibt unverändert.';

  @override
  String get noteRemoveAnnotatedImageTitle => 'Annotiertes Bild entfernen?';

  @override
  String get noteRemoveAnnotatedImageConfirm =>
      'Das Bild und seine Annotation werden entfernt.';

  @override
  String get noteRemoveBlock => 'Entfernen';

  @override
  String get hpMaxInvalid =>
      'Gib eine maximale Trefferpunktzahl von 0 oder mehr ein.';

  @override
  String get hpValueInvalid =>
      'Gib einen Wert zwischen 0 und der maximalen Trefferpunktzahl ein.';

  @override
  String get noteCanvasClearConfirm =>
      'Die gesamte Zeichenfläche leeren? Dies kann nicht rückgängig gemacht werden.';

  @override
  String get noteRemoveBlockTitle => 'Diesen Block entfernen?';

  @override
  String get noteRemoveBlockConfirm =>
      'Dieser Block wird dauerhaft aus der Notiz entfernt. Dies kann nicht rückgängig gemacht werden.';

  @override
  String deleteNoteMediaConfirm(String title, Object images, Object drawings) {
    return '\"$title\" mit $images Bild(ern) und $drawings Zeichnung(en) löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get noteImageSize => 'Bildgröße';

  @override
  String get noteSizeSmall => 'Klein';

  @override
  String get noteSizeMedium => 'Mittel';

  @override
  String get noteSizeFull => 'Volle Breite';

  @override
  String get noteEditDrawing => 'Zeichnung bearbeiten';

  @override
  String get wikiSelect => 'Auswählen';

  @override
  String get wikiSelected => 'Ausgewählt';

  @override
  String get wikiClearSelection => 'Leeren';

  @override
  String wikiSelectedCount(Object count) {
    return '$count ausgewählt';
  }

  @override
  String wikiImportCount(Object count, Object items) {
    return '$count $items importieren';
  }

  @override
  String wikiSelectCount(Object count, Object items) {
    return '$count $items auswählen';
  }

  @override
  String wikiImportedCount(Object count, Object items) {
    return '$count $items importiert';
  }

  @override
  String wikiAddedCount(Object count, Object items) {
    return '$count $items hinzugefügt';
  }

  @override
  String get wikiVersatile => 'Vielseitig';

  @override
  String get wikiProperties => 'Eigenschaften';

  @override
  String get wikiMagicItem => 'Magischer Gegenstand';

  @override
  String get wikiWeaponType => 'Waffentyp';

  @override
  String get wikiMelee => 'Nahkampf';

  @override
  String get wikiRanged => 'Fernkampf';

  @override
  String get wikiImportSpellsTitle => 'Zauber importieren';

  @override
  String get wikiImportItemsTitle => 'Gegenstände importieren';

  @override
  String get wikiImportCreaturesTitle => 'Kreaturen importieren';

  @override
  String get wikiImportWeaponsTitle => 'Waffen importieren';

  @override
  String get wikiImportSpellsFromWiki => 'Zauber aus Wiki importieren';

  @override
  String get wikiImportWeaponsFromWiki => 'Waffen aus Wiki importieren';

  @override
  String get wikiImportItemsFromWiki => 'Gegenstände aus Wiki importieren';

  @override
  String get wikiNewSpell => 'Neuer Zauber';

  @override
  String get wikiNewWeapon => 'Neue Waffe';

  @override
  String get wikiNewItem => 'Neuer Gegenstand';

  @override
  String wikiCreatorSpellContext(Object className, Object maxLevel) {
    return 'Es werden nur $className-Zauber bis Grad $maxLevel angezeigt';
  }

  @override
  String get archiveFormatTitle => 'BonoDND-Archiv';

  @override
  String get archiveFormatSubtitle =>
      'Charakter, Notizen und Medien (.bdnd.zip)';

  @override
  String get whatsNew => 'Was ist neu';

  @override
  String get whatsNewSubtitle => 'Das ist neu in dieser Version.';

  @override
  String get whatsNewFeatures => 'Neue Funktionen';

  @override
  String get whatsNewImprovements => 'Verbesserungen';

  @override
  String get whatsNewFixes => 'Fehlerbehebungen';

  @override
  String get whatsNewGotIt => 'Verstanden';

  @override
  String get whatsNewSettingsSubtitle =>
      'Aktuelle und frühere Versionen ansehen';

  @override
  String creatorStepOf(Object current, Object total) {
    return 'Schritt $current von $total';
  }

  @override
  String get creatorSteps => 'Schritte';

  @override
  String get creatorBack => 'Zurück';

  @override
  String get creatorContinue => 'Weiter';

  @override
  String get creatorSkipForNow => 'Überspringen';

  @override
  String get creatorCreateCharacter => 'Charakter erstellen';

  @override
  String get creatorStepOverviewTitle => 'Erstellungsschritte';

  @override
  String get creatorStepCompleted => 'Abgeschlossen';

  @override
  String get creatorStepCurrent => 'Aktuell';

  @override
  String get creatorStepSkipped => 'Übersprungen';

  @override
  String get creatorStepLocked => 'Noch nicht verfügbar';

  @override
  String get creatorStepIdentity => 'Identität';

  @override
  String get creatorStepOrigin => 'Herkunft';

  @override
  String get creatorStepFeat => 'Merkmal';

  @override
  String get creatorStepAbilities => 'Attributwerte';

  @override
  String get creatorStepSkills => 'Fertigkeiten';

  @override
  String get creatorStepSpells => 'Zauber';

  @override
  String get creatorStepEquipment => 'Ausrüstung';

  @override
  String get creatorStepHitPoints => 'Trefferpunkte';

  @override
  String get creatorStepReview => 'Prüfen & Erstellen';

  @override
  String get creatorOptional => 'Optional';

  @override
  String get creatorRequired => 'Erforderlich';

  @override
  String get creatorInvalidationTitle => 'Abhängige Auswahlen ersetzen?';

  @override
  String creatorInvalidationMessage(Object steps) {
    return 'Durch diese Änderung werden folgende abgeschlossene Schritte geleert:\n$steps';
  }

  @override
  String get creatorReplace => 'Auswahlen ersetzen';

  @override
  String get creatorNameTooLong => 'Der Name ist zu lang.';

  @override
  String get creatorCharacterExists =>
      'Ein Charakter mit diesem Namen existiert bereits.';

  @override
  String get creatorOriginIntro =>
      'Wähle die Grundlage deines Charakters. Alle Quellenbücher können kombiniert werden.';

  @override
  String get creatorChange => 'Ändern';

  @override
  String get creatorChoose => 'Wählen';

  @override
  String get creatorSelected => 'Ausgewählt';

  @override
  String get creatorOriginRuleNote =>
      'Hintergrundboni aus 2024 ersetzen feste Volksboni aus älteren Regeln.';

  @override
  String get creatorFeatOptionalHint =>
      'Du kannst diesen Schritt überspringen. Merkmale aus allen Quellenbüchern werden unterstützt.';

  @override
  String get creatorRemoveFeat => 'Merkmal entfernen';

  @override
  String get creatorManualChecklist => 'Manuell klären';

  @override
  String get creatorManualChecklistHint =>
      'Diese Effekte sind nicht automatisiert. Kläre sie mit deiner Gruppe; sie blockieren die Erstellung nicht.';

  @override
  String get creatorManualResolved => 'Geklärt';

  @override
  String get creatorAbilityMethod => 'Methode';

  @override
  String get creatorBaseScore => 'Basis';

  @override
  String get creatorBonusColumn => 'Bonus';

  @override
  String get creatorTotalScore => 'Gesamt';

  @override
  String get creatorModifier => 'Modifikator';

  @override
  String creatorAbilityOriginBonuses(Object source) {
    return 'Boni durch $source';
  }

  @override
  String get creatorCustomizeBonuses => 'Boni anpassen';

  @override
  String get creatorCustomizeHint =>
      'Die gleichen Bonuswerte beliebigen Attributen zuweisen.';

  @override
  String get creatorBonusPattern => 'Bonusaufteilung';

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
    return 'Attributserhöhungen durch $feat';
  }

  @override
  String get creatorAbilityStandardInvalid =>
      'Ordne die sechs Standardwerte genau einmal zu.';

  @override
  String get creatorAbilityPointBuyInvalid =>
      'Attributwerte müssen zwischen 8 und 15 liegen und höchstens 27 Punkte verbrauchen.';

  @override
  String get creatorAbilityRolledInvalid =>
      'Würfle sechs Werte und ordne jeden einem anderen Attribut zu.';

  @override
  String get creatorAbilityCustomInvalid =>
      'Gib für jedes Attribut eine ganze Zahl von 3 bis 18 ein.';

  @override
  String get creatorAbilityBonusAssignmentsRequired =>
      'Ordne jeden Herkunftsbonus einem anderen Attribut zu.';

  @override
  String get creatorAbilityFeatBonusesRequired =>
      'Ordne jede Attributserhöhung durch Merkmale einem anderen Attribut zu.';

  @override
  String get creatorClassSkillChoices => 'Klassen-Fertigkeitsauswahl';

  @override
  String creatorChooseRemaining(Object remaining, Object total) {
    return '$remaining von $total übrig';
  }

  @override
  String get creatorAutoGranted => 'Automatisch erhalten';

  @override
  String get creatorGrantedProficiencies =>
      'Übungen durch Spezies, Hintergrund und Merkmale';

  @override
  String creatorChooseOptions(Object count, Object label) {
    return '$count wählen: $label';
  }

  @override
  String get creatorExpertise => 'Expertise';

  @override
  String get creatorOtherProficiencies => 'Weitere Übungen';

  @override
  String creatorSelectOptionsTitle(Object count) {
    return '$count auswählen';
  }

  @override
  String creatorSelectedCount(Object selected, Object count) {
    return '$selected / $count ausgewählt';
  }

  @override
  String get creatorNoChoicesNeeded => 'Keine weiteren Auswahlen nötig.';

  @override
  String get creatorSkillsRequiredHint =>
      'Wähle die volle Anzahl der Klassenfertigkeiten und schließe jede gewährte Auswahl ab.';

  @override
  String get creatorToolProficiency => 'Werkzeuge';

  @override
  String get creatorLanguageProficiency => 'Sprachen';

  @override
  String get creatorArmorProficiency => 'Rüstungen';

  @override
  String get creatorWeaponProficiency => 'Waffen';

  @override
  String get creatorSavingThrowProficiency => 'Rettungswürfe';

  @override
  String get creatorSkills => 'Fertigkeiten';

  @override
  String get creatorSpellsIntro =>
      'Wähle die Zauber, die dein Charakter jetzt wirken kann. Die Anzahl ergibt sich aus Klasse, Merkmalen, Spezies und Hintergrund.';

  @override
  String get creatorChangeSpells => 'Zauber ändern';

  @override
  String get creatorNoEligibleSpells => 'Keine passenden Zauber gefunden.';

  @override
  String get creatorBackToReview => 'Zurück zur Zusammenfassung';

  @override
  String get creatorSpellNoEligibleData =>
      'Das Kompendium enthält keine passenden Zauber für diese Anforderung. Du kannst ohne Zauberauswahl fortfahren.';

  @override
  String get creatorChangeClass => 'Klasse ändern';

  @override
  String get creatorSkipSpells => 'Zauber überspringen';

  @override
  String get creatorSpellGrantVariant => 'Zauberliste';

  @override
  String get creatorSpellAbilityChoice => 'Zauberattribut';

  @override
  String get creatorSpellQuotaPrepared => 'Vorbereitete Zauber';

  @override
  String get creatorSpellQuotaKnown => 'Bekannte Zauber';

  @override
  String get creatorSpellQuotaCantrips => 'Zaubertricks';

  @override
  String get creatorSpellQuotaSpells => 'Zauber';

  @override
  String creatorSpellQuotaLevel(Object level) {
    return 'Zauber Grad $level';
  }

  @override
  String get creatorSpellQuotaFrequencyDaily => 'Einmal pro lange Rast wirkbar';

  @override
  String get creatorSpellQuotaNoteFallback =>
      'Das Kompendium enthält keine genaue Anzahl für diese Klasse. Wähle mindestens einen passenden Zauber.';

  @override
  String creatorSpellSelectedCount(Object selected) {
    return '$selected ausgewählt';
  }

  @override
  String creatorSpellCountError(Object count) {
    return 'Wähle genau $count.';
  }

  @override
  String get creatorSpellMinError => 'Wähle mindestens einen.';

  @override
  String get creatorSpellRequiredHint =>
      'Vervollständige jede Zauberquelle, bevor du fortfährst.';

  @override
  String get creatorEquipmentOptionalHint =>
      'Ausrüstung ist optional. Wähle ein vorgeschlagenes Paket, füge Gegenstände manuell hinzu oder überspringe den Schritt.';

  @override
  String get creatorLoadoutSuggestions => 'Vorgeschlagene Ausrüstungspakete';

  @override
  String get creatorNoLoadoutSuggestions =>
      'Für die aktuelle Herkunft ist keine strukturierte Startausrüstung verfügbar.';

  @override
  String get creatorNone => 'Keine';

  @override
  String creatorQuantity(Object quantity) {
    return 'Anz. $quantity';
  }

  @override
  String creatorCurrencySummary(Object gp, Object sp, Object cp) {
    return '$gp GM, $sp SM, $cp KM';
  }

  @override
  String creatorFlexibleCount(Object label, Object count) {
    return '$label ×$count';
  }

  @override
  String get creatorChooseFlexible => 'Wählen';

  @override
  String creatorFlexibleIncomplete(Object count, Object label) {
    return 'Wähle genau $count für: $label';
  }

  @override
  String get creatorManualItems => 'Manuelle Gegenstände';

  @override
  String get creatorNoManualItems =>
      'Noch keine manuellen Gegenstände ausgewählt.';

  @override
  String get creatorAddItems => 'Gegenstände hinzufügen';

  @override
  String get creatorChangeItems => 'Manuelle Gegenstände ändern';

  @override
  String get creatorLoadoutManaged => 'Durch das gewählte Paket enthalten';

  @override
  String get creatorStartingCurrency => 'Startgeld';

  @override
  String get creatorRemove => 'Entfernen';

  @override
  String get creatorHpHint =>
      'Trefferpunkte werden aus Trefferwürfel der Klasse, Stufe und Konstitutionsmodifikator berechnet.';

  @override
  String get creatorConModifier => 'Konstitutionsmodifikator';

  @override
  String get creatorHpPerLevel => 'Trefferpunkte pro Stufe';

  @override
  String get creatorHpRoll => 'Trefferpunkte würfeln';

  @override
  String get creatorHpCustomHint => 'Gesamte Trefferpunkte eingeben';

  @override
  String get creatorHpCustomInvalid => 'Gib einen Wert größer als null ein.';

  @override
  String get creatorHpRollInvalid =>
      'Würfle die Trefferpunkte, bevor du fortfährst.';

  @override
  String get creatorHpInvalid => 'Trefferpunkte müssen größer als null sein.';

  @override
  String get creatorReviewIntro =>
      'Prüfe jede Auswahl, bevor du den Charakter erstellst.';

  @override
  String get creatorNoSelection => 'Nicht ausgewählt';

  @override
  String get creatorFinalStats => 'Endwerte';

  @override
  String get creatorHPValue => 'Trefferpunkte';

  @override
  String creatorHitDieValue(Object faces) {
    return 'Trefferwürfel d$faces';
  }

  @override
  String get creatorFeatsSummary => 'Merkmale & Klassenmerkmale';

  @override
  String get creatorBackgroundFeat => 'Hintergrundmerkmal';

  @override
  String get creatorSaving => 'Charakter wird erstellt…';

  @override
  String get creatorSaveFailed =>
      'Der Charakter konnte nicht gespeichert werden. Es wurde nichts erstellt.';

  @override
  String get creatorFeatPicker => 'Merkmal wählen';

  @override
  String creatorSpellPickerBanner(Object count, Object label) {
    return 'Wähle $count für $label';
  }

  @override
  String creatorSpellPickerUncapped(Object label) {
    return 'Wähle einen oder mehrere für $label';
  }

  @override
  String creatorEquipmentPickerBanner(Object label) {
    return 'Auswahl für $label';
  }

  @override
  String get creatorRemoveItem => 'Gegenstand entfernen';

  @override
  String creatorSubtitle(Object step, Object current, Object total) {
    return '$step · $current von $total';
  }

  @override
  String creatorLevelOption(Object level) {
    return 'Stufe $level';
  }

  @override
  String creatorLevelShort(Object level) {
    return 'Stufe $level';
  }

  @override
  String get creatorRequiredSummary => 'Erforderlich';

  @override
  String get creatorSkippedSummary => 'Übersprungen';

  @override
  String get creatorNoSpellsSelected => 'Keine Zauber ausgewählt';

  @override
  String get creatorNoEquipmentSelected => 'Keine Ausrüstung ausgewählt';

  @override
  String creatorTotalSpells(Object count) {
    return '$count Zauber';
  }

  @override
  String get creatorWillBeSkipped =>
      'Dieser optionale Schritt wird übersprungen.';

  @override
  String get creatorSpellDuplicateError =>
      'Wähle unterschiedliche Zauber; zwei Editionen desselben Zaubers zählen nur einmal.';

  @override
  String creatorSpellEligibleNone(Object eligible) {
    return '$eligible verfügbar · keine ausgewählt';
  }

  @override
  String get wikiDescriptionMatches =>
      'Keine Namensübereinstimmung – zeige Treffer aus Beschreibungen';

  @override
  String get rollTrayTitle => 'Würfelbecher';

  @override
  String get rollTraySubtitle =>
      'Echte Würfe, automatisch in der Historie gespeichert';

  @override
  String get rollContextCustom => 'Freier Wurf';

  @override
  String get rollContextAbilityCheck => 'Attributsprobe';

  @override
  String get rollContextSavingThrow => 'Rettungswurf';

  @override
  String get rollContextSkillCheck => 'Fertigkeitsprobe';

  @override
  String get rollContextInitiative => 'Initiative';

  @override
  String get rollContextWeaponAttack => 'Waffenangriff';

  @override
  String get rollContextWeaponDamage => 'Waffenschaden';

  @override
  String get rollContextSpellAttack => 'Zauberangriff';

  @override
  String get rollContextSpellDamage => 'Zauberschaden';

  @override
  String get rollPoolTitle => 'Würfelpool zusammenstellen';

  @override
  String get rollPoolHint =>
      'Tippe auf Würfel zum Hinzufügen und passe dann Anzahl und Modifikator an.';

  @override
  String get rollReset => 'Zurücksetzen';

  @override
  String get rollModifierLabel => 'Modifikator';

  @override
  String get rollModeLabel => 'Wurfmodus';

  @override
  String get rollNormal => 'Normal';

  @override
  String get rollAdvantage => 'Vorteil';

  @override
  String get rollDisadvantage => 'Nachteil';

  @override
  String get rollModeHint =>
      'Vorteil und Nachteil benötigen genau einen W20 und gelten nur für W20-Proben oder Angriffe.';

  @override
  String get rollAdjustmentsTitle => 'Für diesen Wurf anpassen';

  @override
  String get rollAdjustmentsHint =>
      'Vorübergehender Modifikator oder Bonuszusatzwürfel wie Segnen. Der Charakterbogen bleibt unverändert.';

  @override
  String get rollSituationalModifier => 'Situationsmodifikator';

  @override
  String get rollBonusDice => 'Bonuszusatzwürfel';

  @override
  String get rollClearAdjustments => 'Leeren';

  @override
  String get rollActionAttack => 'Angriff';

  @override
  String get rollActionDamage => 'Schaden';

  @override
  String get rollSpellAttackAction => 'Zauberangriff';

  @override
  String get rollSpellDamageAction => 'Schaden / Heilung';

  @override
  String get rollSetupTitle => 'Wurfeinstellungen';

  @override
  String get rollSetupAutomatic => 'Automatisch aus Eintragsdaten';

  @override
  String get rollSetupResetAutomatic => 'Auf Automatik zurücksetzen';

  @override
  String get rollSetupSaved => 'Für diesen Eintrag gespeichert';

  @override
  String get rollSetupUnsaved => 'Noch nicht gespeichert';

  @override
  String get rollSetupTemporary => 'Vorübergehend (schreibgeschützte Quelle)';

  @override
  String get rollSetupSave => 'Einstellungen speichern';

  @override
  String get rollWeaponOneHanded => 'Einhändig';

  @override
  String get rollWeaponTwoHanded => 'Zweihändig';

  @override
  String get rollSpellCastLevel => 'Zaubergrad';

  @override
  String rollSpellSaveHint(Object saves, Object dc) {
    return 'Rettungswurf $saves · SG $dc';
  }

  @override
  String get rollSetupAttackAbility => 'Angriffsattribut';

  @override
  String get rollSetupDamageAbility => 'Schadensattribut';

  @override
  String get rollSetupNone => 'Keines';

  @override
  String get rollSetupProficient => 'Übungsbonus hinzufügen';

  @override
  String get rollSetupAttackBonus => 'Fester Angriffsbonus';

  @override
  String get rollSetupDamageBonus => 'Fester Schadensmodifikator';

  @override
  String get rollSetupDamageDice => 'Schadenswürfel';

  @override
  String get rollSetupAttackEnabled => 'Dieser Zauber hat einen Angriffswurf';

  @override
  String get rollSetupDamageEnabled =>
      'Dieser Zauber hat einen Schadens- oder Heilungswurf';

  @override
  String get rollSetupRequired =>
      'Aktiviere einen Zauberangriff oder lege Schadenswürfel fest, bevor du würfelst.';

  @override
  String get rollSetupDamageRequired =>
      'Füge in den Wurfeinstellungen Schadenswürfel hinzu, bevor du würfelst.';

  @override
  String get rollRollButton => 'Würfeln';

  @override
  String get rollRolling => 'Wird gewürfelt…';

  @override
  String get rollEmptyPool => 'Wähle mindestens einen Würfel aus.';

  @override
  String get rollSelectAction => 'Wurf';

  @override
  String get rollStageEmptyTitle => 'Bereit für den nächsten Wurf';

  @override
  String get rollStageEmptyBody =>
      'Füge oben Würfel hinzu und tippe auf Würfeln. Einzelergebnisse und Gesamtsumme erscheinen hier.';

  @override
  String get rollStageEmptyConfiguredBody =>
      'Prüfe die Optionen oben und tippe auf Würfeln. Ergebnis und Aufschlüsselung erscheinen hier.';

  @override
  String get rollTotal => 'Gesamt';

  @override
  String get rollKept => 'behalten';

  @override
  String get rollDropped => 'verworfen';

  @override
  String get rollCriticalHit => 'Kritischer Treffer';

  @override
  String get rollCriticalMiss => 'Kritischer Fehlschlag';

  @override
  String get rollNatural20 => 'Natürliche 20';

  @override
  String get rollNatural1 => 'Natürliche 1';

  @override
  String get rollCriticalDamage => 'Kritischer Schaden';

  @override
  String get rollRollCriticalDamage => 'Kritischen Schaden würfeln';

  @override
  String get rollRepeatRoll => 'Wurf wiederholen';

  @override
  String get rollPreviousRolls => 'Frühere Würfe';

  @override
  String get rollFilterAll => 'Alle';

  @override
  String get rollFilterCharacter => 'Dieser Charakter';

  @override
  String get rollFilterSession => 'Diese Sitzung';

  @override
  String get rollClearHistory => 'Wurfhistorie löschen';

  @override
  String get rollClearHistoryTitle => 'Wurfhistorie löschen?';

  @override
  String rollClearHistoryMessage(Object count) {
    return '$count Wurf/Würfe aus dem aktiven Historienfilter entfernen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get rollClearHistoryConfirm => 'Historie löschen';

  @override
  String get rollClearAllHistoryTitle => 'Gesamte Wurfhistorie löschen?';

  @override
  String rollClearAllHistoryMessage(Object count) {
    return 'Alle $count Wurf/Würfe für alle Charaktere und Sitzungen löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String rollClearCharacterHistoryMessage(Object count) {
    return 'Alle $count Wurf/Würfe dieses Charakters löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String rollClearSessionHistoryMessage(Object count) {
    return 'Alle $count Wurf/Würfe dieser Sitzung löschen? Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get rollClearAllHistoryConfirm => 'Gesamte Historie löschen';

  @override
  String rollResultAnnouncement(Object context, Object total) {
    return 'Wurfergebnis: $context, Gesamt $total';
  }

  @override
  String get rollLoadOlder => 'Ältere Würfe laden';

  @override
  String get rollLoadingOlder => 'Ältere Würfe werden geladen...';

  @override
  String get rollHistoryEmpty => 'Noch keine Würfe vorhanden';

  @override
  String get rollHistoryEmptyHint => 'Jeder Wurf wird automatisch gespeichert.';

  @override
  String get rollHistoryLoadFailed =>
      'Die Wurfhistorie konnte nicht geladen werden.';

  @override
  String get rollNoEarlierRolls => 'Keine früheren Würfe in dieser Ansicht.';

  @override
  String get rollSourceProficiency => 'Übung';

  @override
  String get rollSourceExpertise => 'Expertise';

  @override
  String get rollSourceJack => 'Alleskönner';

  @override
  String get rollSourceSituational => 'Situation';

  @override
  String get rollSourceWeaponBonus => 'Waffenbonus';

  @override
  String get rollSourceSpellAttack => 'Zauberangriff';

  @override
  String get rollSourceDamageBonus => 'Schadensbonus';

  @override
  String get rollSourceInitiative => 'Initiative';

  @override
  String get rollSourceInitiativeBonus => 'Initiativebonus';

  @override
  String get rollSourceFoundryTotal => 'Gesamtbonus';

  @override
  String get rollSourceSkill => 'Fertigkeitsbonus';

  @override
  String get rollSourceModifier => 'Modifikator';

  @override
  String get rollSourceBonus => 'Bonus';

  @override
  String get rollSourceOther => 'Sonstiges';

  @override
  String get rollBonusDiceLabel => 'Bonuszusatzwürfel';

  @override
  String get rollSaveFailed =>
      'Der Wurf konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String get rollFailed =>
      'Der Wurf konnte nicht ausgeführt werden. Prüfe den Würfelausdruck und versuche es erneut.';

  @override
  String get rollSetupSaveFailed =>
      'Die Wurf-Konfiguration konnte nicht gespeichert werden. Bitte versuche es erneut.';

  @override
  String get rollOpenTray => 'Würfel & Wurfhistorie';

  @override
  String get rollOpenTraySubtitle => 'Würfeln und letzte Ergebnisse ansehen';

  @override
  String rollQuickRoll(Object name) {
    return '$name würfeln';
  }

  @override
  String get rollSpellRoll => 'Zauber würfeln';

  @override
  String get wikiVersionPreference => 'Versionspriorität';

  @override
  String get wikiVersionPreferenceOff => 'Aus';

  @override
  String get wikiVersionPreference2014 => '2014 bevorzugen';

  @override
  String get wikiVersionPreference2024 => '2024 bevorzugen';

  @override
  String get wikiVersionsTitle => 'Versionen';

  @override
  String get wikiVersionsHint => 'Wähle die anzuzeigende Version';

  @override
  String get wikiCurrentVersion => 'Aktuell';

  @override
  String get wikiSwitchVersionTooltip => 'Andere Versionen anzeigen';

  @override
  String wikiVersionsCount(Object count) {
    return '$count Versionen';
  }

  @override
  String get whatsNewHistoryTitle => 'Versionsverlauf';

  @override
  String get whatsNewHistorySubtitle =>
      'Versionshinweise aller verfügbaren Versionen.';

  @override
  String get whatsNewCurrentVersion => 'Aktuell';

  @override
  String whatsNewChangesCount(Object count) {
    return 'Änderungen: $count';
  }

  @override
  String get weaponDetails => 'Waffendetails';

  @override
  String get spellDetails => 'Zauberdetails';

  @override
  String get attackBonus => 'Angriffsbonus';

  @override
  String get propertiesInputHint => 'Eigene Eigenschaft hinzufügen...';

  @override
  String get suggestedProperties => 'Vorschläge';

  @override
  String attunedCount(Object count) {
    return '$count eingestimmt';
  }

  @override
  String preparedCount(Object count) {
    return '$count vorbereitet';
  }

  @override
  String get filterAll => 'Alle';

  @override
  String get filterPrepared => 'Vorbereitet';

  @override
  String get filterKnown => 'Bekannt';

  @override
  String get markPrepared => 'Als vorbereitet markieren';

  @override
  String get markKnown => 'Als bekannt markieren';

  @override
  String removeProperty(Object property) {
    return '$property entfernen';
  }

  @override
  String get rollButton => 'Würfeln';

  @override
  String get manageSlots => 'Plätze verwalten';

  @override
  String get noSpellSlotsYet => 'Noch keine Zauberplätze eingerichtet.';

  @override
  String get expandLevel => 'Level aufklappen';

  @override
  String get collapseLevel => 'Level einklappen';

  @override
  String get units => 'Einheiten';

  @override
  String get unitsSubtitle => 'Maßeinheiten für Gewicht, Größe und Entfernung';

  @override
  String get unitImperial => 'Imperial (ft, lb)';

  @override
  String get unitMetric => 'Metrisch (m, kg)';

  @override
  String get weaponDamageInvalid =>
      'Verwende eine Würfelformel wie 1d8 oder 1d8 + 2.';

  @override
  String get weaponBonusInvalid =>
      'Gib einen numerischen Angriffsbonus wie +5 ein.';

  @override
  String get invalidWeight => 'Gib ein gültiges Gewicht ein.';

  @override
  String get invalidValue => 'Gib einen gültigen Wert ein.';

  @override
  String get weaponDamageHint => 'z. B. 1d8';

  @override
  String get weaponDamageTypeHint => 'z. B. Hieb';

  @override
  String get weaponAttributeHint => 'z. B. STR';

  @override
  String reachHint(Object example) {
    return 'z. B. $example';
  }

  @override
  String get spellDurationHint => 'z. B. Sofort';

  @override
  String levelResetsXpWarning(Object xp) {
    return 'Eine Änderung der Stufe setzt die XP auf den Mindestwert dieser Stufe ($xp) zurück.';
  }

  @override
  String levelUpdatedSummary(Object level, Object xp) {
    return 'Stufe $level · XP $xp';
  }

  @override
  String xpChangesLevelWarning(Object oldLevel, Object newLevel) {
    return 'Dieser XP-Wert ändert deine Stufe von $oldLevel auf $newLevel.';
  }

  @override
  String xpUpdatedSummary(Object xp, Object level) {
    return 'XP auf $xp aktualisiert (Stufe $level)';
  }

  @override
  String get restComplete => 'Rast abgeschlossen';

  @override
  String longRestSummary(Object hp, Object hitDice, Object trackers) {
    return 'Trefferpunkte auf $hp wiederhergestellt. Trefferwürfel: $hitDice. Zauberplätze und $trackers Tracker wiederhergestellt.';
  }

  @override
  String shortRestSummary(Object trackers) {
    return '$trackers Tracker für kurze Rast wiederhergestellt.';
  }

  @override
  String get spellReachInvalid =>
      'Gib eine Reichweite wie 18 m, Selbst oder Berührung ein.';

  @override
  String creatorStandardSwapNotice(
    Object ability,
    Object value,
    Object other,
    Object otherValue,
  ) {
    return '$ability auf $value gesetzt. $other hat jetzt $otherValue.';
  }

  @override
  String get creatorLevelNeedsClass =>
      'Wähle zuerst eine Klasse, um deine Stufe festzulegen.';

  @override
  String creatorLevelClampWarning(Object max, Object current) {
    return 'Diese Klasse unterstützt maximal Stufe $max. Deine Stufe wird von $current auf $max gesenkt.';
  }

  @override
  String get creatorOriginNeedsSpecies => 'Wähle eine Spezies.';

  @override
  String get creatorOriginNeedsClass => 'Wähle eine Klasse.';

  @override
  String get creatorOriginNeedsBackground => 'Wähle einen Hintergrund.';

  @override
  String get creatorSpeciesLegacyHint =>
      'Einige Quellenbücher von 2014 nennen Spezies \"Rasse\".';

  @override
  String creatorClassSpellsTitle(Object className) {
    return '$className-Zauber';
  }

  @override
  String creatorPickerLimitReached(Object count) {
    return 'Du kannst höchstens $count auswählen.';
  }

  @override
  String get creatorAbilityFieldRange => '3 bis 18';

  @override
  String get wikiNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String get wikiDescriptionRequired => 'Bitte eine Beschreibung eingeben.';

  @override
  String get wikiSchoolRequired => 'Wähle eine Schule.';

  @override
  String get editRace => 'Spezies bearbeiten';

  @override
  String get editBackground => 'Hintergrund bearbeiten';

  @override
  String get editClass => 'Klasse bearbeiten';

  @override
  String get editMonster => 'Monster/NSC bearbeiten';

  @override
  String get wikiSpellcastingAbilityHint => 'z. B. Charisma, Intelligenz';

  @override
  String get wikiSelectProficiencies => 'Fertigkeiten auswählen...';

  @override
  String get wikiSelectSavingThrowsAndSkills =>
      'Rettungswürfe und Fertigkeiten auswählen...';

  @override
  String get wikiSelectAbilityIncreases => 'Attributserhöhungen auswählen...';

  @override
  String get wikiLevelHasSpellSlots => 'Hat Zauberplätze';

  @override
  String wikiLevelFeatureCount(Object count) {
    return '$count Merkmale';
  }

  @override
  String get cloudBackup => 'Cloud-Backup';

  @override
  String get cloudBackupSubtitle =>
      'Charaktere, Notizen und Kompendium sichern und wiederherstellen';

  @override
  String get backupsTitle => 'Backups';

  @override
  String get backupsSubtitle =>
      'Sicherungen auf diesem Gerät und in deinem Backup-Ordner';

  @override
  String get backupNow => 'Jetzt sichern';

  @override
  String get backupNowSubtitle => 'Backup erstellen und möglichst hochladen';

  @override
  String get restoreFromFile => 'Aus Datei wiederherstellen';

  @override
  String get syncNow => 'Jetzt synchronisieren';

  @override
  String connectProvider(Object provider) {
    return '$provider verbinden';
  }

  @override
  String get connectProviderHint =>
      'Melde dich an, um Backups in deinem eigenen Cloud-Speicher zu halten.';

  @override
  String connectedAs(Object account) {
    return 'Verbunden als $account';
  }

  @override
  String get disconnect => 'Trennen';

  @override
  String disconnectTitle(Object provider) {
    return '$provider trennen?';
  }

  @override
  String get disconnectBody =>
      'Bestehende Cloud-Backups bleiben in deinem Konto. BonoDND lädt erst wieder hoch, wenn du dich erneut verbindest.';

  @override
  String get lastBackupNever => 'Noch kein Backup hochgeladen';

  @override
  String lastBackupAt(Object time) {
    return 'Zuletzt hochgeladen: $time';
  }

  @override
  String get statusSyncing => 'Wird mit der Cloud synchronisiert…';

  @override
  String statusPendingUploads(Object count) {
    return '$count warten auf den Upload';
  }

  @override
  String get statusAllProtected => 'Alle aktuellen Backups sind hochgeladen';

  @override
  String get statusWifiOnly => 'Automatische Uploads warten auf WLAN';

  @override
  String get statusError => 'Die letzte Cloud-Aktion ist fehlgeschlagen';

  @override
  String get localSnapshots => 'Auf diesem Gerät';

  @override
  String cloudSnapshots(Object provider) {
    return 'In $provider';
  }

  @override
  String get noBackupsTitle => 'Noch keine Backups';

  @override
  String get noBackupsBody =>
      'Erstelle jetzt ein Backup. BonoDND legt beim Spielen auch automatisch Backups an.';

  @override
  String get backupAutomatic => 'Automatisch';

  @override
  String get backupManual => 'Manuell';

  @override
  String get backupSafety => 'Wiederherstellungskopie';

  @override
  String backupContentsSummary(
    Object characters,
    Object compendium,
    Object media,
  ) {
    return 'Charaktere: $characters · Kompendium: $compendium · Medien: $media';
  }

  @override
  String backupNote(Object note) {
    return 'Notiz: $note';
  }

  @override
  String get backupNoteLabel => 'Notiz (optional)';

  @override
  String get backupNoteHint => 'z. B. Vor Stufe 5';

  @override
  String get backupSummaryIncludedHint =>
      'Eine Übersicht über Charaktere, Kompendium-Einträge und Medien wird automatisch hinzugefügt.';

  @override
  String backupFromDevice(Object device) {
    return 'Von $device';
  }

  @override
  String get backupFromThisDevice => 'Von diesem Gerät';

  @override
  String get restoreAction => 'Wiederherstellen';

  @override
  String get restoreReviewTitle => 'Dieses Backup wiederherstellen?';

  @override
  String restoreReviewBody(Object device, Object time) {
    return 'Dadurch werden alle BonoDND-Daten durch das Backup von $device vom $time ersetzt.';
  }

  @override
  String restoreReviewBodyThisDevice(Object time) {
    return 'Dadurch werden alle BonoDND-Daten durch das Backup von diesem Gerät vom $time ersetzt.';
  }

  @override
  String get restoreWarning =>
      'Deine aktuellen Daten werden ersetzt. Auf diesem Gerät bleibt eine Wiederherstellungskopie erhalten.';

  @override
  String get restoreConfirm => 'Ersetzen und wiederherstellen';

  @override
  String get restorePreparing => 'Backup wird geprüft…';

  @override
  String get restoreReadyTitle => 'Wiederherstellung vorbereitet';

  @override
  String get restoreReadyBody =>
      'Schließe BonoDND und öffne die App erneut, um die Wiederherstellung abzuschließen. Bis dahin bleiben deine aktuellen Daten unverändert.';

  @override
  String get restoreFailedTitle =>
      'Wiederherstellung konnte nicht vorbereitet werden';

  @override
  String get invalidBackup =>
      'Diese Datei ist kein gültiges BonoDND-Backup oder sie ist beschädigt.';

  @override
  String get backupCreated => 'Backup erstellt';

  @override
  String get backupFailed => 'Backup konnte nicht erstellt werden';

  @override
  String get uploadFailed =>
      'Cloud-Upload fehlgeschlagen. Prüfe deine Verbindung und versuche es erneut.';

  @override
  String cloudNotConfigured(Object provider) {
    return 'In diesem Build ist keine $provider-Anmeldung konfiguriert.';
  }

  @override
  String cloudSignInFailed(Object provider) {
    return '$provider konnte nicht verbunden werden.';
  }

  @override
  String get saveCopy => 'Kopie speichern';

  @override
  String get deleteBackupTitle => 'Dieses Backup löschen?';

  @override
  String get deleteEverywhereTitle => 'Backup überall löschen?';

  @override
  String get deleteEverywhere => 'Überall löschen';

  @override
  String get deleteBackupBody => 'Dadurch wird das Backup dauerhaft entfernt.';

  @override
  String get deleteBackupLocalBody =>
      'Dadurch wird das Backup dauerhaft von diesem Gerät entfernt.';

  @override
  String deleteBackupFolderBody(Object location) {
    return 'Dadurch wird das Backup dauerhaft aus $location entfernt.';
  }

  @override
  String deleteBackupLocalAndFolderBody(Object location) {
    return 'Dadurch wird das Backup dauerhaft von diesem Gerät und aus $location entfernt.';
  }

  @override
  String deleteBackupEverywhereLocalAndFolderBody(Object location) {
    return 'Dadurch wird das Backup von diesem Gerät, aus $location und von anderen mit diesem Ordner synchronisierten Geräten entfernt. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String deleteBackupEverywhereFolderBody(Object location) {
    return 'Dadurch wird das Backup aus $location und von anderen mit diesem Ordner synchronisierten Geräten entfernt. Dies kann nicht rückgängig gemacht werden.';
  }

  @override
  String get deleteBackupEverywhereCloudBody =>
      'Dadurch wird das Backup vom Ziel und von anderen synchronisierten Geräten entfernt. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get deleteBackupFailed =>
      'Backup konnte nicht gelöscht werden. Prüfe den Backup-Ordner und versuche es erneut.';

  @override
  String remoteBackupRemovedNotice(Object count) {
    return 'Auf einem anderen Gerät gelöscht: $count lokale Backup-Kopien entfernt.';
  }

  @override
  String get backupFileDialogTitle => 'BonoDND-Backup speichern';

  @override
  String get cloudFolderGoogle =>
      'Gespeichert in Mein Drive / BonoDND / Backups';

  @override
  String get cloudFolderOneDrive =>
      'Gespeichert in OneDrive / Apps / BonoDND / Backups';

  @override
  String get wifiOnlyTitle => 'Nur über WLAN hochladen';

  @override
  String get wifiOnlySubtitle =>
      'Manuelle Backups dürfen mobile Daten verwenden';

  @override
  String get autoBackupInfo =>
      'Automatische Backups werden auf diesem Gerät erstellt und bei Verbindung hochgeladen.';

  @override
  String get restoreFilePickerTitle => 'BonoDND-Backup auswählen';

  @override
  String get cloudNoAccount => 'Nicht verbunden';

  @override
  String get backupUploaded => 'Hochgeladen';

  @override
  String get backupWaitingWifi => 'Wartet auf WLAN';

  @override
  String get backupPending => 'Wartet auf Upload';

  @override
  String get restoreFailedBody =>
      'Deine aktuellen Daten wurden nicht verändert. Versuche es erneut oder wähle ein anderes Backup.';

  @override
  String get copySaved => 'Backup-Kopie gespeichert';

  @override
  String get copySaveFailed => 'Backup-Kopie konnte nicht gespeichert werden';

  @override
  String get backupsSyncSection => 'Sicherungen';

  @override
  String get backupsSettingsRow => 'Sichern & Wiederherstellen';

  @override
  String get backupsSyncSubtitle =>
      'Lokal sichern oder mit einem Ordner synchronisieren';

  @override
  String get deviceNameTitle => 'Gerätename';

  @override
  String get deviceNameLabel => 'Gerätename';

  @override
  String get deviceNameHint => 'z. B. Henriks Handy';

  @override
  String get deviceNameHelper =>
      'Wird auf Backups dieses Geräts und für Geräte mit demselben Backup-Ordner angezeigt.';

  @override
  String get autoBackupInfoLong =>
      'Automatische Backups werden auf diesem Gerät erstellt und in deinen Backup-Ordner kopiert, wenn einer ausgewählt ist.';

  @override
  String get lastSyncNever => 'Noch kein Backup synchronisiert';

  @override
  String lastSyncAt(Object time) {
    return 'Zuletzt synchronisiert: $time';
  }

  @override
  String get connectGoogleHint =>
      'Melde dich an, um eine Kopie in deinem eigenen Google Drive zu halten.';

  @override
  String get wifiGoogleOnly =>
      'Automatische Google-Drive-Uploads warten auf WLAN';

  @override
  String get syncFailedGeneric =>
      'Synchronisierung fehlgeschlagen. Prüfe den Backup-Ordner und versuche es erneut.';

  @override
  String get statusSyncError =>
      'Die letzte Synchronisierung ist fehlgeschlagen';

  @override
  String get folderDestination => 'Ordner';

  @override
  String get chooseFolder => 'Ordner auswählen';

  @override
  String get changeFolder => 'Ordner ändern';

  @override
  String get chooseFolderAgain => 'Ordner erneut auswählen';

  @override
  String get chooseFolderTitle => 'Ordner für Backups auswählen';

  @override
  String get folderOptionalTitle => 'Backup-Ordner (optional)';

  @override
  String get folderOptionalBody =>
      'Kopiere Backups optional in einen Ordner deiner Wahl. BonoDND erstellt oder verwendet darin BonoDND/Backups und lässt andere Dateien unberührt.';

  @override
  String folderStoredIn(Object label) {
    return 'BonoDND/Backups in $label';
  }

  @override
  String get folderUnavailable =>
      'Der ausgewählte Ordner ist nicht verfügbar oder die Berechtigung wurde entzogen. Wähle ihn erneut aus.';

  @override
  String get folderPickFailed =>
      'Der ausgewählte Ordner konnte nicht verwendet werden. Wähle einen anderen Ordner.';

  @override
  String get folderStorageFull =>
      'Im ausgewählten Ordner ist nicht genug Speicherplatz. Gib Speicher frei und versuche es erneut.';

  @override
  String get folderConnectionFailed =>
      'Der ausgewählte Ordner ist nicht erreichbar. Prüfe die Verbindung oder den Ordnerzugriff und versuche es erneut.';

  @override
  String get removeFolder => 'Ordner entfernen';

  @override
  String get removeFolderTitle => 'Ordnerziel entfernen?';

  @override
  String get removeFolderBody =>
      'Bereits gespeicherte Dateien in BonoDND/Backups bleiben im Ordner. BonoDND kopiert keine neuen Backups mehr dorthin.';

  @override
  String get folderSelected => 'Ordner ausgewählt';

  @override
  String get folderBackupsFoundTitle => 'Backups in diesem Ordner gefunden';

  @override
  String folderBackupsFoundBody(Object count, Object device, Object time) {
    return 'In diesem Ordner wurden $count Backups gefunden. Das neueste ist von $device, erstellt am $time.';
  }

  @override
  String get restoreNewestBackup => 'Neuestes wiederherstellen';

  @override
  String get notNow => 'Nicht jetzt';

  @override
  String recoveryCopiesTitle(Object count) {
    return 'Wiederherstellungskopien ($count)';
  }

  @override
  String get recoveryCopiesSubtitle =>
      'Nur lokal aufbewahrte Kopien vor einer Wiederherstellung. Die neuesten 3 bleiben auf diesem Gerät und werden nie in deinen Ordner kopiert.';

  @override
  String get restoreInProgress => 'Backup wird wiederhergestellt…';

  @override
  String get restoreCompletedSnackbar => 'Backup wiederhergestellt';

  @override
  String get restoreStartupFailedSnackbar =>
      'Wiederherstellung fehlgeschlagen. Deine aktuellen Daten sind unverändert.';

  @override
  String get dismiss => 'Ausblenden';

  @override
  String get openBackups => 'Backups öffnen';

  @override
  String get googleSignInReauth =>
      'Google hat die Anmeldung abgelehnt, weil dieses Konto erneut bestätigt werden muss. Melde dich in den Android-Einstellungen erneut bei diesem Konto an und versuche es dann noch einmal.';

  @override
  String get googleSignInConfiguration =>
      'Die Google-Anmeldung ist für diesen Build oder dieses Signaturzertifikat nicht korrekt konfiguriert.';

  @override
  String get googleSignInFailed =>
      'Google-Anmeldung fehlgeschlagen. Prüfe das ausgewählte Konto und versuche es erneut.';
}
