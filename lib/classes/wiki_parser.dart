import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_database_manager.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_xml_codec.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:xml/xml.dart' as xml;

class WikiParser {
  final WikiDatabaseManager _dbManager;

  WikiParser({WikiDatabaseManager? dbManager})
    : _dbManager = dbManager ?? WikiDatabaseManager();

  Future<List<ClassData>> get classes async => _dbManager.getAllClasses();
  Future<List<RaceData>> get races async => _dbManager.getAllRaces();
  Future<List<BackgroundData>> get backgrounds async =>
      _dbManager.getAllBackgrounds();
  Future<List<FeatData>> get feats async => _dbManager.getAllFeats();
  Future<List<SpellData>> get spells async => _dbManager.getAllSpells();
  Future<List<Creature>> get creatures async => _dbManager.getAllCreatures();
  Future<List<ItemData>> get items async => _dbManager.getAllItems();

  Future<Map<String, int>> getEntityCounts() => _dbManager.getEntityCounts();

  Future<bool> isEmpty() async {
    final classesList = await classes;
    final racesList = await races;
    final backgroundsList = await backgrounds;
    return classesList.isEmpty ||
        racesList.isEmpty ||
        backgroundsList.isEmpty;
  }

  Future<void> loadXml() async {
    await _dbManager.database;
    await _performAutoMigration();
  }

  // -------------------------------------------------------------------------
  // Legacy XML auto migration
  // -------------------------------------------------------------------------

  Future<void> _performAutoMigration() async {
    try {
      final migrationStatus = await _dbManager.getMigrationStatus();
      if (migrationStatus['migrated'] == true) return;
      final isDatabaseEmpty = await _dbManager.isDatabaseEmpty();
      if (!isDatabaseEmpty) {
        await _dbManager.setMigrationStatus(migrated: true);
        return;
      }
      final savedFilePath = await _getLegacyXmlPath();
      final file = File(savedFilePath);
      if (await file.exists()) {
        final xmlData = await file.readAsString();
        await _createBackup(file);
        await importXmlData(xmlData);
        await _dbManager.setMigrationStatus(
          migrated: true,
          migrationDate: DateTime.now().toIso8601String(),
          sourceFile: savedFilePath,
        );
      } else {
        await _dbManager.setMigrationStatus(
          migrated: true,
          migrationDate: DateTime.now().toIso8601String(),
          sourceFile: 'none',
        );
      }
    } catch (error) {
      if (kDebugMode) {
        print('Error during automatic migration: $error');
      }
    }
  }

