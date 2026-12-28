import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dnd/backup/model/snapshot_manifest.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const int maxBackupArchiveEntries = 20000;
const int maxBackupEntryBytes = 512 * 1024 * 1024;
const int maxBackupTotalUncompressedBytes = 1024 * 1024 * 1024;
const int maxBackupDatabaseDumpBytes = 512 * 1024 * 1024;

class BackupFormatException implements Exception {
  final String message;

  const BackupFormatException(this.message);

  @override
  String toString() => message;
}

class BuiltBackupPackage {
  final Uint8List bytes;
  final String sha256;
  final SnapshotManifest manifest;

  const BuiltBackupPackage({
    required this.bytes,
    required this.sha256,
    required this.manifest,
  });
}

class ParsedBackupPackage {
  final SnapshotManifest manifest;
  final Uint8List charactersDatabaseDump;
  final Uint8List wikiDatabaseDump;
  final Map<String, Uint8List> mediaFiles;
  final String packageSha256;

  const ParsedBackupPackage({
    required this.manifest,
    required this.charactersDatabaseDump,
    required this.wikiDatabaseDump,
    required this.mediaFiles,
    required this.packageSha256,
  });
}

bool looksLikeZipArchive(List<int> bytes) {
  return bytes.length >= 4 &&
      bytes[0] == 0x50 &&
      bytes[1] == 0x4B &&
      (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07) &&
      (bytes[3] == 0x04 || bytes[3] == 0x06 || bytes[3] == 0x08);
}

String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

/// Serialises one SQLite database into a portable logical dump.
///
/// SQLite is asked for a consistent read transaction, so no live database
/// file is copied and WAL/SHM files never enter a backup. Binary values are
/// base64 encoded with their type; table/index/view/trigger SQL is preserved.
class DatabaseDumpCodec {
  static const int formatVersion = 1;

