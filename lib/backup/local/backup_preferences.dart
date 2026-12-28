import 'package:shared_preferences/shared_preferences.dart';

/// User-facing preferences that travel with a snapshot.
///
/// Deliberately allowlisted: credentials, device identifiers, update state,
/// pending downloads, and transient UI/session values must never be restored.
class BackupPreferences {
  BackupPreferences._();

  static const List<String> keys = [
    'locale',
    'isDarkMode',
    'unit_system',
    'wiki_recent_entries',
    'wiki_favorite_entries',
    'wiki_duplicate_edition_preference',
  ];

  static Future<Map<String, Object?>> capture() async {
    final prefs = await SharedPreferences.getInstance();
    final result = <String, Object?>{};
    for (final key in keys) {
      if (!prefs.containsKey(key)) continue;
      final value = prefs.get(key);
      if (value is bool || value is int || value is double || value is String) {
        result[key] = value;
      } else if (value is List) {
        result[key] = value.map((item) => '$item').toList();
      }
    }
    return result;
  }

  static Future<void> apply(Map<String, Object?> values) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in keys) {
      if (!values.containsKey(key)) {
        await prefs.remove(key);
        continue;
      }
      final value = values[key];
      if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is String) {
        await prefs.setString(key, value);
      } else if (value is List) {
        await prefs.setStringList(
          key,
          value.map((item) => '$item').toList(),
        );
      }
    }
  }
}
