import 'dart:io';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_feature_flags.dart';
import 'package:dnd/backup/cloud/cloud_provider.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/oauth/oauth_service.dart';
import 'package:dnd/backup/cloud/oauth/token_vault.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_android_auth.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_drive_provider.dart';
import 'package:http/http.dart' as http;

class CloudSessionManager {
  final http.Client client;
  final OAuthService oauth;
  final TokenVault vault;
  final Map<String, CloudProvider> providers;
  final bool useAndroidGoogleAuth;
  final String googleWebClientId;
  GoogleAndroidAuth? androidAuth;

  CloudSessionManager({
    http.Client? client,
    OAuthService? oauth,
    TokenVault? vault,
    List<CloudProvider>? providers,
    bool? useAndroidGoogleAuth,
    String? googleWebClientId,
    GoogleAndroidAuth? androidAuth,
  }) : client = client ?? http.Client(),
       oauth = oauth ?? OAuthService(client: client),
       vault = vault ?? SecureTokenVault(),
       useAndroidGoogleAuth = useAndroidGoogleAuth ?? Platform.isAndroid,
       googleWebClientId = googleWebClientId ?? GoogleDriveProvider.webClientId,
       androidAuth = androidAuth,
       providers = {
         for (final provider
             in providers ??
                 (CloudFeatureFlags.enabled
                     ? <CloudProvider>[GoogleDriveProvider()]
                     : <CloudProvider>[]))
           provider.id: provider,
       } {
    if (this.useAndroidGoogleAuth &&
        (CloudFeatureFlags.enabled || androidAuth != null)) {
      this.androidAuth =
          androidAuth ??
          GoogleSignInAndroidAuth(serverClientId: this.googleWebClientId);
    }
  }

  bool _usesAndroidGoogle(String providerId) =>
      useAndroidGoogleAuth && providerId == GoogleDriveProvider.providerId;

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
    if (_usesAndroidGoogle(providerId)) {
      return googleWebClientId.trim().isNotEmpty;
    }
    return provider(providerId).oauthConfig.isConfigured;
  }

  Future<OAuthToken> connect(String providerId) async {
    if (_usesAndroidGoogle(providerId)) {
      if (googleWebClientId.trim().isEmpty) {
        throw StateError('This build has no Google Web client configured.');
      }
      final token = await androidAuth!.authorizeInteractive();
      await vault.write(providerId, token);
      return token;
    }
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
    if (!refresh) return token;
    if (_usesAndroidGoogle(providerId)) {
      if (token != null && !token.isExpired) return token;
      try {
        final refreshed = await androidAuth!.refreshSilently();
        if (refreshed != null) {
          await vault.write(providerId, refreshed);
          return refreshed;
        }
      } catch (_) {
        // Fall through to requiring an explicit reconnect.
      }
      await vault.delete(providerId);
      return null;
    }
    if (token == null) return null;
    if (token.isExpired) {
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
    if (_usesAndroidGoogle(providerId)) {
      try {
        await androidAuth?.disconnect();
      } catch (_) {}
    }
    await vault.delete(providerId);
  }
}