  static Future<Uint8List> dump(String path) async {
    final exists = await File(path).exists();
    if (!exists) {
      return Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'formatVersion': formatVersion,
            'exists': false,
          }),
        ),
      );
    }

    final db = await openDatabase(path);
    try {
      final payload = await db.transaction((txn) async {
        final userVersionRow = await txn.rawQuery('PRAGMA user_version');
        final userVersion =
            (userVersionRow.first.values.first as num?)?.toInt() ?? 0;

        final schemaRows = await txn.rawQuery(
          "SELECT type, name, tbl_name, sql FROM sqlite_master "
          "WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%' "
          "AND name != 'android_metadata'",
        );
        final objects = <Map<String, Object?>>[];
        final tableNames = <String>[];
        for (final row in schemaRows) {
          final type = row['type'] as String? ?? '';
          final name = row['name'] as String? ?? '';
          final sql = row['sql'] as String? ?? '';
          if (name.isEmpty || sql.isEmpty) continue;
          objects.add({'type': type, 'name': name, 'sql': sql});
          if (type == 'table') tableNames.add(name);
        }

        final tables = <String, Map<String, Object?>>{};
        for (final tableName in tableNames) {
          final columns = <String>[];
          final info = await txn.rawQuery(
            'PRAGMA table_info("${_quoteIdentifier(tableName)}")',
          );
          for (final column in info) {
            columns.add(column['name'] as String);
          }
          if (columns.isEmpty) continue;
          final rows = <List<Object?>>[];
          final quotedColumns = columns
              .map((column) => '"${_quoteIdentifier(column)}"')
              .join(', ');
          final queried = await txn.rawQuery(
            'SELECT $quotedColumns FROM "${_quoteIdentifier(tableName)}"',
          );
          for (final row in queried) {
            rows.add([
              for (final column in columns) _encodeValue(row[column]),
            ]);
          }
          tables[tableName] = {
            'columns': columns,
            'rows': rows,
          };
        }

        final sequences = <String, int>{};
        final hasSequence = await _tableExists(txn, 'sqlite_sequence');
        if (hasSequence) {
          final rows = await txn.rawQuery('SELECT name, seq FROM sqlite_sequence');
          for (final row in rows) {
            final name = row['name'];
            final seq = (row['seq'] as num?)?.toInt();
            if (name is String && seq != null) sequences[name] = seq;
          }
        }

        return {
          'formatVersion': formatVersion,
          'exists': true,
          'userVersion': userVersion,
          'objects': objects,
          'tables': tables,
          'sequences': sequences,
        };
      });
      return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
    } finally {
      await db.close();
    }
  }

  /// Materialises a logical dump into a fresh SQLite file. The schema and
  /// `user_version` are retained so the app's normal startup migrations run
  /// when an older snapshot is opened after restore.
  static Future<void> materialize(
    Uint8List dumpBytes,
    String destinationPath,
  ) async {
    if (dumpBytes.length > maxBackupDatabaseDumpBytes) {
      throw const BackupFormatException('Database snapshot is too large.');
    }
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(utf8.decode(dumpBytes, allowMalformed: false));
      payload = Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      throw const BackupFormatException('Database snapshot is not valid JSON.');
    }
    if (payload['formatVersion'] != formatVersion) {
      throw const BackupFormatException(
        'Unsupported database snapshot format.',
      );
    }
    if (payload['exists'] != true) {
      try {
        final file = File(destinationPath);
        if (await file.exists()) await file.delete();
      } catch (_) {}
      return;
    }

    final destination = File(destinationPath);
    if (await destination.exists()) await destination.delete();
    final parent = Directory(p.dirname(destinationPath));
    if (!await parent.exists()) await parent.create(recursive: true);

    final objects = (payload['objects'] as List<dynamic>? ?? const [])
        .map((value) => Map<String, dynamic>.from(value as Map))
        .toList();
    final tables = Map<String, dynamic>.from(payload['tables'] as Map? ?? {});
    final sequences = Map<String, dynamic>.from(
      payload['sequences'] as Map? ?? {},
    );
    final userVersion = (payload['userVersion'] as num?)?.toInt() ?? 0;

    final db = await openDatabase(destinationPath);
    try {
      await db.execute('PRAGMA foreign_keys = OFF');
      await db.transaction((txn) async {
        // Tables first so references between tables can be created safely.
        final ordered = [...objects]
          ..sort((a, b) {
            final rankA = _objectRank(a['type'] as String? ?? '');
            final rankB = _objectRank(b['type'] as String? ?? '');
            return rankA.compareTo(rankB);
          });
        for (final object in ordered) {
          // Android creates its own locale table when opening a database.
          // Older snapshots produced before this filter are still restorable.
          if (object['name'] == 'android_metadata') continue;
          final sql = object['sql'] as String?;
          if (sql == null || sql.isEmpty) continue;
          await txn.execute(sql);
        }
        final insertBatch = txn.batch();
        for (final entry in tables.entries) {
          if (entry.key == 'android_metadata') continue;
          final table = entry.value as Map;
          final columns = (table['columns'] as List<dynamic>)
              .map((value) => value as String)
              .toList();
          if (columns.isEmpty) continue;
          final rows = table['rows'] as List<dynamic>? ?? const [];
          final quotedColumns = columns
              .map((column) => '"${_quoteIdentifier(column)}"')
              .join(', ');
          final placeholders = List.filled(columns.length, '?').join(', ');
          final statement =
              'INSERT INTO "${_quoteIdentifier(entry.key)}" '
              '($quotedColumns) VALUES ($placeholders)';
          for (final rawRow in rows) {
            final row = rawRow as List<dynamic>;
            if (row.length != columns.length) {
              throw const BackupFormatException(
                'Database snapshot row has an unexpected shape.',
              );
            }
            insertBatch.rawInsert(statement, [
              for (final value in row) _decodeValue(value),
            ]);
          }
        }
        await insertBatch.commit(noResult: true);
        if (sequences.isNotEmpty) {
          for (final entry in sequences.entries) {
            final seq = (entry.value as num?)?.toInt();
            if (seq == null) continue;
            await txn.rawUpdate(
              'UPDATE sqlite_sequence SET seq = ? WHERE name = ?',
              [seq, entry.key],
            );
            final changed = await txn.rawQuery(
              'SELECT changes() AS count',
            );
            final count = (changed.first['count'] as num?)?.toInt() ?? 0;
            if (count == 0) {
              await txn.rawInsert(
                'INSERT INTO sqlite_sequence(name, seq) VALUES (?, ?)',
                [entry.key, seq],
              );
            }
          }
        }
        await txn.execute('PRAGMA user_version = $userVersion');
      });
      final check = await db.rawQuery('PRAGMA integrity_check');
      final first = check.isEmpty ? null : check.first.values.first;
      if ('$first'.toLowerCase() != 'ok') {
        throw BackupFormatException(
          'Database snapshot failed its integrity check: $first',
        );
      }
    } finally {
      await db.close();
    }
  }

  static int _objectRank(String type) {
    switch (type) {
      case 'table':
        return 0;
      case 'index':
        return 1;
      case 'trigger':
        return 2;
      case 'view':
        return 3;
      default:
        return 4;
    }
  }

  static Object? _encodeValue(Object? value) {
    if (value == null) return {'n': null};
    if (value is int) return {'i': value};
    if (value is double) return {'d': value};
    if (value is String) return {'s': value};
    if (value is Uint8List) return {'b': base64Encode(value)};
    if (value is List<int>) return {'b': base64Encode(value)};
    return {'s': '$value'};
  }

  static Object? _decodeValue(Object? value) {
    if (value is! Map) return value;
    final map = Map<String, dynamic>.from(value);
    if (map.containsKey('n')) return null;
    if (map.containsKey('i')) return (map['i'] as num).toInt();
    if (map.containsKey('d')) return (map['d'] as num).toDouble();
    if (map.containsKey('s')) return map['s'];
    if (map.containsKey('b')) {
      return Uint8List.fromList(base64Decode(map['b'] as String));
    }
    return value;
  }

  static Future<bool> _tableExists(Transaction txn, String name) async {
    final rows = await txn.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name = ?",
      [name],
    );
    return rows.isNotEmpty;
  }

  static String _quoteIdentifier(String value) => value.replaceAll('"', '""');
}

