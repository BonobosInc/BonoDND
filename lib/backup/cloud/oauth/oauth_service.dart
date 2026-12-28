import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

typedef OAuthBrowserLauncher = Future<bool> Function(Uri uri);
typedef AccountLabelFetcher =
    Future<String> Function(String accessToken, http.Client client);

class OAuthService {
  final http.Client client;
  final OAuthBrowserLauncher browserLauncher;
  final Duration authorizationTimeout;
  final Random _random;

  OAuthService({
    http.Client? client,
    OAuthBrowserLauncher? browserLauncher,
    this.authorizationTimeout = const Duration(minutes: 5),
    Random? random,
  }) : client = client ?? http.Client(),
       browserLauncher =
           browserLauncher ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication)),
       _random = random ?? Random.secure();

  Future<OAuthToken> authorize({
    required OAuthConfig config,
    required AccountLabelFetcher fetchAccountLabel,
  }) async {
    if (!config.isConfigured) {
      throw StateError('OAuth client id is not configured.');
    }
    final verifier = _randomToken(48);
    final challenge = base64Url
        .encode(crypto.sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    final state = _randomToken(24);

    // `localhost` may resolve to either loopback family in the browser.
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv6,
      0,
      v6Only: false,
    );
    final redirectUri = Uri(
      scheme: 'http',
      host: 'localhost',
      port: server.port,
      path: '/callback',
    );
    final scopes = [
      ...config.scopes,
      if (config.includeOfflineAccess) 'offline_access',
    ];
    final authUri = Uri.parse(config.authorizationEndpoint).replace(
      queryParameters: {
        'client_id': config.clientId,
        'redirect_uri': redirectUri.toString(),
        'response_type': 'code',
        'scope': scopes.join(' '),
        'state': state,
        'code_challenge': challenge,
        'code_challenge_method': 'S256',
        ...config.extraAuthorizationParameters,
      },
    );

    StreamSubscription<HttpRequest>? subscription;
    final callbackCompleter = Completer<Map<String, String>>();
    subscription = server.listen((request) async {
      if (request.uri.path != '/callback' || callbackCompleter.isCompleted) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final params = request.uri.queryParameters;
      request.response.headers.contentType = ContentType.html;
      request.response.write(
        '<!doctype html><html><body style="font-family:sans-serif">'
        '<h2>BonoDND</h2><p>You can return to the app now.</p>'
        '</body></html>',
      );
      await request.response.close();
      callbackCompleter.complete(params);
    });

    try {
      final launched = await browserLauncher(authUri);
      if (!launched) {
        throw StateError('Could not open the provider sign-in page.');
      }
      final params = await callbackCompleter.future.timeout(
        authorizationTimeout,
      );
      if (params['state'] != state) {
        throw StateError('The sign-in response could not be verified.');
      }
      if (params['error'] != null) {
        final description = params['error_description'] ?? params['error'];
        throw StateError('Sign-in was not completed: $description');
      }
      final code = params['code'];
      if (code == null || code.isEmpty) {
        throw StateError('The provider did not return an authorization code.');
      }

      final response = await client
          .post(
            Uri.parse(config.tokenEndpoint),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {
              'client_id': config.clientId,
              'grant_type': 'authorization_code',
              'code': code,
              'redirect_uri': redirectUri.toString(),
              'code_verifier': verifier,
            },
          )
          .timeout(const Duration(seconds: 45));
      final token = _parseTokenResponse(response, accountLabel: '');
      final label = await fetchAccountLabel(token.accessToken, client);
      return OAuthToken(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
        expiresAtUtc: token.expiresAtUtc,
        accountLabel: label,
      );
    } finally {
      await subscription.cancel();
      await server.close(force: true);
    }
  }

  Future<OAuthToken> refresh({
    required OAuthConfig config,
    required OAuthToken previous,
  }) async {
    final refreshToken = previous.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      throw StateError('The provider session has expired.');
    }
    final response = await client
        .post(
          Uri.parse(config.tokenEndpoint),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'client_id': config.clientId,
            'grant_type': 'refresh_token',
            'refresh_token': refreshToken,
          },
        )
        .timeout(const Duration(seconds: 45));
    final refreshed = _parseTokenResponse(
      response,
      accountLabel: previous.accountLabel,
    );
    return OAuthToken(
      accessToken: refreshed.accessToken,
      refreshToken: refreshed.refreshToken ?? refreshToken,
      expiresAtUtc: refreshed.expiresAtUtc,
      accountLabel: previous.accountLabel,
    );
  }

  OAuthToken _parseTokenResponse(
    http.Response response, {
    required String accountLabel,
  }) {
    Map<String, dynamic> json = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) json = Map<String, dynamic>.from(decoded);
    } catch (_) {}
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message =
          json['error_description'] ?? json['error'] ?? 'HTTP ${response.statusCode}';
      throw StateError('The provider rejected sign-in: $message');
    }
    final accessToken = json['access_token'];
    if (accessToken is! String || accessToken.isEmpty) {
      throw StateError('The provider did not return an access token.');
    }
    final expiresIn = (json['expires_in'] as num?)?.toInt() ?? 3600;
    return OAuthToken(
      accessToken: accessToken,
      refreshToken: json['refresh_token'] as String?,
      expiresAtUtc: DateTime.now().toUtc().add(Duration(seconds: expiresIn)),
      accountLabel: accountLabel,
    );
  }

  String _randomToken(int byteCount) {
    final bytes = List<int>.generate(byteCount, (_) => _random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
