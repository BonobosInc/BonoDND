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