/// Writes and validates the portable, self-contained snapshot archive.
class BackupPackageCodec {
  static const String manifestEntryName = 'manifest.json';
  static const String charactersDumpName = 'databases/characters.json';
  static const String wikiDumpName = 'databases/wiki.json';
  static const String mediaPrefix = 'media/';

  static BuiltBackupPackage build({
    required String snapshotId,
    required DateTime createdAtUtc,
    required String deviceId,
    required String deviceLabel,
    required String appVersion,
    required SnapshotKind kind,
    required Uint8List charactersDatabaseDump,
    required Uint8List wikiDatabaseDump,
    required Map<String, Uint8List> mediaFiles,
    required Map<String, Object?> preferences,
    String? parentSnapshotId,
    String? restoredFromSnapshotId,
  }) {
    final payloads = <String, Uint8List>{
      charactersDumpName: charactersDatabaseDump,
      wikiDumpName: wikiDatabaseDump,
      for (final entry in mediaFiles.entries) '$mediaPrefix${entry.key}': entry.value,
    };
    final keys = payloads.keys.toList()..sort();
    final entries = <SnapshotFileEntry>[];
    var total = 0;
    for (final key in keys) {
      final data = payloads[key]!;
      if (data.length > maxBackupEntryBytes) {
        throw BackupFormatException('Backup entry is too large: $key');
      }
      total += data.length;
      if (total > maxBackupTotalUncompressedBytes) {
        throw const BackupFormatException(
          'Backup contents are too large to create safely.',
        );
      }
      entries.add(
        SnapshotFileEntry(
          path: key,
          size: data.length,
          sha256: sha256Hex(data),
        ),
      );
    }

    final manifest = SnapshotManifest(
      snapshotId: snapshotId,
      createdAtUtc: createdAtUtc.toUtc(),
      deviceId: deviceId,
      deviceLabel: deviceLabel,
      appVersion: appVersion,
      kind: kind,
      parentSnapshotId: parentSnapshotId,
      restoredFromSnapshotId: restoredFromSnapshotId,
      contentFingerprint: sha256Hex(
        utf8.encode(
          entries
              .map((entry) => '${entry.path}:${entry.sha256}')
              .join('|'),
        ),
      ),
      preferences: preferences,
      entries: entries,
    );
    final manifestBytes = Uint8List.fromList(
      utf8.encode(jsonEncode(manifest.toJson())),
    );

    final archive = Archive();
    archive.addFile(ArchiveFile.bytes(manifestEntryName, manifestBytes));
    for (final key in keys) {
      archive.addFile(ArchiveFile.bytes(key, payloads[key]!));
    }
    final bytes = Uint8List.fromList(ZipEncoder().encode(archive, level: 6));
    return BuiltBackupPackage(
      bytes: bytes,
      sha256: sha256Hex(bytes),
      manifest: manifest,
    );
  }

