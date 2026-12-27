import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

/// Central description of where BonoDND stores its durable local data.
///
/// Existing managers and the backup subsystem resolve paths here so a backup
/// or restore never has to guess where a database lives.
class AppDataPaths {
  final String? charactersDatabasePathOverride;
  final String? wikiDatabasePathOverride;
  final String? supportDirectoryOverride;
  final String? mediaDirectoryOverride;

  const AppDataPaths({
    this.charactersDatabasePathOverride,
    this.wikiDatabasePathOverride,
    this.supportDirectoryOverride,
    this.mediaDirectoryOverride,
  });

  Future<String> charactersDatabasePath() async {
    if (charactersDatabasePathOverride != null) {
      return charactersDatabasePathOverride!;
    }
    if (Platform.isAndroid ||
        (Platform.isWindows && !bool.fromEnvironment('dart.vm.product'))) {
      final databasesPath = await getDatabasesPath();
      return p.join(databasesPath, 'characters.db');
    }
    final support = await supportDirectory();
    return p.join(support.path, 'characters.db');
  }

  Future<String> wikiDatabasePath() async {
    if (wikiDatabasePathOverride != null) return wikiDatabasePathOverride!;
    if (Platform.isWindows && !bool.fromEnvironment('dart.vm.product')) {
      return p.join('.', 'temp', 'wiki.db');
    }
    final support = await supportDirectory();
    return p.join(support.path, 'wiki.db');
  }

  Future<Directory> supportDirectory() async {
    if (supportDirectoryOverride != null) {
      final directory = Directory(supportDirectoryOverride!);
      if (!await directory.exists()) await directory.create(recursive: true);
      return directory;
    }
    return getApplicationSupportDirectory();
  }

  Future<Directory> mediaDirectory() async {
    if (mediaDirectoryOverride != null) {
      final directory = Directory(mediaDirectoryOverride!);
      if (!await directory.exists()) await directory.create(recursive: true);
      return directory;
    }
    final support = await supportDirectory();
    final directory = Directory(p.join(support.path, 'note_media'));
    if (!await directory.exists()) await directory.create(recursive: true);
    return directory;
  }
}
