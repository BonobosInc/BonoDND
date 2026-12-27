import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_provider.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/oauth/oauth_service.dart';
import 'package:dnd/backup/cloud/oauth/token_vault.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_drive_provider.dart';
import 'package:dnd/backup/cloud/providers/one_drive/one_drive_provider.dart';
import 'package:http/http.dart' as http;

class CloudSessionManager {
  final http.Client client;
  final OAuthService oauth;
  final TokenVault vault;
  final Map<String, CloudProvider> providers;

  CloudSessionManager({
    http.Client? client,
    OAuthService? oauth,
    TokenVault? vault,
    List<CloudProvider>? providers,
  }) : client = client ?? http.Client(),
       oauth = oauth ?? OAuthService(client: client),
       vault = vault ?? SecureTokenVault(),
       providers = {
         for (final provider
             in providers ?? [GoogleDriveProvider(), OneDriveProvider()])
           provider.id: provider,
       };

  CloudProvider provider(String id) {
    final provider = providers[id];
    if (provider == null) {
      throw StateError('Unknown cloud provider: $id');
    }
    return provider;
  }

  Future<String?> refreshAccountLabel(String providerId) async {
    final token = await readToken(providerId, refresh: false);
    return token?.accountLabel;
  }

  Future<bool> isConfigured(String providerId) async {
    return provider(providerId).oauthConfig.isConfigured;
  }

  Future<OAuthToken> connect(String providerId) async {
    final definition = provider(providerId);
    final config = definition.oauthConfig;
    if (!config.isConfigured) {
      throw StateError('This build has no OAuth client configured.');
    }
    final token = await oauth.authorize(
      config: config,
      fetchAccountLabel: definition.fetchAccountLabel,
    );
    await vault.write(providerId, token);
    return token;
  }

  Future<OAuthToken?> readToken(
    String providerId, {
    bool refresh = true,
  }) async {
    var token = await vault.read(providerId);
    if (token == null) return null;
    if (refresh && token.isExpired) {
      try {
        token = await oauth.refresh(
          config: provider(providerId).oauthConfig,
          previous: token,
        );
        await vault.write(providerId, token);
      } on StateError {
        await vault.delete(providerId);
        return null;
      } catch (_) {
        throw const CloudFailure(
          CloudFailureKind.network,
          'Could not refresh the cloud connection. Check your connection.',
        );
      }
    }
    return token;
  }

  Future<CloudBackupStore> storeFor(String providerId) async {
    final definition = provider(providerId);
    return definition.createStore(
      client: client,
      accessToken: () async {
        final token = await readToken(providerId);
        if (token == null) {
          throw const CloudFailure(
            CloudFailureKind.authRequired,
            'Reconnect this cloud provider to continue.',
          );
        }
        return token.accessToken;
      },
    );
  }

  Future<void> disconnect(String providerId) async {
    await vault.delete(providerId);
  }
}