  static ParsedBackupPackage parse(
    Uint8List bytes, {
    required int currentFormatVersion,
  }) {
    if (!looksLikeZipArchive(bytes)) {
      throw const BackupFormatException('The file is not a BonoDND snapshot.');
    }
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, verify: true);
    } catch (error) {
      throw BackupFormatException('Invalid or corrupted snapshot: $error');
    }
    if (archive.files.length > maxBackupArchiveEntries) {
      throw const BackupFormatException('Snapshot contains too many entries.');
    }

    final files = <String, Uint8List>{};
    var total = 0;
    for (final file in archive.files) {
      if (file.isSymbolicLink) {
        throw const BackupFormatException(
          'Snapshots may not contain symbolic links.',
        );
      }
      if (file.isDirectory) continue;
      final name = file.name.replaceAll('\\', '/');
      if (name.startsWith('/') ||
          name.contains(':') ||
          name.split('/').any((part) => part == '..' || part == '.')) {
        throw BackupFormatException('Unsafe snapshot entry: ${file.name}');
      }
      if (files.containsKey(name)) {
        throw BackupFormatException('Duplicate snapshot entry: $name');
      }
      Uint8List? data;
      try {
        data = file.readBytes();
      } catch (error) {
        throw BackupFormatException('Corrupted snapshot entry $name: $error');
      }
      if (data == null) {
        throw BackupFormatException('Unreadable snapshot entry: $name');
      }
      if (data.length > maxBackupEntryBytes) {
        throw BackupFormatException('Snapshot entry is too large: $name');
      }
      total += data.length;
      if (total > maxBackupTotalUncompressedBytes) {
        throw const BackupFormatException(
          'Snapshot contents are too large to import safely.',
        );
      }
      files[name] = data;
    }

    final manifestBytes = files.remove(manifestEntryName);
    if (manifestBytes == null) {
      throw const BackupFormatException('Snapshot is missing its manifest.');
    }
    SnapshotManifest manifest;
    try {
      manifest = SnapshotManifest.decode(manifestBytes);
    } on FormatException catch (error) {
      throw BackupFormatException('Invalid snapshot manifest: ${error.message}');
    } catch (error) {
      throw const BackupFormatException('Invalid snapshot manifest.');
    }
    if (manifest.formatVersion <= 0 ||
        manifest.formatVersion > currentFormatVersion) {
      throw const BackupFormatException(
        'This snapshot was created by a newer version of BonoDND.',
      );
    }
    if (!_isSafeId(manifest.snapshotId)) {
      throw const BackupFormatException('Snapshot has an invalid identifier.');
    }

    final expected = {for (final entry in manifest.entries) entry.path: entry};
    if (expected.length != manifest.entries.length) {
      throw const BackupFormatException('Snapshot lists duplicate entries.');
    }
    if (expected.length != files.length) {
      throw const BackupFormatException(
        'Snapshot contents do not match the manifest.',
      );
    }
    for (final entry in expected.values) {
      final data = files[entry.path];
      if (data == null) {
        throw BackupFormatException('Snapshot is missing ${entry.path}.');
      }
      if (data.length != entry.size || sha256Hex(data) != entry.sha256) {
        throw BackupFormatException(
          'Snapshot integrity check failed for ${entry.path}.',
        );
      }
    }

    final charactersDump = files[charactersDumpName];
    final wikiDump = files[wikiDumpName];
    if (charactersDump == null || wikiDump == null) {
      throw const BackupFormatException(
        'Snapshot does not contain both application databases.',
      );
    }
    final media = <String, Uint8List>{};
    for (final entry in files.entries) {
      if (entry.key == charactersDumpName || entry.key == wikiDumpName) {
        continue;
      }
      if (!entry.key.startsWith(mediaPrefix)) {
        throw BackupFormatException(
          'Unexpected snapshot entry: ${entry.key}',
        );
      }
      final key = entry.key.substring(mediaPrefix.length);
      if (!_safeMediaKey.hasMatch(key)) {
        throw BackupFormatException('Invalid media entry: ${entry.key}');
      }
      media[key] = entry.value;
    }

    return ParsedBackupPackage(
      manifest: manifest,
      charactersDatabaseDump: charactersDump,
      wikiDatabaseDump: wikiDump,
      mediaFiles: media,
      packageSha256: sha256Hex(bytes),
    );
  }

  static final RegExp _safeMediaKey = RegExp(
    r'^[a-f0-9]{64}\.(jpg|png|webp)$',
  );
  static final RegExp _safeId = RegExp(r'^[A-Za-z0-9_-]{8,80}$');

  static bool _isSafeId(String value) => _safeId.hasMatch(value);
}
