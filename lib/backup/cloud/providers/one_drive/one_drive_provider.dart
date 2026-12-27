import 'dart:convert';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_provider.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/providers/one_drive/one_drive_store.dart';
import 'package:http/http.dart' as http;

class OneDriveProvider implements CloudProvider {
  static const String providerId = 'one_drive';
  static const String _clientId = String.fromEnvironment(
    'MICROSOFT_OAUTH_CLIENT_ID',
  );

  @override
  String get id => providerId;

  @override
  OAuthConfig get oauthConfig => const OAuthConfig(
    providerId: providerId,
    clientId: _clientId,
    authorizationEndpoint:
        'https://login.microsoftonline.com/common/oauth2/v2.0/authorize',
    tokenEndpoint:
        'https://login.microsoftonline.com/common/oauth2/v2.0/token',
    scopes: [
      'https://graph.microsoft.com/Files.ReadWrite.AppFolder',
      'https://graph.microsoft.com/User.Read',
    ],
    includeOfflineAccess: true,
  );

  @override
  Future<String> fetchAccountLabel(
    String accessToken,
    http.Client client,
  ) async {
    final response = await client.get(
      Uri.parse(
        'https://graph.microsoft.com/v1.0/me?'
        r'$select=displayName,userPrincipalName,mail',
      ),
      headers: {'Authorization': 'Bearer $accessToken'},
    );
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      for (final key in ['mail', 'userPrincipalName', 'displayName']) {
        final value = json[key];
        if (value is String && value.isNotEmpty) return value;
      }
    }
    return 'OneDrive';
  }

  @override
  CloudBackupStore createStore({
    required http.Client client,
    required Future<String> Function() accessToken,
  }) {
    return OneDriveStore(client: client, accessToken: accessToken);
  }
}
