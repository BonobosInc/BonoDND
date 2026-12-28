import 'dart:convert';
import 'dart:io';

import 'package:dnd/backup/folder/folder_destination.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class BackupSettings {
  BackupSettings._();

  static const String _deviceIdKey = 'backup_device_id';
  static const String _deviceLabelKey = 'backup_device_label';
  static const String activeProviderKey = 'backup_active_provider';
  static const String accountLabelKey = 'backup_account_label';
  static const String wifiOnlyKey = 'backup_wifi_only';
  static const String lastSuccessKey = 'backup_last_success_utc';
  static const String lastAutomaticSnapshotKey = 'backup_last_automatic_utc';
  static const String folderDestinationKey = 'backup_folder_destination';

  static Future<FolderDestinationConfig?> folderDestination() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(folderDestinationKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return FolderDestinationConfig.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> setFolderDestination(
    FolderDestinationConfig? config,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (config == null) {
      await prefs.remove(folderDestinationKey);
    } else {
      await prefs.setString(folderDestinationKey, jsonEncode(config.toJson()));
    }
  }

  static Future<String> deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = const Uuid().v4().replaceAll('-', '').substring(0, 16);
    await prefs.setString(_deviceIdKey, created);
    return created;
  }

  static Future<String> deviceLabel() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceLabelKey);
    if (existing != null && existing.trim().isNotEmpty) return existing;
    final id = await deviceId();
    final platform = Platform.isAndroid
        ? 'Android'
        : Platform.isIOS
        ? 'iPhone'
        : Platform.isWindows
        ? 'Windows'
        : Platform.isMacOS
        ? 'Mac'
        : Platform.isLinux
        ? 'Linux'
        : 'Device';
    final label = '$platform ${id.substring(0, 4).toUpperCase()}';
    await prefs.setString(_deviceLabelKey, label);
    return label;
  }

  static Future<String?> activeProvider() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(activeProviderKey);
  }

  static Future<void> setActiveProvider(
    String? providerId, {
    String? accountLabel,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (providerId == null) {
      await prefs.remove(activeProviderKey);
      await prefs.remove(accountLabelKey);
    } else {
      await prefs.setString(activeProviderKey, providerId);
      if (accountLabel != null) {
        await prefs.setString(accountLabelKey, accountLabel);
      } else {
        await prefs.remove(accountLabelKey);
      }
    }
  }

  static Future<String?> accountLabel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(accountLabelKey);
  }

  static Future<bool> wifiOnly() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(wifiOnlyKey) ?? true;
  }

  static Future<void> setWifiOnly(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(wifiOnlyKey, value);
  }

  static Future<DateTime?> lastSuccessfulUpload() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(lastSuccessKey);
    return raw == null ? null : DateTime.tryParse(raw)?.toUtc();
  }

  static Future<void> markUploadSuccess(DateTime when) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(lastSuccessKey, when.toUtc().toIso8601String());
  }

  static Future<DateTime?> lastAutomaticSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(lastAutomaticSnapshotKey);
    return raw == null ? null : DateTime.tryParse(raw)?.toUtc();
  }

  static Future<void> markAutomaticSnapshot(DateTime when) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      lastAutomaticSnapshotKey,
      when.toUtc().toIso8601String(),
    );
  }
}
