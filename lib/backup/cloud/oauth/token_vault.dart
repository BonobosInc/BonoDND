import 'dart:convert';

import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenVault {
  Future<OAuthToken?> read(String providerId);
  Future<void> write(String providerId, OAuthToken token);
  Future<void> delete(String providerId);
}

class SecureTokenVault implements TokenVault {
  static const String _prefix = 'bonodnd_backup_oauth_';
  final FlutterSecureStorage storage;

  SecureTokenVault([FlutterSecureStorage? storage])
    : storage = storage ?? const FlutterSecureStorage();

  @override
  Future<OAuthToken?> read(String providerId) async {
    try {
      final raw = await storage.read(key: '$_prefix$providerId');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return OAuthToken.fromJson(Map<String, dynamic>.from(decoded as Map));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String providerId, OAuthToken token) {
    return storage.write(
      key: '$_prefix$providerId',
      value: jsonEncode(token.toJson()),
    );
  }

  @override
  Future<void> delete(String providerId) {
    return storage.delete(key: '$_prefix$providerId');
  }
}

class MemoryTokenVault implements TokenVault {
  final Map<String, OAuthToken> _tokens = {};

  @override
  Future<OAuthToken?> read(String providerId) async => _tokens[providerId];

  @override
  Future<void> write(String providerId, OAuthToken token) async {
    _tokens[providerId] = token;
  }

  @override
  Future<void> delete(String providerId) async {
    _tokens.remove(providerId);
  }
}
