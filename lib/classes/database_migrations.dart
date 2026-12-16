import 'dart:io';

import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/database_schema.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Schema and data migrations that must run independently of the displayed
/// application version.
class DatabaseMigrations {
  const DatabaseMigrations._();

  static const String legacyInfoNotesMigration = 'legacy_info_notes_v1';

  static Future<void> run(Database db, {required String dbPath}) async {
    await ensureSchema(db);
    await _runDataMigrations(db, dbPath);
  }

  static Future<void> ensureSchema(Database db) async {
    final columns = DatabaseSchema.getAllColumns();

    for (final tableName in columns.keys) {
      final exists = await _tableExists(db, tableName);
      if (!exists) {
        final createQuery = DatabaseSchema.createTable(tableName);
        if (createQuery.isNotEmpty) {
          await db.execute(createQuery);
          if (kDebugMode) {
            print('Created missing table: $tableName');
          }
        }
      }
    }

    for (final entry in columns.entries) {
      final table = entry.key;
      final existingColumns =
          await db.rawQuery('PRAGMA table_info($table)');
      final existingNames =
          existingColumns.map((col) => col['name'] as String).toSet();

      for (final column in entry.value) {
        final columnName = column['name']!;
        if (existingNames.contains(columnName)) continue;
        final columnType = column['type']!;
        await db.execute('ALTER TABLE $table ADD COLUMN $columnName $columnType');
        if (kDebugMode) {
          print('Added missing column $columnName ($columnType) to table $table');
        }
      }
    }

    for (final indexSql in DatabaseSchema.indexes) {
      try {
        await db.execute(indexSql);
      } catch (e) {
        if (kDebugMode) {
          print('Could not ensure index: $e');
        }
      }
    }
  }

  static Future<bool> _tableExists(Database db, String tableName) async {
    final result = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [tableName],
    );
    return result.isNotEmpty;
  }

  static Future<void> _runDataMigrations(
    Database db,
    String dbPath,
  ) async {
    final applied = await db.query(
      'migrations',
      where: 'name = ?',
      whereArgs: [legacyInfoNotesMigration],
    );
    if (applied.isNotEmpty) return;

    List<Map<String, dynamic>> legacyRows = [];
    if (await _tableExists(db, 'info')) {
      final infoColumns = await db.rawQuery('PRAGMA table_info(info)');
      final hasNotesColumn =
          infoColumns.any((col) => col['name'] == 'notes');
      if (hasNotesColumn) {
        legacyRows = await db.rawQuery(
          "SELECT charId, notes FROM info WHERE notes IS NOT NULL AND TRIM(notes) != ''",
        );
      }
    }

    if (legacyRows.isNotEmpty) {
      await _createBackup(db, dbPath);
    }

    await db.transaction((txn) async {
      final alreadyApplied = await txn.query(
        'migrations',
        where: 'name = ?',
        whereArgs: [legacyInfoNotesMigration],
      );
      if (alreadyApplied.isNotEmpty) return;

      final now = DateTime.now().toUtc().toIso8601String();
      for (final row in legacyRows) {
        final charId = row['charId'];
        final content = row['notes']?.toString() ?? '';
        if (charId == null || content.trim().isEmpty) continue;
        await txn.insert('notes', {
          'charId': charId,
          'title': 'Previous Notes',
          'content': content,
          'category': NoteCategories.general,
          'pinned': 0,
          'createdAt': now,
          'updatedAt': now,
        });
      }

      await txn.insert('migrations', {
        'name': legacyInfoNotesMigration,
        'appliedAt': now,
      });
    });
  }

  static Future<void> _createBackup(Database db, String dbPath) async {
    if (dbPath.isEmpty) return;
    final dbFile = File(dbPath);
    if (!await dbFile.exists()) return;

    try {
      await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
    } catch (_) {
      // Not in WAL mode or unsupported; the main database file is still valid.
    }

    final timestamp = DateTime.now().toUtc().toIso8601String().replaceAll(
          RegExp(r'[^0-9A-Za-z]+'),
          '-',
        );
    final backupFile = File('$dbPath.pre_notes_migration_$timestamp.bak');
    await dbFile.copy(backupFile.path);

    final stat = await backupFile.stat();
    if (stat.size <= 0) {
      throw StateError('Could not create database backup before migration.');
    }

    final walFile = File('$dbPath-wal');
    if (await walFile.exists()) {
      try {
        await walFile.copy('${backupFile.path}-wal');
      } catch (_) {
        // Best-effort WAL copy; checkpoint already folded committed data in.
      }
    }

    if (kDebugMode) {
      print('Created pre-notes-migration backup at ${backupFile.path}');
    }
  }
}
