import 'dart:convert';
import 'dart:io';

import 'package:dnd/backup/folder/folder_destination.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class BackupSettings {
  BackupSettings._();

  static const int maxDeviceLabelLength = 40;
  static const String _deviceIdKey = 'backup_device_id';
  static const String _deviceLabelKey = 'backup_device_label';
  static const MethodChannel _deviceInfoChannel = MethodChannel(
    'com.bonobo.dnd/device_info',
  );
  static final RegExp _legacyAutoLabel = RegExp(
    r'^(Android|iPhone|Windows|Mac|Linux|Device) [0-9A-F]{4}$',
  );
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
    final existing = prefs.getString(_deviceLabelKey)?.trim();
    if (existing != null &&
        existing.isNotEmpty &&
        !_legacyAutoLabel.hasMatch(existing)) {
      return existing;
    }
    final detected = await _detectDeviceLabel();
    final label = normalizeDeviceLabel(detected);
    await prefs.setString(_deviceLabelKey, label);
    return label;
  }

  static Future<void> setDeviceLabel(String value) async {
    final label = normalizeDeviceLabel(value);
    if (label.isEmpty) {
      throw ArgumentError.value(value, 'value', 'Device name is required.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_deviceLabelKey, label);
  }

  static String normalizeDeviceLabel(String value) {
    final compact = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (compact.length <= maxDeviceLabelLength) return compact;
    return compact.substring(0, maxDeviceLabelLength).trim();
  }

  static Future<String> _detectDeviceLabel() async {
    if (Platform.isAndroid) {
      try {
        final name = await _deviceInfoChannel.invokeMethod<String>(
          'getDeviceName',
        );
        if (name != null && name.trim().isNotEmpty) return name;
      } catch (_) {
        // Fall through to the generic hostname fallback below.
      }
    }
    try {
      final hostname = Platform.localHostname.trim();
      if (hostname.isNotEmpty &&
          hostname.toLowerCase() != 'localhost' &&
          hostname.toLowerCase() != '(none)') {
        return hostname;
      }
    } catch (_) {
      // Fall through to the legacy generated label.
    }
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
    return '$platform ${id.substring(0, 4).toUpperCase()}';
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
