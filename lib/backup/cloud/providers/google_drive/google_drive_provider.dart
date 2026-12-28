import 'dart:convert';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_provider.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_drive_store.dart';
import 'package:http/http.dart' as http;

class GoogleDriveProvider implements CloudProvider {
  static const String providerId = 'google_drive';
  static const String _clientId = String.fromEnvironment(
    'GOOGLE_OAUTH_CLIENT_ID',
  );
  static const String webClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  @override
  String get id => providerId;

  @override
  OAuthConfig get oauthConfig => const OAuthConfig(
    providerId: providerId,
    clientId: _clientId,
    authorizationEndpoint: 'https://accounts.google.com/o/oauth2/v2/auth',
    tokenEndpoint: 'https://oauth2.googleapis.com/token',
    scopes: [
      'https://www.googleapis.com/auth/drive.file',
      'openid',
      'email',
    ],
    extraAuthorizationParameters: {
      'access_type': 'offline',
      'prompt': 'consent',
    },
  );

  @override
  Future<String> fetchAccountLabel(
    String accessToken,
    http.Client client,
  ) async {
    final response = await client.get(
      Uri.parse('https://openidconnect.googleapis.com/v1/userinfo'),
      headers: {'Authorization': 'Bearer $accessToken'},
    );
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final email = json['email'] as String?;
      final name = json['name'] as String?;
      if (email != null && email.isNotEmpty) return email;
      if (name != null && name.isNotEmpty) return name;
    }
    return 'Google Drive';
  }

  @override
  CloudBackupStore createStore({
    required http.Client client,
    required Future<String> Function() accessToken,
  }) {
    return GoogleDriveStore(client: client, accessToken: accessToken);
  }
}