  Future<void> _createBackup(File originalFile) async {
    try {
      final backupPath = '${originalFile.path}.backup';
      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        await originalFile.copy(backupPath);
      }
    } catch (_) {}
  }

  Future<String> _getLegacyXmlPath() async {
    if (Platform.isWindows) {
      final isDebugMode = bool.fromEnvironment('dart.vm.product') == false;
      if (isDebugMode) return './temp/wiki.xml';
      final appSupportDir = await getApplicationSupportDirectory();
      return '${appSupportDir.path}/wiki.xml';
    }
    final appSupportDir = await getApplicationSupportDirectory();
    return '${appSupportDir.path}/wiki.xml';
  }

  Future<String> createBackup({String reason = ''}) =>
      _dbManager.createBackup(reason: reason);

  /// Clears the compendium after creating a backup. Returns the backup path.
  Future<String> deleteXml() async {
    final backupPath = await _dbManager.createBackup(reason: 'deleteXml');
    await _dbManager.clearDatabase();
    await _dbManager.database;
    return backupPath;
  }

  // -------------------------------------------------------------------------
  // Import / export
  // -------------------------------------------------------------------------

  static Future<WikiXmlParseResult> parseXmlInIsolate(String xmlData) {
    return Isolate.run(() => parseCompendiumXml(xmlData));
  }

  /// Backwards-compatible immediate replace-all import.
  Future<void> importXml(String sourceFilePath) async {
    final xmlData = await File(sourceFilePath).readAsString();
    await importXmlData(xmlData);
  }

  Future<void> importXmlData(String xmlData) async {
    final parsed = await parseXmlInIsolate(xmlData);
    final plan = buildWikiImportPlan(
      incoming: parsed.entries,
      existing: emptyWikiEntryMap(),
      parseWarnings: parsed.warnings,
    );
    await _dbManager.applyImportPlan(
      plan,
      replaceAll: true,
      fileName: 'legacy-import',
    );
  }

  /// Parses/validates an XML file and compares it to the current compendium.
  /// The returned plan can be previewed and then applied with [applyImportPlan].
  Future<WikiImportPlan> prepareImportFile(
    String sourceFilePath, {
    String? fileName,
  }) async {
    final xmlData = await File(sourceFilePath).readAsString();
    return prepareImportData(xmlData, fileName: fileName);
  }

  Future<WikiImportPlan> prepareImportData(
    String xmlData, {
    String? fileName,
  }) async {
    final parsed = await parseXmlInIsolate(xmlData);
    final existing = await _dbManager.loadAllEntryMap();
    return buildWikiImportPlan(
      incoming: parsed.entries,
      existing: existing,
      parseWarnings: parsed.warnings,
    );
  }

  Future<WikiImportResult> applyImportPlan(
    WikiImportPlan plan, {
    required bool replaceAll,
    String? fileName,
  }) {
    return _dbManager.applyImportPlan(
      plan,
      replaceAll: replaceAll,
      fileName: fileName,
    );
  }

  Future<void> exportXml() async {
    try {
      final entries = await _dbManager.loadAllEntryMap();
      final xmlString = buildWikiCompendiumXml(entries);
      if (Platform.isAndroid || Platform.isIOS) {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/wiki_export.xml');
        await tempFile.writeAsString(xmlString);
        final shareFile = XFile(tempFile.path);
        await SharePlus.instance.share(
          ShareParams(files: [shareFile], text: 'Exported Wiki'),
        );
      } else {
        final destinationUri = await FilePicker.saveFile(
          dialogTitle: 'Wiki speichern',
          fileName: 'wiki_export.xml',
          bytes: utf8.encode(xmlString),
        );
        if (destinationUri == null) {
          throw Exception('Export abgebrochen.');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error exporting XML: $e');
      }
      rethrow;
    }
  }

  // -------------------------------------------------------------------------
  // CRUD
  // -------------------------------------------------------------------------

  Future<void> addClass(ClassData classData) async {
    await _dbManager.insertClass(classData);
  }

  Future<void> addRace(RaceData raceData) async {
    await _dbManager.insertRace(raceData);
  }

  Future<void> addBackground(BackgroundData backgroundData) async {
    await _dbManager.insertBackground(backgroundData);
  }

  Future<void> addFeat(FeatData featData) async {
    await _dbManager.insertFeat(featData);
  }

  Future<void> addSpell(SpellData spellData) async {
    await _dbManager.insertSpell(spellData);
  }

  Future<void> addCreature(Creature creature) async {
    await _dbManager.insertCreature(creature);
  }

  Future<void> addItem(ItemData itemData) async {
    await _dbManager.insertItem(itemData);
  }

  /// Duplicate-safe by-id operations.
  Future<void> deleteEntryById(String category, int id) =>
      _dbManager.deleteEntryById(category, id);

  Future<int> updateEntryById(String category, int id, dynamic data) =>
      _dbManager.updateEntryById(category, id, data);

  // Legacy name-based wrappers kept for compatibility.
  Future<void> deleteClassFromXml(
    xml.XmlDocument document,
    String className,
  ) async {
    await _dbManager.deleteClass(className);
  }

  Future<void> updateClassInXml(
    xml.XmlDocument document,
    String oldName,
    ClassData classData,
  ) async {
    await _dbManager.updateClass(oldName, classData);
  }

  Future<void> deleteRaceFromXml(
    xml.XmlDocument document,
    String raceName,
  ) async {
    await _dbManager.deleteRace(raceName);
  }

  Future<void> updateRaceInXml(
    xml.XmlDocument document,
    String oldName,
    RaceData raceData,
  ) async {
    await _dbManager.updateRace(oldName, raceData);
  }

  Future<void> deleteBackgroundFromXml(
    xml.XmlDocument document,
    String backgroundName,
  ) async {
    await _dbManager.deleteBackground(backgroundName);
  }

  Future<void> updateBackgroundInXml(
    xml.XmlDocument document,
    String oldName,
    BackgroundData backgroundData,
  ) async {
    await _dbManager.updateBackground(oldName, backgroundData);
  }

  Future<void> deleteFeatFromXml(
    xml.XmlDocument document,
    String featName,
  ) async {
    await _dbManager.deleteFeat(featName);
  }

  Future<void> updateFeatInXml(
    xml.XmlDocument document,
    String oldName,
    FeatData featData,
  ) async {
    await _dbManager.updateFeat(oldName, featData);
  }

  Future<void> deleteSpellFromXml(
    xml.XmlDocument document,
    String spellName,
  ) async {
    await _dbManager.deleteSpell(spellName);
  }

  Future<void> updateSpellInXml(
    xml.XmlDocument document,
    String oldName,
    SpellData spellData,
  ) async {
    await _dbManager.updateSpell(oldName, spellData);
  }

  Future<void> deleteCreatureFromXml(
    xml.XmlDocument document,
    String creatureName,
  ) async {
    await _dbManager.deleteCreature(creatureName);
  }

  Future<void> updateCreatureInXml(
    xml.XmlDocument document,
    String oldName,
    Creature creature,
  ) async {
    await _dbManager.updateCreature(oldName, creature);
  }

  Future<void> deleteItemFromXml(
    xml.XmlDocument document,
    String itemName,
  ) async {
    await _dbManager.deleteItem(itemName);
  }

  Future<void> updateItemInXml(
    xml.XmlDocument document,
    String oldName,
    ItemData itemData,
  ) async {
    await _dbManager.updateItem(oldName, itemData);
  }
}
