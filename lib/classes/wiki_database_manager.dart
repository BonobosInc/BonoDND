import 'dart:convert';
import 'dart:io';

import 'package:dnd/classes/dice/roll_automation.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_database_schema.dart';
import 'package:dnd/classes/wiki_import.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class WikiDatabaseManager {
  Database? _db;
  final String? _databasePathOverride;
  final String? _backupDirOverride;

  WikiDatabaseManager({String? databasePath, String? backupDir})
    : _databasePathOverride = databasePath,
      _backupDirOverride = backupDir;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<String> _getPath() async {
    if (_databasePathOverride != null) return _databasePathOverride;
    if (Platform.isWindows &&
        bool.fromEnvironment('dart.vm.product') == false) {
      return './temp/wiki.db';
    }
    final appSupportDir = await getApplicationSupportDirectory();
    return p.join(appSupportDir.path, 'wiki.db');
  }

  Future<String> databasePath() => _getPath();

  Future<Database> _initDatabase() async {
    final path = await _getPath();
    if (path != ':memory:') {
      final parent = Directory(p.dirname(path));
      if (!await parent.exists()) await parent.create(recursive: true);
    }
    return openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: _onOpen,
    );
  }

  static final Map<String, String Function()> _tableStatements = {
    'wiki_version': WikiDatabaseSchema.createVersionTable,
    'wiki_migration': WikiDatabaseSchema.createMigrationTable,
    'wiki_classes': WikiDatabaseSchema.createClassesTable,
    'wiki_class_autolevels': WikiDatabaseSchema.createClassAutolevelsTable,
    'wiki_class_features': WikiDatabaseSchema.createClassFeaturesTable,
    'wiki_class_slots': WikiDatabaseSchema.createClassSlotsTable,
    'wiki_races': WikiDatabaseSchema.createRacesTable,
    'wiki_race_traits': WikiDatabaseSchema.createRaceTraitsTable,
    'wiki_backgrounds': WikiDatabaseSchema.createBackgroundsTable,
    'wiki_background_traits': WikiDatabaseSchema.createBackgroundTraitsTable,
    'wiki_feats': WikiDatabaseSchema.createFeatsTable,
    'wiki_spells': WikiDatabaseSchema.createSpellsTable,
    'wiki_spell_classes': WikiDatabaseSchema.createSpellClassesTable,
    'wiki_creatures': WikiDatabaseSchema.createCreaturesTable,
    'wiki_creature_traits': WikiDatabaseSchema.createCreatureTraitsTable,
    'wiki_creature_actions': WikiDatabaseSchema.createCreatureActionsTable,
    'wiki_creature_legendary': WikiDatabaseSchema.createCreatureLegendaryTable,
    'wiki_items': WikiDatabaseSchema.createItemsTable,
    'wiki_entry_meta': WikiDatabaseSchema.createEntryMetaTable,
    'wiki_imports': WikiDatabaseSchema.createImportsTable,
  };

  Future<void> _onCreate(Database db, int version) async {
    for (final statement in WikiDatabaseSchema.allTableStatements) {
      await db.execute(statement);
    }
    await db.insert('wiki_version', {
      'versionNumber': WikiDatabaseSchema.version,
    });
  }

  Future<void> _onOpen(Database db) async {
    await _ensureAllTablesExist(db);
    await _ensureMissingColumns(db);
  }

  Future<void> _ensureAllTablesExist(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    );
    final existing = tables.map((t) => t['name'] as String).toSet();
    for (final entry in _tableStatements.entries) {
      if (!existing.contains(entry.key)) {
        await db.execute(entry.value());
      }
    }
    for (final statement in WikiDatabaseSchema.indexStatements) {
      await db.execute(statement);
    }
  }

  Future<void> _ensureMissingColumns(Database db) async {
    const columns = <String, List<List<String>>>{
      'wiki_classes': [
        ['spellAbility', 'TEXT'],
        ['armor', 'TEXT'],
        ['weapons', 'TEXT'],
        ['tools', 'TEXT'],
        ['wealth', 'TEXT'],
        ['creator', 'TEXT'],
      ],
      'wiki_races': [
        ['creator', 'TEXT'],
      ],
      'wiki_backgrounds': [
        ['creator', 'TEXT'],
      ],
      'wiki_feats': [
        ['modifiers', 'TEXT'],
        ['proficiency', 'TEXT'],
        ['creator', 'TEXT'],
      ],
      'wiki_spells': [
        ['rolls', 'TEXT'],
        ['automation', 'TEXT'],
      ],
      'wiki_class_slots': [
        ['slot10', 'INTEGER'],
      ],
      'wiki_creatures': [
        ['acText', 'TEXT'],
        ['hpText', 'TEXT'],
        ['spells', 'TEXT'],
        ['slots', 'TEXT'],
        ['environment', 'TEXT'],
      ],
      'wiki_items': [
        ['magic', 'TEXT'],
        ['detail', 'TEXT'],
        ['dmg1', 'TEXT'],
        ['dmg2', 'TEXT'],
        ['dmgType', 'TEXT'],
        ['property', 'TEXT'],
        ['range', 'TEXT'],
        ['ac', 'TEXT'],
        ['strength', 'TEXT'],
        ['stealth', 'TEXT'],
        ['automation', 'TEXT'],
      ],
    };
    for (final tableEntry in columns.entries) {
      final info = await db.rawQuery('PRAGMA table_info(${tableEntry.key})');
      if (info.isEmpty) continue;
      final existing = info.map((row) => row['name'] as String).toSet();
      for (final column in tableEntry.value) {
        if (existing.contains(column[0])) continue;
        await db.execute(
          'ALTER TABLE ${tableEntry.key} ADD COLUMN ${column[0]} ${column[1]}',
        );
      }
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute(
          'ALTER TABLE wiki_classes ADD COLUMN spellAbility TEXT',
        );
      } catch (_) {
        // Column may already exist.
      }
    }
    // Version 3 added wiki_items; version 4 adds provenance sidecars; version 5
    // adds optional structured creator payloads. Columns are ensured in onOpen.
    if (oldVersion < 5) {
      try {
        await db.update('wiki_version', {
          'versionNumber': WikiDatabaseSchema.version,
        });
      } catch (_) {
        // Empty/partial legacy files get their version row created onOpen.
      }
    }
  }

  // -------------------------------------------------------------------------
  // Migration status / maintenance
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> getMigrationStatus() async {
    final db = await database;
    final results = await db.query('wiki_migration', limit: 1);
    if (results.isEmpty) {
      return {'migrated': false, 'migrationDate': null, 'sourceFile': null};
    }
    final row = results.first;
    return {
      'migrated': row['migrated'] == 1,
      'migrationDate': row['migrationDate'],
      'sourceFile': row['sourceFile'],
    };
  }

  Future<void> setMigrationStatus({
    required bool migrated,
    String? migrationDate,
    String? sourceFile,
  }) async {
    final db = await database;
    await db.delete('wiki_migration');
    await db.insert('wiki_migration', {
      'migrated': migrated ? 1 : 0,
      'migrationDate': migrationDate,
      'sourceFile': sourceFile,
    });
  }

  Future<void> clearDatabase() async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in const [
        'wiki_class_features',
        'wiki_class_slots',
        'wiki_class_autolevels',
        'wiki_race_traits',
        'wiki_background_traits',
        'wiki_spell_classes',
        'wiki_creature_traits',
        'wiki_creature_actions',
        'wiki_creature_legendary',
        'wiki_classes',
        'wiki_races',
        'wiki_backgrounds',
        'wiki_feats',
        'wiki_spells',
        'wiki_creatures',
        'wiki_items',
        'wiki_entry_meta',
        'wiki_imports',
      ]) {
        await txn.delete(table);
      }
    });
  }

  Future<bool> isDatabaseEmpty() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM wiki_classes) +
        (SELECT COUNT(*) FROM wiki_races) +
        (SELECT COUNT(*) FROM wiki_creatures) AS total_count
    ''');
    return ((result.first['total_count'] as num?)?.toInt() ?? 0) == 0;
  }

  Future<Map<String, int>> getEntityCounts() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM wiki_classes) AS classes,
        (SELECT COUNT(*) FROM wiki_races) AS races,
        (SELECT COUNT(*) FROM wiki_backgrounds) AS backgrounds,
        (SELECT COUNT(*) FROM wiki_feats) AS feats,
        (SELECT COUNT(*) FROM wiki_spells) AS spells,
        (SELECT COUNT(*) FROM wiki_creatures) AS creatures,
        (SELECT COUNT(*) FROM wiki_items) AS items
    ''');
    final row = result.first;
    return {
      for (final entry in row.entries)
        entry.key: (entry.value as num?)?.toInt() ?? 0,
    };
  }

  Future<Map<String, List<dynamic>>> loadAllEntryMap() async {
    return {
      'classes': await getAllClasses(),
      'races': await getAllRaces(),
      'backgrounds': await getAllBackgrounds(),
      'feats': await getAllFeats(),
      'spells': await getAllSpells(),
      'creatures': await getAllCreatures(),
      'items': await getAllItems(),
    };
  }

  // -------------------------------------------------------------------------
  // Backup
  // -------------------------------------------------------------------------

  String _timestampNow() {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}${two(now.second)}';
  }

  /// Copies the wiki database beside itself as
  /// `wiki.db.backup-YYYYMMDD-HHMMSS` and keeps the 5 newest backups.
  Future<String> createBackup({String reason = ''}) async {
    final path = await _getPath();
    if (path == ':memory:') return '';
    final file = File(path);
    if (!await file.exists()) return '';
    try {
      final db = await database;
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {
      // Checkpoint is best-effort.
    }
    final dirPath = _backupDirOverride ?? p.dirname(path);
    final dir = Directory(dirPath);
    if (!await dir.exists()) await dir.create(recursive: true);
    final base = p.basename(path);
    var stamp = _timestampNow();
    var backupFile = File(p.join(dirPath, '$base.backup-$stamp'));
    var suffix = 2;
    while (await backupFile.exists()) {
      backupFile = File(p.join(dirPath, '$base.backup-$stamp-$suffix'));
      suffix += 1;
    }
    await file.copy(backupFile.path);
    // Prune old backups for the same database file, keeping the 5 newest.
    try {
      final pattern = RegExp(
        '^${RegExp.escape(base)}\\.backup-\\d{8}-\\d{6}(-\\d+)?\$',
      );
      final backups = await dir
          .list()
          .where((entity) => entity is File)
          .cast<File>()
          .where((f) => pattern.hasMatch(p.basename(f.path)))
          .toList();
      backups.sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
      while (backups.length > 5) {
        final oldest = backups.removeAt(0);
        try {
          await oldest.delete();
        } catch (_) {}
      }
    } catch (_) {}
    return backupFile.path;
  }

  // -------------------------------------------------------------------------
  // Meta helpers
  // -------------------------------------------------------------------------

  Future<Map<int, WikiEntryMeta>> _loadMetaForIds(
    DatabaseExecutor executor,
    String category,
    List<int> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await executor.query(
      'wiki_entry_meta',
      where: 'category = ? AND entryId IN ($placeholders)',
      whereArgs: [category, ...ids],
    );
    final result = <int, WikiEntryMeta>{};
    for (final row in rows) {
      final entryId = (row['entryId'] as num?)?.toInt();
      if (entryId == null) continue;
      result[entryId] = WikiEntryMeta.fromDbRow(row);
    }
    return result;
  }

  Future<WikiEntryMeta?> _metaForEntryId(
    DatabaseExecutor executor,
    String category,
    int id,
  ) async {
    final rows = await executor.query(
      'wiki_entry_meta',
      where: 'category = ? AND entryId = ?',
      whereArgs: [category, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WikiEntryMeta.fromDbRow(rows.first);
  }

  Future<void> _writeMeta(
    DatabaseExecutor executor, {
    required String category,
    required int entryId,
    required String name,
    required WikiEntryMeta meta,
    int? importIdOverride,
  }) async {
    final values = meta.toDbValues(
      category: category,
      entryId: entryId,
      name: name,
      importIdOverride: importIdOverride,
    );
    final existing = await executor.query(
      'wiki_entry_meta',
      columns: ['id'],
      where: 'category = ? AND entryId = ?',
      whereArgs: [category, entryId],
      limit: 1,
    );
    if (existing.isEmpty) {
      await executor.insert('wiki_entry_meta', values);
    } else {
      await executor.update(
        'wiki_entry_meta',
        values,
        where: 'category = ? AND entryId = ?',
        whereArgs: [category, entryId],
      );
    }
  }

  // -------------------------------------------------------------------------
  // Low-level row inserts (within transaction)
  // -------------------------------------------------------------------------

  Future<int> _insertClassRowWithTxn(Transaction txn, ClassData data) async {
    final classId = await txn.insert('wiki_classes', {
      'name': data.name,
      'hd': data.hd,
      'proficiency': data.proficiency,
      'spellAbility': data.spellAbility,
      'numSkills': data.numSkills,
      'armor': data.armor,
      'weapons': data.weapons,
      'tools': data.tools,
      'wealth': data.wealth,
      'creator': data.creatorJson,
    });
    for (final autolevel in data.autolevels) {
      final autolevelId = await txn.insert('wiki_class_autolevels', {
        'classId': classId,
        'level': autolevel.level,
      });
      for (final feature in autolevel.features ?? const <FeatureData>[]) {
        await txn.insert('wiki_class_features', {
          'autolevelId': autolevelId,
          'name': feature.name,
          'description': feature.description,
          'type': feature.type,
        });
      }
      if (autolevel.slots != null) {
        final slots = autolevel.slots!.slots;
        await txn.insert('wiki_class_slots', {
          'autolevelId': autolevelId,
          for (var i = 0; i < 10; i++)
            'slot${i + 1}': i < slots.length ? slots[i] : null,
        });
      }
    }
    return classId;
  }

  Future<int> _insertRaceRowWithTxn(Transaction txn, RaceData data) async {
    final raceId = await txn.insert('wiki_races', {
      'name': data.name,
      'size': data.size,
      'speed': data.speed,
      'ability': data.ability,
      'proficiency': data.proficiency,
      'spellAbility': data.spellAbility,
      'creator': data.creatorJson,
    });
    for (final trait in data.traits) {
      await txn.insert('wiki_race_traits', {
        'raceId': raceId,
        'name': trait.name,
        'description': trait.description,
      });
    }
    return raceId;
  }

  Future<int> _insertBackgroundRowWithTxn(
    Transaction txn,
    BackgroundData data,
  ) async {
    final backgroundId = await txn.insert('wiki_backgrounds', {
      'name': data.name,
      'proficiency': data.proficiency,
      'creator': data.creatorJson,
    });
    for (final trait in data.traits) {
      await txn.insert('wiki_background_traits', {
        'backgroundId': backgroundId,
        'name': trait.name,
        'description': trait.description,
      });
    }
    return backgroundId;
  }

  Future<int> _insertFeatRowWithTxn(Transaction txn, FeatData data) async {
    return txn.insert('wiki_feats', {
      'name': data.name,
      'prerequisite': data.prerequisite,
      'text': data.text,
      'modifier': data.modifier,
      'modifiers': data.modifiers.isEmpty
          ? null
          : jsonEncode(data.modifiers.map((m) => m.toJson()).toList()),
      'proficiency': data.proficiency,
      'creator': data.creatorJson,
    });
  }

  Future<int> _insertSpellRowWithTxn(Transaction txn, SpellData data) async {
    final spellId = await txn.insert('wiki_spells', {
      'name': data.name,
      'level': data.level,
      'school': data.school,
      'ritual': data.ritual,
      'time': data.time,
      'range': data.range,
      'components': data.components,
      'duration': data.duration,
      'text': data.text,
      'rolls': data.rolls.isEmpty ? null : jsonEncode(data.rolls),
      'automation': _nonEmptyAutomation(data.automation),
    });
    for (final className in data.classes) {
      await txn.insert('wiki_spell_classes', {
        'spellId': spellId,
        'className': className,
      });
    }
    return spellId;
  }

  Future<int> _insertCreatureRowWithTxn(Transaction txn, Creature data) async {
    final creatureId = await txn.insert('wiki_creatures', {
      'name': data.name,
      'size': data.size,
      'type': data.type,
      'alignment': data.alignment,
      'ac': data.ac,
      'maxHP': data.maxHP,
      'speed': data.speed,
      'str': data.str,
      'dex': data.dex,
      'con': data.con,
      'int': data.intScore,
      'wis': data.wis,
      'cha': data.cha,
      'saves': data.saves,
      'skills': data.skills,
      'resistances': data.resistances,
      'vulnerabilities': data.vulnerabilities,
      'immunities': data.immunities,
      'conditionImmunities': data.conditionImmunities,
      'senses': data.senses,
      'passivePerception': data.passivePerception,
      'languages': data.languages,
      'cr': data.cr,
      'acText': data.acText,
      'hpText': data.hpText,
      'spells': data.spells,
      'slots': data.slots,
      'environment': data.environment,
    });
    for (final trait in data.traits) {
      await txn.insert('wiki_creature_traits', {
        'creatureId': creatureId,
        'name': trait.name,
        'description': trait.description,
      });
    }
    for (final action in data.actions) {
      await txn.insert('wiki_creature_actions', {
        'creatureId': creatureId,
        'name': action.name,
        'description': action.description,
        'attack': action.attack,
      });
    }
    for (final legendary in data.legendaryActions) {
      await txn.insert('wiki_creature_legendary', {
        'creatureId': creatureId,
        'name': legendary.name,
        'description': legendary.description,
      });
    }
    return creatureId;
  }

  Future<int> _insertItemRowWithTxn(Transaction txn, ItemData data) async {
    return txn.insert('wiki_items', {
      'name': data.name,
      'type': data.type,
      'weight': data.weight,
      'value': data.value,
      'text': data.text,
      'magic': data.magic,
      'detail': data.detail,
      'dmg1': data.dmg1,
      'dmg2': data.dmg2,
      'dmgType': data.dmgType,
      'property': data.property,
      'range': data.range,
      'ac': data.ac,
      'strength': data.strength,
      'stealth': data.stealth,
      'automation': _nonEmptyAutomation(data.automation),
    });
  }

  String? _nonEmptyAutomation(String raw) {
    final normalized = normalizeRollAutomationJson(raw);
    return normalized.isEmpty ? null : normalized;
  }

  Future<int> _insertEntryWithTxn(
    Transaction txn,
    String category,
    dynamic entry, {
    WikiEntryMeta? meta,
    int? importIdOverride,
  }) async {
    late int id;
    late String name;
    if (category == 'classes') {
      final data = entry as ClassData;
      id = await _insertClassRowWithTxn(txn, data);
      name = data.name;
    } else if (category == 'races') {
      final data = entry as RaceData;
      id = await _insertRaceRowWithTxn(txn, data);
      name = data.name;
    } else if (category == 'backgrounds') {
      final data = entry as BackgroundData;
      id = await _insertBackgroundRowWithTxn(txn, data);
      name = data.name;
    } else if (category == 'feats') {
      final data = entry as FeatData;
      id = await _insertFeatRowWithTxn(txn, data);
      name = data.name;
    } else if (category == 'spells') {
      final data = entry as SpellData;
      id = await _insertSpellRowWithTxn(txn, data);
      name = data.name;
    } else if (category == 'creatures') {
      final data = entry as Creature;
      id = await _insertCreatureRowWithTxn(txn, data);
      name = data.name;
    } else if (category == 'items') {
      final data = entry as ItemData;
      id = await _insertItemRowWithTxn(txn, data);
      name = data.name;
    } else {
      throw ArgumentError('Unknown wiki category: $category');
    }
    final effectiveMeta = meta ?? WikiEntryMeta.user();
    final withIdentity = effectiveMeta.identityKey != null
        ? effectiveMeta
        : (effectiveMeta.isImported
              ? effectiveMeta.copyWith(
                  identityKey: wikiIdentityKey(
                    category,
                    name,
                    effectiveMeta.sourceKey,
                  ),
                )
              : effectiveMeta);
    await _writeMeta(
      txn,
      category: category,
      entryId: id,
      name: name,
      meta: withIdentity,
      importIdOverride: importIdOverride,
    );
    return id;
  }

  Future<void> _deleteEntryByIdWithTxn(
    Transaction txn,
    String category,
    int id,
  ) async {
    if (category == 'classes') {
      final autolevels = await txn.query(
        'wiki_class_autolevels',
        columns: ['id'],
        where: 'classId = ?',
        whereArgs: [id],
      );
      for (final row in autolevels) {
        final autolevelId = row['id'] as int;
        await txn.delete(
          'wiki_class_features',
          where: 'autolevelId = ?',
          whereArgs: [autolevelId],
        );
        await txn.delete(
          'wiki_class_slots',
          where: 'autolevelId = ?',
          whereArgs: [autolevelId],
        );
      }
      await txn.delete(
        'wiki_class_autolevels',
        where: 'classId = ?',
        whereArgs: [id],
      );
      await txn.delete('wiki_classes', where: 'id = ?', whereArgs: [id]);
    } else if (category == 'races') {
      await txn.delete(
        'wiki_race_traits',
        where: 'raceId = ?',
        whereArgs: [id],
      );
      await txn.delete('wiki_races', where: 'id = ?', whereArgs: [id]);
    } else if (category == 'backgrounds') {
      await txn.delete(
        'wiki_background_traits',
        where: 'backgroundId = ?',
        whereArgs: [id],
      );
      await txn.delete('wiki_backgrounds', where: 'id = ?', whereArgs: [id]);
    } else if (category == 'feats') {
      await txn.delete('wiki_feats', where: 'id = ?', whereArgs: [id]);
    } else if (category == 'spells') {
      await txn.delete(
        'wiki_spell_classes',
        where: 'spellId = ?',
        whereArgs: [id],
      );
      await txn.delete('wiki_spells', where: 'id = ?', whereArgs: [id]);
    } else if (category == 'creatures') {
      await txn.delete(
        'wiki_creature_traits',
        where: 'creatureId = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'wiki_creature_actions',
        where: 'creatureId = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'wiki_creature_legendary',
        where: 'creatureId = ?',
        whereArgs: [id],
      );
      await txn.delete('wiki_creatures', where: 'id = ?', whereArgs: [id]);
    } else if (category == 'items') {
      await txn.delete('wiki_items', where: 'id = ?', whereArgs: [id]);
    }
    await txn.delete(
      'wiki_entry_meta',
      where: 'category = ? AND entryId = ?',
      whereArgs: [category, id],
    );
  }

  Future<void> _clearAllDataWithTxn(Transaction txn) async {
    for (final table in const [
      'wiki_class_features',
      'wiki_class_slots',
      'wiki_class_autolevels',
      'wiki_race_traits',
      'wiki_background_traits',
      'wiki_spell_classes',
      'wiki_creature_traits',
      'wiki_creature_actions',
      'wiki_creature_legendary',
      'wiki_classes',
      'wiki_races',
      'wiki_backgrounds',
      'wiki_feats',
      'wiki_spells',
      'wiki_creatures',
      'wiki_items',
      'wiki_entry_meta',
    ]) {
      await txn.delete(table);
    }
  }

  Future<T> _withLockRetry<T>(Future<T> Function() action) async {
    const maxAttempts = 5;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await action();
      } catch (error) {
        final msg = error.toString();
        if (msg.contains('database is locked') && attempt < maxAttempts) {
          await Future.delayed(Duration(milliseconds: 200 * attempt));
          continue;
        }
        rethrow;
      }
    }
    throw StateError('Database retry attempts exhausted');
  }

  // -------------------------------------------------------------------------
  // Import / replace
  // -------------------------------------------------------------------------

  Future<WikiImportResult> applyImportPlan(
    WikiImportPlan plan, {
    required bool replaceAll,
    String? fileName,
    String? mode,
  }) async {
    String backupPath = '';
    if (replaceAll) {
      backupPath = await createBackup(reason: 'replaceAll');
    }
    final db = await database;
    final counts = plan.countsFor(replaceAll: replaceAll);
    final importId = await _withLockRetry(() async {
      return db.transaction<int>((txn) async {
        final logId = await txn.insert('wiki_imports', {
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'mode': mode ?? (replaceAll ? 'replace' : 'merge'),
          'fileName': fileName ?? '',
          'counts': jsonEncode(counts.toJson()),
          'warnings': jsonEncode(plan.warnings),
        });
        if (replaceAll) {
          await _clearAllDataWithTxn(txn);
          for (final item in plan.items) {
            if (item.status == WikiImportStatus.skipped) continue;
            final meta = wikiEntryMetaOrDefault(item.entry).copyWith(
              origin: 'imported',
              modified: false,
              importId: logId,
              identityKey: item.identityKey,
            );
            await _insertEntryWithTxn(
              txn,
              item.category,
              item.entry,
              meta: meta,
              importIdOverride: logId,
            );
          }
          return logId;
        }
        for (final item in plan.items) {
          if (item.status == WikiImportStatus.add) {
            final meta = wikiEntryMetaOrDefault(item.entry).copyWith(
              origin: 'imported',
              modified: false,
              importId: logId,
              identityKey: item.identityKey,
            );
            await _insertEntryWithTxn(
              txn,
              item.category,
              item.entry,
              meta: meta,
              importIdOverride: logId,
            );
          } else if (item.status == WikiImportStatus.update) {
            int? existingId = item.existingId;
            if (existingId == null) {
              final rows = await txn.query(
                'wiki_entry_meta',
                columns: ['entryId'],
                where: 'category = ? AND identityKey = ? AND origin = ? AND modified = 0',
                whereArgs: [item.category, item.identityKey, 'imported'],
                limit: 1,
              );
              if (rows.isNotEmpty) {
                existingId = (rows.first['entryId'] as num?)?.toInt();
              }
            }
            if (existingId != null) {
              await _deleteEntryByIdWithTxn(txn, item.category, existingId);
            }
            final meta = wikiEntryMetaOrDefault(item.entry).copyWith(
              origin: 'imported',
              modified: false,
              importId: logId,
              identityKey: item.identityKey,
            );
            await _insertEntryWithTxn(
              txn,
              item.category,
              item.entry,
              meta: meta,
              importIdOverride: logId,
            );
          }
        }
        return logId;
      });
    });
    return WikiImportResult(
      counts: counts,
      importId: importId,
      backupPath: backupPath.isEmpty ? null : backupPath,
      warnings: plan.warnings,
    );
  }

  /// Legacy replace-all bulk import (used by auto-migration/importXmlData).
  Future<void> bulkImport({
    required List<ClassData> classes,
    required List<RaceData> races,
    required List<BackgroundData> backgrounds,
    required List<FeatData> feats,
    required List<SpellData> spells,
    required List<Creature> creatures,
    required List<ItemData> items,
  }) async {
    final incoming = <String, List<dynamic>>{
      'classes': classes,
      'races': races,
      'backgrounds': backgrounds,
      'feats': feats,
      'spells': spells,
      'creatures': creatures,
      'items': items,
    };
    final plan = buildWikiImportPlan(
      incoming: incoming,
      existing: emptyWikiEntryMap(),
      parseWarnings: const [],
    );
    await applyImportPlan(plan, replaceAll: true, fileName: 'legacy-import');
  }

  // -------------------------------------------------------------------------
  // Typed insert helpers (user-created entries)
  // -------------------------------------------------------------------------

  Future<int> insertClass(ClassData classData) async {
    final db = await database;
    return db.transaction((txn) async {
      final id = await _insertEntryWithTxn(
        txn,
        'classes',
        classData,
        meta: classData.meta,
      );
      return id;
    });
  }

  Future<int> insertRace(RaceData raceData) async {
    final db = await database;
    return db.transaction(
      (txn) => _insertEntryWithTxn(txn, 'races', raceData, meta: raceData.meta),
    );
  }

  Future<int> insertBackground(BackgroundData backgroundData) async {
    final db = await database;
    return db.transaction(
      (txn) => _insertEntryWithTxn(
        txn,
        'backgrounds',
        backgroundData,
        meta: backgroundData.meta,
      ),
    );
  }

  Future<int> insertFeat(FeatData featData) async {
    final db = await database;
    return db.transaction(
      (txn) => _insertEntryWithTxn(txn, 'feats', featData, meta: featData.meta),
    );
  }

  Future<int> insertSpell(SpellData spellData) async {
    final db = await database;
    return db.transaction(
      (txn) =>
          _insertEntryWithTxn(txn, 'spells', spellData, meta: spellData.meta),
    );
  }

  Future<int> insertCreature(Creature creature) async {
    final db = await database;
    return db.transaction(
      (txn) =>
          _insertEntryWithTxn(txn, 'creatures', creature, meta: creature.meta),
    );
  }

  Future<int> insertItem(ItemData itemData) async {
    final db = await database;
    return db.transaction(
      (txn) => _insertEntryWithTxn(txn, 'items', itemData, meta: itemData.meta),
    );
  }

  // -------------------------------------------------------------------------
  // Read helpers
  // -------------------------------------------------------------------------

  Future<List<ClassData>> getAllClasses() async {
    final db = await database;
    final classMaps = await db.query('wiki_classes', orderBy: 'name ASC');
    if (classMaps.isEmpty) return [];
    final ids = classMaps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'classes', ids);
    final placeholders = List.filled(ids.length, '?').join(',');
    final autolevelsMaps = await db.query(
      'wiki_class_autolevels',
      where: 'classId IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'CAST(level AS INTEGER) ASC',
    );
    final autolevelIds = autolevelsMaps.map((m) => m['id'] as int).toList();
    final featureMaps = autolevelIds.isEmpty
        ? <Map<String, Object?>>[]
        : await db.query(
            'wiki_class_features',
            where:
                'autolevelId IN (${List.filled(autolevelIds.length, '?').join(',')})',
            whereArgs: autolevelIds,
            orderBy: 'id ASC',
          );
    final slotMaps = autolevelIds.isEmpty
        ? <Map<String, Object?>>[]
        : await db.query(
            'wiki_class_slots',
            where:
                'autolevelId IN (${List.filled(autolevelIds.length, '?').join(',')})',
            whereArgs: autolevelIds,
          );
    final autolevelsByClass = <int, List<Map<String, Object?>>>{};
    for (final row in autolevelsMaps) {
      autolevelsByClass.putIfAbsent(row['classId'] as int, () => []).add(row);
    }
    final featuresByAutolevel = <int, List<Map<String, Object?>>>{};
    for (final row in featureMaps) {
      featuresByAutolevel
          .putIfAbsent(row['autolevelId'] as int, () => [])
          .add(row);
    }
    final slotsByAutolevel = <int, Map<String, Object?>>{};
    for (final row in slotMaps) {
      slotsByAutolevel[row['autolevelId'] as int] = row;
    }
    final result = <ClassData>[];
    for (final classMap in classMaps) {
      final classId = classMap['id'] as int;
      final autolevels = <Autolevel>[];
      for (final autolevelMap in autolevelsByClass[classId] ?? const []) {
        final autolevelId = autolevelMap['id'] as int;
        final featureRows = featuresByAutolevel[autolevelId] ?? const [];
        final features = featureRows
            .map(
              (row) => FeatureData(
                name: row['name'] as String? ?? '',
                description: row['description'] as String? ?? '',
                type: row['type'] as String?,
              ),
            )
            .toList();
        Slots? slots;
        final slotMap = slotsByAutolevel[autolevelId];
        if (slotMap != null) {
          final values = <int>[];
          for (var i = 1; i <= 10; i++) {
            final value = slotMap['slot$i'];
            if (value is num) values.add(value.toInt());
          }
          if (values.isNotEmpty) slots = Slots(slots: values);
        }
        autolevels.add(
          Autolevel(
            level: autolevelMap['level'] as String? ?? '1',
            features: features.isEmpty ? null : features,
            slots: slots,
          ),
        );
      }
      result.add(
        ClassData(
          name: classMap['name'] as String,
          hd: classMap['hd'] as String? ?? '',
          proficiency: classMap['proficiency'] as String? ?? '',
          spellAbility: classMap['spellAbility'] as String? ?? '',
          numSkills: classMap['numSkills'] as String? ?? '',
          armor: classMap['armor'] as String? ?? '',
          weapons: classMap['weapons'] as String? ?? '',
          tools: classMap['tools'] as String? ?? '',
          wealth: classMap['wealth'] as String? ?? '',
          creatorJson: classMap['creator'] as String?,
          autolevels: autolevels,
          id: classId,
          meta: metaById[classId] ?? WikiEntryMeta.legacy(),
        ),
      );
    }
    return result;
  }

  Future<List<RaceData>> getAllRaces() async {
    final db = await database;
    final raceMaps = await db.query('wiki_races', orderBy: 'name ASC');
    if (raceMaps.isEmpty) return [];
    final ids = raceMaps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'races', ids);
    final traitMaps = await db.query(
      'wiki_race_traits',
      where: 'raceId IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final traitsByRace = <int, List<Map<String, Object?>>>{};
    for (final row in traitMaps) {
      traitsByRace.putIfAbsent(row['raceId'] as int, () => []).add(row);
    }
    return raceMaps.map((raceMap) {
      final raceId = raceMap['id'] as int;
      final traits = (traitsByRace[raceId] ?? const [])
          .map(
            (row) => FeatureData(
              name: row['name'] as String? ?? '',
              description: row['description'] as String? ?? '',
            ),
          )
          .toList();
      return RaceData(
        name: raceMap['name'] as String,
        size: raceMap['size'] as String? ?? '',
        speed: (raceMap['speed'] as num?)?.toInt() ?? 0,
        ability: raceMap['ability'] as String? ?? '',
        proficiency: raceMap['proficiency'] as String? ?? '',
        spellAbility: raceMap['spellAbility'] as String? ?? '',
        creatorJson: raceMap['creator'] as String?,
        traits: traits,
        id: raceId,
        meta: metaById[raceId] ?? WikiEntryMeta.legacy(),
      );
    }).toList();
  }

  Future<List<BackgroundData>> getAllBackgrounds() async {
    final db = await database;
    final backgroundMaps = await db.query(
      'wiki_backgrounds',
      orderBy: 'name ASC',
    );
    if (backgroundMaps.isEmpty) return [];
    final ids = backgroundMaps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'backgrounds', ids);
    final traitMaps = await db.query(
      'wiki_background_traits',
      where: 'backgroundId IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final traitsByBackground = <int, List<Map<String, Object?>>>{};
    for (final row in traitMaps) {
      traitsByBackground
          .putIfAbsent(row['backgroundId'] as int, () => [])
          .add(row);
    }
    return backgroundMaps.map((backgroundMap) {
      final id = backgroundMap['id'] as int;
      final traits = (traitsByBackground[id] ?? const [])
          .map(
            (row) => FeatureData(
              name: row['name'] as String? ?? '',
              description: row['description'] as String? ?? '',
            ),
          )
          .toList();
      return BackgroundData(
        name: backgroundMap['name'] as String,
        proficiency: backgroundMap['proficiency'] as String? ?? '',
        creatorJson: backgroundMap['creator'] as String?,
        traits: traits,
        id: id,
        meta: metaById[id] ?? WikiEntryMeta.legacy(),
      );
    }).toList();
  }

  Future<List<FeatData>> getAllFeats() async {
    final db = await database;
    final featMaps = await db.query('wiki_feats', orderBy: 'name ASC');
    if (featMaps.isEmpty) return [];
    final ids = featMaps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'feats', ids);
    return featMaps.map((row) {
      final id = row['id'] as int;
      final modifiers = <FeatModifier>[];
      final rawModifiers = row['modifiers'] as String?;
      if (rawModifiers != null && rawModifiers.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(rawModifiers);
          if (decoded is List) {
            modifiers.addAll(decoded.map(FeatModifier.fromJson));
          }
        } catch (_) {}
      }
      return FeatData(
        name: row['name'] as String,
        prerequisite: row['prerequisite'] as String?,
        text: row['text'] as String? ?? '',
        modifier: row['modifier'] as String?,
        proficiency: row['proficiency'] as String? ?? '',
        modifiers: modifiers,
        creatorJson: row['creator'] as String?,
        id: id,
        meta: metaById[id] ?? WikiEntryMeta.legacy(),
      );
    }).toList();
  }

  Future<List<SpellData>> getAllSpells() async {
    final db = await database;
    final spellMaps = await db.query('wiki_spells', orderBy: 'name ASC');
    if (spellMaps.isEmpty) return [];
    final ids = spellMaps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'spells', ids);
    final classMaps = await db.query(
      'wiki_spell_classes',
      where: 'spellId IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final classesBySpell = <int, List<String>>{};
    for (final row in classMaps) {
      classesBySpell
          .putIfAbsent(row['spellId'] as int, () => [])
          .add(row['className'] as String? ?? '');
    }
    return spellMaps.map((row) {
      final id = row['id'] as int;
      final rolls = <String>[];
      final rawRolls = row['rolls'] as String?;
      if (rawRolls != null && rawRolls.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(rawRolls);
          if (decoded is List) {
            rolls.addAll(decoded.map((value) => value.toString()));
          }
        } catch (_) {}
      }
      return SpellData(
        name: row['name'] as String,
        classes: classesBySpell[id] ?? const [],
        level: row['level'] as String? ?? '',
        school: row['school'] as String? ?? '',
        ritual: row['ritual'] as String? ?? '',
        time: row['time'] as String? ?? '',
        range: row['range'] as String? ?? '',
        components: row['components'] as String? ?? '',
        duration: row['duration'] as String? ?? '',
        text: row['text'] as String? ?? '',
        rolls: rolls,
        automation: normalizeRollAutomationJson(row['automation']),
        id: id,
        meta: metaById[id] ?? WikiEntryMeta.legacy(),
      );
    }).toList();
  }

  Future<List<Creature>> getAllCreatures() async {
    final db = await database;
    final creatureMaps = await db.query('wiki_creatures', orderBy: 'name ASC');
    if (creatureMaps.isEmpty) return [];
    final ids = creatureMaps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'creatures', ids);
    final placeholders = List.filled(ids.length, '?').join(',');
    final traitMaps = await db.query(
      'wiki_creature_traits',
      where: 'creatureId IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final actionMaps = await db.query(
      'wiki_creature_actions',
      where: 'creatureId IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final legendaryMaps = await db.query(
      'wiki_creature_legendary',
      where: 'creatureId IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'id ASC',
    );
    final traitsByCreature = <int, List<Map<String, Object?>>>{};
    for (final row in traitMaps) {
      traitsByCreature.putIfAbsent(row['creatureId'] as int, () => []).add(row);
    }
    final actionsByCreature = <int, List<Map<String, Object?>>>{};
    for (final row in actionMaps) {
      actionsByCreature
          .putIfAbsent(row['creatureId'] as int, () => [])
          .add(row);
    }
    final legendaryByCreature = <int, List<Map<String, Object?>>>{};
    for (final row in legendaryMaps) {
      legendaryByCreature
          .putIfAbsent(row['creatureId'] as int, () => [])
          .add(row);
    }
    return creatureMaps.map((row) {
      final id = row['id'] as int;
      final maxHP = (row['maxHP'] as num?)?.toInt() ?? 0;
      return Creature(
        id: id,
        meta: metaById[id] ?? WikiEntryMeta.legacy(),
        name: row['name'] as String,
        size: row['size'] as String? ?? '',
        type: row['type'] as String? ?? '',
        alignment: row['alignment'] as String? ?? '',
        ac: (row['ac'] as num?)?.toInt() ?? 0,
        maxHP: maxHP,
        currentHP: maxHP,
        speed: row['speed'] as String? ?? '',
        str: (row['str'] as num?)?.toInt() ?? 0,
        dex: (row['dex'] as num?)?.toInt() ?? 0,
        con: (row['con'] as num?)?.toInt() ?? 0,
        intScore: (row['int'] as num?)?.toInt() ?? 0,
        wis: (row['wis'] as num?)?.toInt() ?? 0,
        cha: (row['cha'] as num?)?.toInt() ?? 0,
        saves: row['saves'] as String? ?? '',
        skills: row['skills'] as String? ?? '',
        resistances: row['resistances'] as String? ?? '',
        vulnerabilities: row['vulnerabilities'] as String? ?? '',
        immunities: row['immunities'] as String? ?? '',
        conditionImmunities: row['conditionImmunities'] as String? ?? '',
        senses: row['senses'] as String? ?? '',
        passivePerception: (row['passivePerception'] as num?)?.toInt() ?? 0,
        languages: row['languages'] as String? ?? '',
        cr: row['cr'] as String? ?? '',
        acText: row['acText'] as String? ?? '',
        hpText: row['hpText'] as String? ?? '',
        spells: row['spells'] as String? ?? '',
        slots: row['slots'] as String? ?? '',
        environment: row['environment'] as String? ?? '',
        traits: (traitsByCreature[id] ?? const [])
            .map(
              (t) => Trait(
                name: t['name'] as String? ?? '',
                description: t['description'] as String? ?? '',
              ),
            )
            .toList(),
        actions: (actionsByCreature[id] ?? const [])
            .map(
              (a) => CAction(
                name: a['name'] as String? ?? '',
                description: a['description'] as String? ?? '',
                attack: a['attack'] as String?,
              ),
            )
            .toList(),
        legendaryActions: (legendaryByCreature[id] ?? const [])
            .map(
              (l) => Legendary(
                name: l['name'] as String? ?? '',
                description: l['description'] as String? ?? '',
              ),
            )
            .toList(),
      );
    }).toList();
  }

  Future<List<ItemData>> getAllItems() async {
    final db = await database;
    final maps = await db.query('wiki_items', orderBy: 'name ASC');
    if (maps.isEmpty) return [];
    final ids = maps.map((m) => m['id'] as int).toList();
    final metaById = await _loadMetaForIds(db, 'items', ids);
    return maps.map((row) {
      final id = row['id'] as int;
      return ItemData(
        name: row['name'] as String,
        type: row['type'] as String? ?? '',
        weight: row['weight'] as String? ?? '0',
        value: row['value'] as String? ?? '0',
        text: row['text'] as String? ?? '',
        magic: row['magic'] as String? ?? '',
        detail: row['detail'] as String? ?? '',
        dmg1: row['dmg1'] as String? ?? '',
        dmg2: row['dmg2'] as String? ?? '',
        dmgType: row['dmgType'] as String? ?? '',
        property: row['property'] as String? ?? '',
        range: row['range'] as String? ?? '',
        ac: row['ac'] as String? ?? '',
        strength: row['strength'] as String? ?? '',
        stealth: row['stealth'] as String? ?? '',
        automation: normalizeRollAutomationJson(row['automation']),
        id: id,
        meta: metaById[id] ?? WikiEntryMeta.legacy(),
      );
    }).toList();
  }

  // -------------------------------------------------------------------------
  // Delete / update by id (duplicate-safe)
  // -------------------------------------------------------------------------

  static const Map<String, String> _categoryTables = {
    'classes': 'wiki_classes',
    'races': 'wiki_races',
    'backgrounds': 'wiki_backgrounds',
    'feats': 'wiki_feats',
    'spells': 'wiki_spells',
    'creatures': 'wiki_creatures',
    'items': 'wiki_items',
  };

  Future<void> deleteEntryById(String category, int id) async {
    final db = await database;
    await db.transaction((txn) => _deleteEntryByIdWithTxn(txn, category, id));
  }

  Future<int> updateEntryById(String category, int id, dynamic newData) async {
    final db = await database;
    return db.transaction((txn) async {
      final oldMeta = await _metaForEntryId(txn, category, id);
      final oldTable = _categoryTables[category];
      if (oldTable == null) {
        throw ArgumentError('Unknown wiki category: $category');
      }
      await _deleteEntryByIdWithTxn(txn, category, id);
      final baseMeta = oldMeta ?? WikiEntryMeta.legacy();
      final newName = wikiSafeEntryName(newData);
      final updatedMeta = baseMeta.copyWith(
        origin: baseMeta.isUser ? 'user' : baseMeta.origin,
        modified: true,
        identityKey: wikiIdentityKey(category, newName, baseMeta.sourceKey),
      );
      return _insertEntryWithTxn(
        txn,
        category,
        newData,
        meta: updatedMeta,
        importIdOverride: updatedMeta.importId,
      );
    });
  }

  Future<void> deleteEntryByName(String category, String name) async {
    final db = await database;
    final table = _categoryTables[category];
    if (table == null) return;
    final rows = await db.query(
      table,
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [name],
    );
    for (final row in rows) {
      final id = (row['id'] as num?)?.toInt();
      if (id != null) await deleteEntryById(category, id);
    }
  }

  Future<void> updateEntryByName(
    String category,
    String oldName,
    dynamic newData,
  ) async {
    final db = await database;
    final table = _categoryTables[category];
    if (table == null) return;
    final rows = await db.query(
      table,
      columns: ['id'],
      where: 'name = ?',
      whereArgs: [oldName],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isEmpty) return;
    final id = (rows.first['id'] as num?)?.toInt();
    if (id != null) await updateEntryById(category, id, newData);
  }

  // Compatibility typed wrappers used by older call sites.
  Future<void> deleteClass(String name) => deleteEntryByName('classes', name);
  Future<void> updateClass(String oldName, ClassData newData) =>
      updateEntryByName('classes', oldName, newData);
  Future<void> deleteRace(String name) => deleteEntryByName('races', name);
  Future<void> updateRace(String oldName, RaceData newData) =>
      updateEntryByName('races', oldName, newData);
  Future<void> deleteBackground(String name) =>
      deleteEntryByName('backgrounds', name);
  Future<void> updateBackground(String oldName, BackgroundData newData) =>
      updateEntryByName('backgrounds', oldName, newData);
  Future<void> deleteFeat(String name) => deleteEntryByName('feats', name);
  Future<void> updateFeat(String oldName, FeatData newData) =>
      updateEntryByName('feats', oldName, newData);
  Future<void> deleteSpell(String name) => deleteEntryByName('spells', name);
  Future<void> updateSpell(String oldName, SpellData newData) =>
      updateEntryByName('spells', oldName, newData);
  Future<void> deleteCreature(String name) =>
      deleteEntryByName('creatures', name);
  Future<void> updateCreature(String oldName, Creature newData) =>
      updateEntryByName('creatures', oldName, newData);
  Future<void> deleteItem(String itemName) =>
      deleteEntryByName('items', itemName);
  Future<void> updateItem(String oldName, ItemData newData) =>
      updateEntryByName('items', oldName, newData);

  Future<void> close() async {
    final db = await database;
    await db.close();
    _db = null;
  }

  Future<void> deleteDatabaseFiles() async {
    try {
      if (_db != null) {
        await _db!.close();
        _db = null;
      }
    } catch (_) {}
    try {
      final path = await _getPath();
      for (final file in [File(path), File('$path-shm'), File('$path-wal')]) {
        if (await file.exists()) await file.delete();
      }
    } catch (_) {}
  }
}
