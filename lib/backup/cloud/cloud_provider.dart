import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:http/http.dart' as http;

abstract interface class CloudProvider {
  String get id;

  OAuthConfig get oauthConfig;

  Future<String> fetchAccountLabel(String accessToken, http.Client client);

  CloudBackupStore createStore({
    required http.Client client,
    required Future<String> Function() accessToken,
  });
}
