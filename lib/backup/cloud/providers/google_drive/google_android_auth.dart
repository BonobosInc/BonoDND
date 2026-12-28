import 'package:dnd/backup/cloud/cloud_sign_in_exception.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract interface class GoogleAndroidAuth {
  Future<OAuthToken> authorizeInteractive();

  Future<OAuthToken?> refreshSilently();

  Future<void> disconnect();
}

/// Android-native Google authorization using Google Identity / Google Sign-In.
/// The Android OAuth client is matched by package name and signing SHA-1; the
/// Web client ID is passed as `serverClientId`.
class GoogleSignInAndroidAuth implements GoogleAndroidAuth {
  static const List<String> _scopes = [
    'https://www.googleapis.com/auth/drive.file',
  ];

  final String serverClientId;
  GoogleSignInAccount? _account;
  bool _initialized = false;
  Future<void>? _initializing;

  GoogleSignInAndroidAuth({required this.serverClientId});

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initializing ??= GoogleSignIn.instance
        .initialize(serverClientId: serverClientId)
        .then((_) => _initialized = true);
    try {
      await _initializing;
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }

  OAuthToken _tokenFor(GoogleSignInAccount account, String accessToken) {
    return OAuthToken(
      accessToken: accessToken,
      refreshToken: null,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(minutes: 50)),
      accountLabel: account.email,
    );
  }

  @override
  Future<OAuthToken> authorizeInteractive() async {
    try {
      await _ensureInitialized();
      _account = null;
      final account = await GoogleSignIn.instance.authenticate();
      final authorization =
          await account.authorizationClient.authorizationForScopes(_scopes) ??
          await account.authorizationClient.authorizeScopes(_scopes);
      _account = account;
      return _tokenFor(account, authorization.accessToken);
    } on GoogleSignInException catch (error) {
      final description = error.description ?? '';
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw CloudSignInException(
          CloudSignInFailure.canceled,
          details: description,
        );
      }
      if (description.toLowerCase().contains('reauth') ||
          description.contains('[16]')) {
        throw CloudSignInException(
          CloudSignInFailure.reauthRequired,
          details: description,
        );
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
          error.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw CloudSignInException(
          CloudSignInFailure.configuration,
          details: description,
        );
      }
      throw CloudSignInException(
        CloudSignInFailure.failed,
        details: description,
      );
    } catch (error) {
      if (error is CloudSignInException) rethrow;
      throw CloudSignInException(
        CloudSignInFailure.failed,
        details: '$error',
      );
    }
  }

  @override
  Future<OAuthToken?> refreshSilently() async {
    await _ensureInitialized();
    GoogleSignInAccount? account = _account;
    if (account == null) {
      final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
      if (attempt != null) account = await attempt;
    }
    if (account == null) return null;
    final authorization = await account.authorizationClient
        .authorizationForScopes(_scopes);
    if (authorization == null) return null;
    _account = account;
    return _tokenFor(account, authorization.accessToken);
  }

  @override
  Future<void> disconnect() async {
    await _ensureInitialized();
    _account = null;
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (_) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }
}
