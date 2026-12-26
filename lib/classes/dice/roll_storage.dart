import 'dart:convert';

import 'package:dnd/classes/dice/dice_models.dart';

abstract class RollStorage {
  Future<void> saveRollResult(DiceRollResult result);

  Future<List<DiceRollResult>> loadRollResults({
    int? characterId,
    String? sessionId,
    int limit = 200,
    int offset = 0,
  });

  Future<int> countRollResults({int? characterId, String? sessionId});

  /// Clears all history when [all] is true. Otherwise clears the active
  /// session filter when [sessionId] is set, or the character filter.
  Future<void> clearRollResults({
    int? characterId,
    String? sessionId,
    bool all = false,
  });

  Future<Map<String, dynamic>?> loadRollSetup(RollSetupKind kind, int sourceId);

  Future<void> saveRollSetup(
    RollSetupKind kind,
    int sourceId,
    Map<String, dynamic> config,
  );

  Future<void> deleteRollSetup(RollSetupKind kind, int sourceId);
}

class InMemoryRollStorage implements RollStorage {
  final List<DiceRollResult> _results = [];
  final Map<String, Map<String, dynamic>> _setups = {};

  @override
  Future<void> saveRollResult(DiceRollResult result) async {
    _results.insert(0, result);
  }

  @override
  Future<List<DiceRollResult>> loadRollResults({
    int? characterId,
    String? sessionId,
    int limit = 200,
    int offset = 0,
  }) async {
    Iterable<DiceRollResult> rows = _results;
    if (sessionId != null) {
      rows = rows.where((row) => row.sessionId == sessionId);
    } else if (characterId != null) {
      rows = rows.where((row) => row.characterId == characterId);
    }
    return rows.skip(offset).take(limit).toList();
  }

  @override
  Future<int> countRollResults({int? characterId, String? sessionId}) async {
    Iterable<DiceRollResult> rows = _results;
    if (sessionId != null) {
      rows = rows.where((row) => row.sessionId == sessionId);
    } else if (characterId != null) {
      rows = rows.where((row) => row.characterId == characterId);
    }
    return rows.length;
  }

  @override
  Future<void> clearRollResults({
    int? characterId,
    String? sessionId,
    bool all = false,
  }) async {
    if (all) {
      _results.clear();
    } else if (sessionId != null) {
      _results.removeWhere((row) => row.sessionId == sessionId);
    } else if (characterId != null) {
      _results.removeWhere((row) => row.characterId == characterId);
    }
  }

  @override
  Future<Map<String, dynamic>?> loadRollSetup(
    RollSetupKind kind,
    int sourceId,
  ) async {
    final raw = _setups['${kind.id}:$sourceId'];
    return raw == null ? null : Map<String, dynamic>.from(raw);
  }

  @override
  Future<void> saveRollSetup(
    RollSetupKind kind,
    int sourceId,
    Map<String, dynamic> config,
  ) async {
    _setups['${kind.id}:$sourceId'] = Map<String, dynamic>.from(config);
  }

  @override
  Future<void> deleteRollSetup(RollSetupKind kind, int sourceId) async {
    _setups.remove('${kind.id}:$sourceId');
  }
}

Map<String, dynamic>? decodeRollSetupJson(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  } catch (_) {
    return null;
  }
}
