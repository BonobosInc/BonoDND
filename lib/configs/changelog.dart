/// Categories used by the What's New screen.
enum ChangelogCategory { features, improvements, fixes }

/// A single localized changelog item.
class ChangelogEntry {
  final ChangelogCategory category;
  final String de;
  final String en;

  const ChangelogEntry({
    required this.category,
    required this.de,
    required this.en,
  });

  String textFor(String languageCode) => languageCode == 'en' ? en : de;
}

/// All user-facing changes for one app version.
class ChangelogRelease {
  final String version;
  final List<ChangelogEntry> entries;

  const ChangelogRelease({required this.version, required this.entries});

  List<ChangelogEntry> entriesFor(ChangelogCategory category) => entries
      .where((entry) => entry.category == category)
      .toList(growable: false);
}

/// Versioned release notes, newest first.
///
/// To document a future release, bump [appVersion] and add a new
/// [ChangelogRelease] entry here with short DE/EN items per category.
const List<ChangelogRelease> changelogReleases = [
  ChangelogRelease(
    version: '4.16.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Update-Prüfungen laden Veröffentlichungen jetzt zuerst von GitHub und weichen nur dann auf dnd.bonodnd.de aus, wenn GitHub nicht erreichbar ist oder keine installierbare Version bereitstellt.',
        en: 'Update checks now fetch releases from GitHub first and fall back to dnd.bonodnd.de only when GitHub is unavailable or has no installable release.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.16.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Backups zeigen jetzt den Gerätenamen deines Handys oder PCs statt zufälliger Bezeichnungen wie „Android 4869“; in den Einstellungen lässt sich ein eigener Gerätename vergeben, und der neue Name wird auch für ältere Backups dieses Geräts auf anderen Geräten angezeigt.',
        en: 'Backups now show your phone or computer name instead of random labels such as “Android 4869”; you can set a custom device name in Settings, and the new name is also displayed for older backups from that device on other devices.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Manuelle Backups können jetzt mit einer optionalen Notiz versehen werden; jede neue Sicherung zeigt außerdem automatisch eine Übersicht über Charaktere, Kompendium-Einträge und Mediendateien.',
        en: 'Manual backups can now include an optional note, and every new backup automatically displays a summary of characters, compendium entries and media files.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Backups lassen sich jetzt überall löschen: Wird eine synchronisierte Sicherung auf einem Gerät entfernt, entfernen andere Geräte mit demselben Backup-Ordner ihre Kopie beim nächsten Aktualisieren und laden sie nicht erneut hoch.',
        en: 'Backups can now be deleted everywhere: when a synced backup is removed on one device, other devices using the same backup folder remove their copy on the next refresh and do not upload it again.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Auf einem anderen Gerät gelöschte Sicherungen werden auf dem Backups-Bildschirm mit einem ausblendbaren Hinweis gemeldet. Alte „Android ABCD“-Bezeichnungen werden automatisch in den Gerätenamen umgewandelt.',
        en: 'Backups removed on another device are reported on the Backups screen with a dismissible notice. Old “Android ABCD” labels are migrated automatically to the device name.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Eine auf einem anderen Gerät gelöschte Sicherung konnte durch einen weiteren Sync wieder in den Backup-Ordner hochgeladen werden; Tombstones verhindern jetzt die Wiederherstellung und räumen liegengebliebene Dateien auf. Fehlerhafte oder fehlende Gerätenamen und interne Metadatendateien werden sicher ignoriert.',
        en: 'Fixed a backup deleted on another device being re-uploaded to the folder by a later sync; tombstones now prevent resurrection and clean up leftover files, while malformed or missing device-name metadata and internal metadata files are safely ignored.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.15.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Lokale Backups und Wiederherstellung: BonoDND erstellt versionierte `.dndbackup`-Pakete mit Charakterdatenbank, Kompendiumdatenbank, Notizmedien und ausgewählten Einstellungen, inklusive automatischer Backups, Aufbewahrungsregeln und vollständiger Wiederherstellung mit automatischem Neustart.',
        en: 'Local backups and restore: BonoDND creates versioned `.dndbackup` packages containing the character database, compendium database, note media and selected settings, including automatic backups, retention rules and full restore with automatic relaunch.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Optionaler Backup-Ordner auf Android und Windows: Über die Android-Dateiauswahl (SAF) oder die Windows-Ordnerauswahl werden Backups nach `BonoDND/Backups` gespiegelt; fremde Dateien bleiben unberührt, und bei einer Neuinstallation bietet BonoDND vorhandene Backups direkt zur Wiederherstellung an.',
        en: 'Optional backup folder on Android and Windows: backups are mirrored to `BonoDND/Backups` via Android’s Storage Access Framework or the Windows folder picker; unrelated files stay untouched, and on a fresh install BonoDND offers existing backups directly for restore.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Wiederherstellungskopien und Backup-Export: Vor jeder Wiederherstellung wird lokal eine Wiederherstellungskopie angelegt; die neuesten drei bleiben in einem aufklappbaren Bereich zugänglich. Einzelne Backups lassen sich außerdem als Kopie teilen oder speichern.',
        en: 'Recovery copies and backup export: every restore keeps a local recovery copy and the newest three remain accessible in an expandable section. Individual backups can also be shared or saved as a copy.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Klarere Backup-Oberfläche: „Backups“ mit optionalem Ordner und Erklärung, eine einzige primäre Aktion „Jetzt sichern“, zielbezogene Löschdialoge, klare Hinweise bei fehlendem Ordner oder Speicherplatz, „Dieses Gerät“ für eigene Backups und ein dauerhaft sichtbarer Erfolgs- oder Fehlerhinweis auf dem Startbildschirm nach einer Wiederherstellung.',
        en: 'Clearer backup experience: a “Backups” settings section with an optional folder and explanation, a single primary “Back up now” action, destination-aware delete dialogs, clear guidance for missing folders or storage, “This device” labels for local snapshots and a persistent success or failure banner on Home after restore.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Große Wiederherstellungen importieren Datenbanken jetzt in Stapeln und bleiben auch bei umfangreichen Charakteren und Kompendien schneller; die App startet nach der Wiederherstellung automatisch neu.',
        en: 'Large restores now import databases in batches for faster handling of extensive characters and compendia, and the app relaunches automatically after restoring.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Verschachtelte `BonoDND/Backups`-Ordner beim Auswählen eines vorhandenen `BonoDND`- oder `Backups`-Ordners werden vermieden; alte gespeicherte Cloud-Verbindungen werden beim Start entfernt, ohne lokale Backups oder vorhandene Ordnerdateien zu löschen. Fehler bei Ordnerzugriff, Speicherplatz und Verbindung werden verständlicher gemeldet.',
        en: 'Fixed nested `BonoDND/Backups` folders when selecting an existing `BonoDND` or `Backups` folder; legacy saved cloud connections are cleared at startup without removing local backups or existing folder files. Folder access, storage and connection errors now show clearer guidance.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.14.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Auf Samsung-Tablets mit Taskbar konnten letzte Einträge in scrollbaren Listen, etwa im Versionsverlauf, hinter der Taskbar verschwinden. Listen, feste Aktionsleisten und der Bildbetrachter berücksichtigen jetzt Systemleisten und Bildschirmausschnitte; auch der Abstand unter schwebenden Aktionsschaltflächen wurde korrigiert.',
        en: 'Fixed an issue on Samsung tablets with the Taskbar where the last items in scrollable lists, such as Version History, could be hidden behind the Taskbar. Lists, fixed action bars, and the image viewer now account for system bars and display cutouts, and spacing beneath floating action buttons was corrected.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.14.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Spielsitzungen sind jetzt zuverlässiger: stabile Spieler-IDs, serververwaltete Züge, Erkennung von Trennungen und Host-Ende, verifizierte Beitritte sowie manuelle IP-Verbindungen und klarere Lobby-Statusanzeigen.',
        en: 'Game sessions are now more reliable with stable player IDs, server-owned turns, disconnect and host-ended detection, verified joins, manual IP connections and clearer lobby status.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Die Einstellungen bieten jetzt auf unterstützten Sideload-Installationen Update-Prüfungen mit verifizierten Downloads sowie „BonoDND teilen“ und auf Android „BonoDND bewerten“; doppeltes Zurückdrücken auf dem Startbildschirm beendet die App kontrolliert.',
        en: 'Settings now offer update checks with verified downloads on supported sideload installs, plus Share BonoDND and Android-only Rate BonoDND; pressing back twice on Home exits intentionally.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Einheiten lassen sich in den Einstellungen zwischen Imperial und Metrisch umschalten; strukturierte Werte werden für Anzeige und Eingabe umgerechnet, ohne die gespeicherten Originaldaten zu verändern.',
        en: 'Units can be switched between Imperial and Metric in Settings; structured values convert for display and input while stored source values stay unchanged.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Die Charaktererstellung führt jetzt klassenabhängige Standardwerte, eindeutige Auswahlgrenzen, klare Validierungsmeldungen und explizite Exit-Bestätigungen; das Kompendium schützt versteckte Felder und legt vor dem Löschen ein Backup an.',
        en: 'Character creation now has class-aware defaults, clear picker limits, explicit validation messages and exit confirmations; the Compendium preserves hidden fields and creates a backup before deletion.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Barrierefreiheit und Konsistenz wurden gestärkt: höhere Kontraste, größere Ziele, beschriftete Steuerelemente, semantische Typografie mit mindestens 12 px für Mikrotexte, einheitliche Dialoge und Live-Ansagen für Würfelergebnisse.',
        en: 'Accessibility and consistency were strengthened with higher contrast, larger targets, labeled controls, semantic typography with at least 12px micro text, unified dialogs and live announcements for dice results.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Notizen und Medien speichern sicherer: schreibgeschützte Wiederherstellung, Wiederholungsversuche für Bilder, lokalisierte Platzhaltertitel, seitenweise Wurfhistorie mit korrekten Löschdialogen und korrigierte gespeicherte Hochstufungs-Zauberwürfe.',
        en: 'Notes and media are safer with read-only recovery, image retries, localized untitled fallback, paginated roll history with accurate clear dialogs and fixed saved upcast spell dice.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Die Kompendiumssuche findet mehrere Begriffe und ignorierte diakritische Zeichen, zeigt echte Textausschnitte und wartet auf laufende Suchen; Picker und Dialoge sind klarer und konsistenter.',
        en: 'Compendium search now matches multiple tokens and diacritics, shows real snippets and waits for pending searches; pickers and dialogs are clearer and more consistent.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Datenverlust und Zustandsfehler in Wiki-Editoren, Notizen, Charaktererstellung, Sitzungsverbindungen und Würfelverlauf; außerdem korrigierte deutsche Übersetzungen mit fehlerhaften Fragezeichen und veraltete Detailansichten.',
        en: 'Fixed data-loss and state issues across wiki editors, notes, character creation, session connections and roll history, along with corrupted German question marks and stale detail views.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.13.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Tracker bieten jetzt direkte Plus/Minus-Schaltflächen auf jeder Karte, zeigen aktuellen und maximalen Wert sowie ein kleines Rast-Symbol und erhöhen Werte bis zum Maximum.',
        en: 'Trackers now have inline plus/minus controls on each card, show current and maximum values with a small rest-cadence icon, and clamp increases at the maximum.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Der Dialog zum Erstellen und Bearbeiten von Trackern hat ein klareres Layout, Inline-Validierung, einheitliche Plus/Minus-Schaltflächen und eine Löschschaltfläche im Kopfbereich.',
        en: 'The create and edit tracker dialog has a clearer layout, inline validation, consistent plus/minus controls and a delete action in the header.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Wenn Update-Prüfungen über CHECK_UPDATES deaktiviert sind, wird der Updates-Bereich in den Einstellungen jetzt ausgeblendet.',
        en: 'When update checks are disabled via CHECK_UPDATES, the Updates section is now hidden in Settings.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Dropdown-Menüs in Dialogen bleiben jetzt verankert im Dialog, statt als separates Overlay zu erscheinen, und ihre Einträge haben korrektes Padding.',
        en: 'Fixed dropdown menus in dialogs rendering as a separate overlay instead of staying anchored inside the dialog, and gave their options proper padding.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.12.3',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Android-Builds gibt es jetzt als getrennte Play-Store- und Sideload-Varianten: Das Play-Bundle hat die In-App-Update-Prüfung deaktiviert, während die APK weiterhin automatische Updates unterstützt.',
        en: 'Android builds now come as separate Play Store and sideload flavors: the Play bundle has in-app update checks disabled, while the APK keeps automatic updates enabled.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Das Play-Store-Bundle fordert keine eingeschränkten Installations- oder Speicherberechtigungen mehr an; Dateifreigaben nutzen jetzt den app-eigenen Speicherbereich.',
        en: 'The Play Store bundle no longer requests restricted install or storage permissions, and file sharing now uses app-specific storage.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Die Ablehnung durch Google Play wegen nicht deklarierter Berechtigungen (REQUEST_INSTALL_PACKAGES und MANAGE_EXTERNAL_STORAGE) im App-Bundle wurde beseitigt.',
        en: 'Fixed Google Play rejecting the app bundle for undeclared permissions (REQUEST_INSTALL_PACKAGES and MANAGE_EXTERNAL_STORAGE).',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.12.2',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Automatische Tests und Prüfsummen für alle Release-Pakete sind jetzt Teil der Veröffentlichung; Android-, AppImage- und Linux-Pakete werden weiterhin automatisch erstellt.',
        en: 'Automated tests and SHA-256 checksums for every release package are now part of publishing, while Android, AppImage and Linux packages continue to be built automatically.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Build- und Release-Abläufe laufen jetzt in einem einzigen GitHub-Actions-Workflow mit gepinnten Werkzeugen, fester Runner-Umgebung und Caching; dadurch werden Veröffentlichungen schneller und reproduzierbarer.',
        en: 'Build and release now run in a single GitHub Actions workflow with pinned tools, a fixed runner image and caching, making releases faster and more reproducible.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Android-Pakete erhalten jetzt mit jeder Version einen steigenden numerischen Versionscode, sodass Updates zuverlässig installiert werden können.',
        en: 'Fixed Android packages now receive an increasing numeric version code with each release so updates install reliably.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.12.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Release-Builds und die Auslieferung der App laufen jetzt über GitHub; das Release-Dashboard und die automatischen Update-Prüfungen bleiben unverändert verfügbar.',
        en: 'App builds and releases are now published through GitHub while the release dashboard and automatic update checks remain available as before.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Die Android-, AppImage- und Linux-Pakete werden weiterhin automatisch erstellt; die Release-Seite zeigt neue Versionen direkt nach der Veröffentlichung.',
        en: 'Android, AppImage and Linux packages are still built automatically, and the release page shows new versions immediately after publishing.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Der GitHub-Fallback der Update-Prüfung zeigt jetzt auf das aktuelle BonoDND-Repository.',
        en: 'Fixed the GitHub update-check fallback to point at the current BonoDND repository.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.12.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Waffen und Zauber richten ihre Schnellwürfe jetzt automatisch anhand der Eintragsdaten ein: Waffen unterstützen ein- und zweihändige Modi, Zauber Stufen zum Wirken sowie Angriffs- und Rettungswurfswerte; die Einrichtung bleibt anpassbar und lässt sich auf den Automatikstand zurücksetzen.',
        en: 'Weapons and spells now prepare their quick rolls automatically from entry data: weapons support one- and two-handed modes, spells use cast level plus attack and save values, and each setup stays editable with a reset to automatic.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Material-3-Bewegung zieht sich jetzt durch die ganze App: geteilte Seiten- und Tab-Übergänge, Container-Transformationen von Karten zu Detailansichten, weiche Aufklappbereiche, animierte Zahlen und dezentes Druckfeedback; bei aktivierter Bewegungsreduzierung erscheinen Änderungen sofort.',
        en: 'Material 3 motion now runs through the app: shared-axis page and tab transitions, card-to-detail container transforms, smooth expanding sections, animated numbers and subtle press feedback, with instant changes when reduced motion is enabled.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Menüs, Dropdowns und Dialoge nutzen jetzt abgestimmte Material-3-Übergänge; Erstellungsabläufe wie „Neuer Charakter“ sowie Hinzufügen- und Importoptionen öffnen als responsive Schubladen – als Bottom Sheet auf schmalen und als zentrierte Sheets auf breiten Bildschirmen.',
        en: 'Menus, dropdowns and dialogs now use coordinated Material 3 transitions, and creation flows such as New Character and add/import options open as responsive drawers: bottom sheets on compact screens and centered sheets on wide layouts.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Neue gewellte Material-3-Ladeanimationen ersetzen die bisherigen Spinner in der gesamten App; beim Update-Download bleiben heruntergeladene Größe und Fortschritt in Prozent sichtbar.',
        en: 'New wavy Material 3 loading indicators replace the previous spinners across the app, while update downloads keep showing the downloaded size and percentage progress.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Die kompakte Ansicht des Character Creators lief auf schmalen Bildschirmen über; die Schritte passen sich jetzt sauber an die verfügbare Breite an.',
        en: 'Fixed the compact Character Creator overflowing on narrow screens; its steps now fit the available width cleanly.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Beim Update-Download gingen Größenangabe und Fortschritt durch die neue Ladeanzeige verloren; beides wird wieder zuverlässig angezeigt.',
        en: 'Fixed update downloads losing their size readout and progress display with the new loading indicator; both are shown reliably again.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.11.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Waffen-, Zauber- und Ausrüstungs-Tabs nutzen jetzt eine gemeinsame überarbeitete Oberfläche mit Übersichtszeile, beschrifteten Aktionen zum Hinzufügen und Importieren, Suche, adaptiven Karten, Detailansichten und gegliederten Bearbeitungsformularen.',
        en: 'The Weapons, Spells and Equipment tabs now share a redesigned interface with summary headers, labeled add/import actions, search, adaptive cards, detail sheets and sectioned editor forms.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Waffen speichern jetzt Gewicht, Wert und Eigenschaften, Ausrüstungsgegenstände Gewicht und Wert; Wiki-Importe befüllen diese Felder automatisch.',
        en: 'Weapons now store weight, value and properties, and equipment items store weight and value; wiki imports populate these fields automatically.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Das Zauberbuch verwaltet Zauber jetzt direkt: Alle Zauber werden nach Stufe gruppiert und bieten Filter für Alle, Vorbereitet und Bekannt, Statuswechsel sowie Aktionen zum Hinzufügen, Importieren, Bearbeiten und Löschen direkt im Tab.',
        en: 'The Spellbook now manages spells directly: all spells are grouped by level with All/Prepared/Known filters, status toggles and add/import/edit/delete actions in the tab.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Notizen haben jetzt eine eigene Schaltfläche im Mehr-Menü mit einer eigenen Seite; das Charakterprofil behält vier Tabs.',
        en: 'Notes now have their own button in the More menu with a standalone page, while Character Profile keeps four tabs.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Wiki-Importauswahlen gruppieren Editionen mit gleichem Namen jetzt mit Versionsanzeige, zeigen die Versionspriorität und erlauben den Editionswechsel über die Quellenangabe, wobei nur eine Version pro Name ausgewählt wird.',
        en: 'Wiki import pickers now group same-name editions with version badges, show the version preference chip and allow switching editions from the source tag while selecting only one version per name.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Die kompakte Zauberwirken-Karte richtet ihre 2×2-Felder gleichmäßig aus und nutzt kürzere deutsche Beschriftungen; die Währungskarte der Ausrüstung zeigt alle fünf Währungen jetzt in einer kompakten Zeile.',
        en: 'The compact spellcasting card aligns its 2×2 fields consistently and uses shorter German labels; the equipment currency card now fits all five currencies in a compact single row.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Waffen- und Zauberkarten verzichten zugunsten einer übersichtlicheren, dichteren Liste auf Beschreibungsvorschauen; die vollständigen Beschreibungen bleiben in der Detailansicht.',
        en: 'Weapon and spell cards omit description previews for a cleaner, denser list; full descriptions remain in the details view.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Zauberstufen im Zauberbuch lassen sich jetzt per Klick auf die Überschrift ein- und ausklappen; die Stufen starten eingeklappt, und aktive Suche oder Filter klappen passende Stufen automatisch auf.',
        en: 'Spell levels in the spellbook can now be collapsed by tapping their header; levels start collapsed, and active search or filters automatically reveal matching levels.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Wiki-Waffeneigenschaften mit Quellenangabe wie F|XPHB wurden als Rohcodes angezeigt; sie erscheinen jetzt als lesbare Bezeichnungen wie Finesse, Light und Thrown, auch bei bereits gespeicherten Waffen.',
        en: 'Fixed source-qualified wiki weapon properties such as F|XPHB displaying as raw codes; they now appear as readable labels such as Finesse, Light and Thrown, including on existing stored weapons.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Wiki-Auswahlen mit Einzelauswahl gaben nach einem Versionswechsel über die Quellenangabe nicht die gewählte Edition zurück.',
        en: 'Fixed single-select wiki pickers not returning the chosen edition after switching versions from the source tag.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.10.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Wiki-Einträge mit gleichem Namen werden jetzt zu einer Karte mit Versionsanzahl zusammengefasst; die Quellenangabe öffnet eine Versionsauswahl und wechselt die angezeigte Version direkt im Eintrag.',
        en: 'Wiki entries sharing a name are now grouped into one card with a version count; the source tag opens a version chooser and swaps the displayed version directly inside the entry.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'In den Einstellungen lassen sich jetzt alle gespeicherten Versionshinweise ansehen; die Changelog-Historie wurde bis zur ersten getaggten Version 1.0.3 ergänzt.',
        en: 'Settings now lets you browse all stored release notes; the changelog history was backfilled through the first tagged release, 1.0.3.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Neue globale Versionspriorität (Aus / 2014 bevorzugen / 2024 bevorzugen) bestimmt bei gleichen Namen die angezeigte Edition in Browsen, Suche, Favoriten und Verlauf; Quellenfilter und Reprint-Verknüpfungen bleiben vorrangig.',
        en: 'A new global version preference (Off / Prefer 2014 / Prefer 2024) chooses the displayed edition for duplicate names across browsing, search, favorites and recent entries; source filters and reprint links still take priority.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Favoriten werden jetzt namensbasiert verwaltet; gespeicherte und zuletzt gelesene Karten zeigen passende Varianten als eine Karte mit Versionsanzahl.',
        en: 'Favorites are now managed at name level; saved and recently viewed cards group matching variants into one card with a version count.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.9.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Ruckeln beim Scrollen auf Geräten mit hoher Bildwiederholrate – Karten, Hintergründe und Symbole werden jetzt deutlich günstiger dargestellt, sodass Listen und Charakterseiten flüssiger laufen.',
        en: 'Fixed choppy scrolling on high-refresh-rate devices by making card surfaces, page backgrounds and icons much cheaper to draw, so lists and character sheets scroll more smoothly.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.9.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neuer Würfelbecher mit echten Zufallswürfen für W4–W100, gemischten Würfelpools, Modifikatoren, Vorteil/Nachteil, temporären Anpassungen und animierter Ergebnisanzeige.',
        en: 'New dice roller with genuine random rolls for d4–d100, mixed dice pools, modifiers, advantage/disadvantage, temporary adjustments and animated results.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Die Wurf-Historie wird dauerhaft gespeichert und bietet Filter für Charakter und aktive Sitzung, Wiederholen, kritischen Schaden sowie optionale gespeicherte Wurfkonfigurationen für Waffen und Zauber.',
        en: 'Roll history is saved persistently and offers character and active-session filters, repeat, critical damage and optional saved roll setups for weapons and spells.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Schnellwürfe für Attribute, Rettungswürfe, Fertigkeiten, Initiative, Waffen und Zauber nutzen direkt die Charakterwerte; der Würfelbecher ist auch über die Sitzung erreichbar.',
        en: 'Quick rolls for abilities, saving throws, skills, Initiative, weapons and spells use character stats directly; the dice tray is also accessible from sessions.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.8.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Seitenübergänge wirkten beim Zurücknavigieren ruckartig und schnappten zurück; Seiten blenden jetzt sauber und ohne horizontales Verschieben über.',
        en: 'Fixed page transitions feeling jerky and snapping back when navigating back; pages now fade cleanly without horizontal movement.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.8.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neuer Character Creator mit geführtem 9-Schritte-Assistenten, strukturierten Klassen-, Rassen-, Hintergrund- und Talentdaten, Zauberkontingenten, Ausrüstungspaketen und Prüfansicht.',
        en: 'New Character Creator with a guided 9-step wizard, structured class, race, background and feat data, spell quotas, equipment loadouts and a review screen.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Alle Wiki-Detailseiten wurden neu gestaltet – mit adaptivem Layout, klaren Abschnitten, Schnellnavigation, Quellenangaben und Versionswechsel.',
        en: 'All wiki detail pages redesigned with an adaptive layout, clearer sections, quick navigation, source attribution and version switching.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Die Wiki-Suche in Auswahlen bevorzugt Namen und Metadaten, unterstützt mehrere Suchbegriffe und zeigt lokalisierte Hinweise auf Treffer in Beschreibungen.',
        en: 'Wiki picker search now prioritizes names and metadata, supports multi-term queries and shows localized description-match hints.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Änderungen an vorgelagerten Character-Creator-Schritten erkennen jetzt betroffene Folgeschritte und fragen vor dem Zurücksetzen nach.',
        en: 'Upstream Character Creator changes now detect affected downstream steps and confirm before clearing them.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Der Charakter wird in einer einzelnen Datenbanktransaktion gespeichert; doppelte Namen werden unabhängig von Groß-/Kleinschreibung und Leerzeichen abgelehnt.',
        en: 'Characters are saved in a single database transaction; duplicate names are rejected case- and whitespace-insensitively.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Bei der Standardwerte-Methode konnten Attributswerte nicht getauscht werden.',
        en: 'Fixed ability scores not being swappable with the Standard Array method.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Legacy-XML-Rassenboni wurden im Character Creator nicht angewendet.',
        en: 'Fixed legacy XML racial ability bonuses not being applied in the Character Creator.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Quellen- und Editionsangaben sahen wie klickbare Schaltflächen aus; nur echte Aktionen sind jetzt hervorgehoben.',
        en: 'Fixed source and edition metadata looking clickable; only real actions are highlighted now.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.7.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neue Wiki-Auswahl für Zauber, Gegenstände, Kreaturen und Waffen mit Suche und Filtern.',
        en: 'New wiki pickers for spells, items, creatures and weapons with search and filters.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Waffen lassen sich jetzt direkt aus dem Wiki importieren – inklusive Werten und Beschreibung.',
        en: 'Weapons can now be imported directly from the wiki, including stats and descriptions.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Gegenstände nutzen jetzt dasselbe „+“-Menü zum Hinzufügen und Importieren wie Zauber und Waffen.',
        en: 'Equipment now uses the same “+” menu for adding and importing items as spells and weapons.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Beim Wechseln der unteren Tabs landest du wieder auf der Hauptseite des Tabs.',
        en: 'Switching bottom tabs now returns you to that tab’s main screen.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Neue gewellte Ladeanimationen in der gesamten App, auch beim Update-Download.',
        en: 'New wavy loading indicators across the app, including update downloads.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Überarbeitete HP-Leiste mit klaren Lebensbereichen, Temp-TP-Anzeige, Schadensspur und Heilungseffekt.',
        en: 'Polished HP bar with clearer health zones, temporary HP display, damage trail and healing pulse.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Nach dem Tab-Wechsel konnten alte Import- oder Detailseiten wieder erscheinen.',
        en: 'Fixed old import or detail screens reappearing after switching tabs.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Auf der Ausrüstungsseite fehlte das gemeinsame Hinzufügen-/Importmenü.',
        en: 'Fixed the missing shared add/import menu on the Equipment screen.',
      ),
    ],
  ),

  ChangelogRelease(
    version: '4.6.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Notizen unterstützen jetzt Blockbearbeitung, Bilder, Vektorzeichnungen, Kameraaufnahmen und Bildannotationen.',
        en: 'Notes now support block-based editing, images, vector drawings, camera capture and image annotations.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Wiki-Importe bewahren jetzt Quellenangaben, und Detailseiten verlinken verwandte Einträge.',
        en: 'Wiki imports now preserve source provenance, and detail pages link related entries.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Gespeicherte Wiki-Karten liefen mit Quellen-Badges über.',
        en: 'Fixed saved wiki entry cards overflowing with provenance badges.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.5.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neuer Kompendium-Hub mit Kategoriebrowser, globaler Suche, Favoriten und zuletzt gelesenen Einträgen.',
        en: 'New Compendium hub with category browser, global search, favorites and recently viewed entries.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Weniger Neuaufbauten beim Tab-Wechsel im Charakterbereich und ermöglichte Fortschrittsanzeige für APK-Downloads.',
        en: 'Reduced Character tab rebuilds for smoother tab switching and enabled determinate APK download progress.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.4.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Die Zustandsauswahl nutzt jetzt ein Symbolraster mit zusätzlichen Zuständen; RK-, Inspirations- und Initiative-Steuerelemente lassen sich per Halten wiederholen.',
        en: 'The condition picker now uses an icon grid with additional conditions, and AC, inspiration and initiative controls support hold-to-repeat stepping.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Lokalisierte Fertigkeitssymbole auf Deutsch; die Animation der TP-Leiste wurde verfeinert.',
        en: 'Fixed localized skill icons in German and refined the HP bar width animation.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.3.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neue TP-Leiste mit farbigen Lebensbereichen und Leiste für temporäre TP.',
        en: 'New HP bar with health-zone colors and a temporary HP strip.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Animierte Wechsel der unteren Tabs, Rast-Aktionen in der App-Leiste sowie Größen- und Fortschrittsanzeige im Updater.',
        en: 'Animated bottom-tab changes, rest actions moved to the app bar, and download size plus determinate progress in the updater.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.2.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neues Fantasy-Designsystem mit Cinzel- und Inter-Typografie, eigenem D&D-Symbolsatz sowie hellem und dunklem Design für die gesamte App.',
        en: 'New fantasy design system with Cinzel and Inter typography, a custom D&D icon set, and light and dark themes across the app.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Neu gestaltete Charakterseite, Startansicht und Navigationsleiste mit dauerhaften unteren Tabs sowie ein Notizsystem mit mehreren charakterbezogenen Notizen.',
        en: 'Redesigned Character profile, home screen and navigation shell with persistent bottom tabs, plus a multi-note system with character-linked notes.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Modernisierte Flutter- und Android-Werkzeuge; Einstellungen und App-Status liegen nicht mehr im Charakter-Drawer.',
        en: 'Modernized Flutter and Android tooling and moved settings and app status out of the character drawer.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.1.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Erweiterte Foundry-VTT-Unterstützung mit vollständigen Akteurdaten, bearbeitbaren Notizen und Aktionen für lange Rasten.',
        en: 'Expanded Foundry VTT character support with full actor data, editable notes and long rest actions.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.0.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Zauber fehlten in Foundry-VTT-Charakteransichten.',
        en: 'Fixed spells missing from Foundry VTT character views.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '4.0.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Foundry-VTT-Integration mit Verbindungseinrichtung und synchronisierten Charakterbögen für Akteure, Werte, Zauber, Gegenstände und Notizen hinzugefügt.',
        en: 'Added Foundry VTT integration with connection setup and synced character sheets for actors, stats, spells, items and notes.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '3.0.5',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'In den Einstellungen kann jetzt manuell nach App-Updates gesucht werden.',
        en: 'Settings now includes a manual check-for-updates action.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '3.0.4',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Die automatische Update-Verarbeitung wurde verbessert, Abhängigkeiten aktualisiert und GitLab-Builds ergänzt.',
        en: 'Improved automatic update handling, refreshed bundled dependencies and added GitLab build support.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '3.0.3',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Layout- und Ablaufprobleme im Character Creator sowie Probleme der Build-Automatisierung.',
        en: 'Fixed Character Creator layout and workflow issues, plus build automation problems.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '3.0.2',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Fehler bei der Speicherung von Charakterprofilen und im Character Creator.',
        en: 'Fixed character profile and Character Creator persistence bugs.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '3.0.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Google-Play-Store-Unterstützung und automatische Update-Verarbeitung für Android hinzugefügt.',
        en: 'Added Google Play Store release support and automatic update handling for Android.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Abhängigkeiten und Projektlizenz aktualisiert.',
        en: 'Updated dependencies and project licensing.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '3.0.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Geführten Character Creator mit Wiki-gestützter Klassen-, Rassen-, Hintergrund-, Talent- und Zauberauswahl, Attributwerten, Persönlichkeitsfeldern und Startinventar hinzugefügt.',
        en: 'Added the guided Character Creator with wiki-backed class, race, background, feat and spell selection, ability scores, personality fields and starting inventory.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Wiki-Ansicht und Bearbeitung für Ausrüstung und magische Gegenstände hinzugefügt.',
        en: 'Added wiki browsing and editing for equipment and magic items.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Linux-AppImage-Paketierung hinzugefügt.',
        en: 'Added Linux AppImage packaging.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '2.0.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Vollständigen Wiki-Editor für Klassen, Rassen, Hintergründe, Talente, Zauber, Kreaturen und Gegenstände hinzugefügt.',
        en: 'Added the full wiki editor for classes, races, backgrounds, feats, spells, creatures and items.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Build-Probleme des Wiki-Editors.',
        en: 'Fixed wiki editor build issues.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.6.3',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Farben und Layouts in Zauberbuch, Charakter, Notizen, Inventar und Sitzungsansichten aufgefrischt.',
        en: 'Refreshed colors and layouts across the spellbook, character, notes, inventory and session screens.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.6.2',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Probleme in Host- und Client-Ansichten während Spielsitzungen.',
        en: 'Fixed host and client view issues during game sessions.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.6.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Verbindungs-, Spielersynchronisations- und Charakterwechselprobleme in Spielsitzungen.',
        en: 'Fixed game-session connection, player sync and character transition issues.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.6.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'LAN-Spielsitzungen mit Host-/Beitritts-Lobby, gemeinsamem Initiativtracker, Zugverwaltung und Live-Aktualisierung von TP und RK der Charaktere hinzugefügt.',
        en: 'Added LAN game sessions with a host/join lobby, shared initiative tracker, turn advancement and live character HP and AC updates.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.7',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Letzte Korrektur der Initiativebonus-Berechnung.',
        en: 'Final correction to initiative bonus calculation.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.6',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Falsche Werte beim Initiativebonus.',
        en: 'Fixed incorrect initiative bonus values.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.5',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Flutter- und Android-Gradle-Werkzeuge aktualisiert.',
        en: 'Updated Flutter and Android Gradle tooling.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Build-Probleme nach dem Werkzeug-Update.',
        en: 'Fixed build issues after the tooling update.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.4',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'MIT-Lizenz und Release-Repository hinzugefügt sowie die Release-Tag-Erstellung korrigiert.',
        en: 'Added the MIT license and release repository, and corrected release tagging.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.2',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Falsche Beschriftung in der Werteansicht.',
        en: 'Fixed an incorrect label in the stats view.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.1',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Farben in Charakter- und Wiki-Editor-Ansichten angepasst.',
        en: 'Adjusted colors in character and wiki editor views.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.5.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Beschreibungen für Fertigkeiten in der Werteansicht des Charakters hinzugefügt.',
        en: 'Added descriptions to skill rows in the character stats view.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.4.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Gegenstände und Waffen können jetzt eingestimmt werden; die App verwaltet die Einstimmung und begrenzt sie auf drei Gegenstände.',
        en: 'Items and weapons now support attunement tracking with a three-item limit.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.3.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Vollständige deutsche und englische Lokalisierung mit Sprachauswahl in der App hinzugefügt.',
        en: 'Added full German and English localization with an in-app language switch.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Safe-Area-Abstände auf Geräten mit Aussparungen; der Updater wurde aktualisiert.',
        en: 'Fixed safe-area spacing on notched devices; the updater was updated.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.2.2',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: TP-Leisten-Anzeige sowie Speichern und Laden von Werten; Übungs- und Initiativberechnungen und Tablet-Layouts wurden korrigiert.',
        en: 'Fixed health bar display and stat saving/loading; proficiency and initiative calculations and tablet layouts were corrected.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.2.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Monochromes Material-You-App-Symbol hinzugefügt.',
        en: 'Added a monochrome Material You launcher icon.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Darstellung auf größeren Bildschirmen, EP- und Stufenanzeige sowie Tablet-Layouts verbessert.',
        en: 'Improved larger-screen orientation, XP and level display and tablet layouts.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.1.0',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Integrierte Update-Prüfung und App-Aktualisierung mit Downloadfortschritt hinzugefügt.',
        en: 'Added built-in update checking and app updating with download progress.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.9',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Importe auf der Zauberbuchseite; die App-Paketierung wurde aktualisiert.',
        en: 'Fixed spell page imports and updated app packaging.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.8',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Talentimporte in Charakterprofilen.',
        en: 'Fixed feat imports on character profiles.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.7',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.improvements,
        de: 'Android-Release-Signierung und Build-Konfiguration aktualisiert.',
        en: 'Updated Android release signing and build configuration.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.6',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Notizen wurden nicht aus dem Speicher geladen.',
        en: 'Fixed notes not loading from storage.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.5',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Import und Export des Bewegungswerts.',
        en: 'Fixed movement value import and export.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.4',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.fixes,
        de: 'Behoben: Parsen von Rettungswürfen.',
        en: 'Fixed saving throw parsing.',
      ),
    ],
  ),
  ChangelogRelease(
    version: '1.0.3',
    entries: [
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Erste BonoDND-Version mit Charakterprofilen, Attribut- und Fertigkeitsbögen, Rettungswürfen, Zauberbuch, Waffen, Inventar, Notizen und Wiki-Ansicht.',
        en: 'Initial BonoDND release with character profiles, ability and skill sheets, saving throws, spellbook, weapons, inventory, notes and wiki browsing.',
      ),
      ChangelogEntry(
        category: ChangelogCategory.features,
        de: 'Zauber zeigen Dauer und Reichweite an.',
        en: 'Spell entries display duration and reach details.',
      ),
    ],
  ),
];

ChangelogRelease? changelogForVersion(String version) {
  for (final release in changelogReleases) {
    if (release.version == version) return release;
  }
  return null;
}
