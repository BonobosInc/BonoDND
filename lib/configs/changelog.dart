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
];

ChangelogRelease? changelogForVersion(String version) {
  for (final release in changelogReleases) {
    if (release.version == version) return release;
  }
  return null;
}
