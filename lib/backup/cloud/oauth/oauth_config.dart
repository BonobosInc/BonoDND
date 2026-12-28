class OAuthConfig {
  final String providerId;
  final String clientId;
  final String authorizationEndpoint;
  final String tokenEndpoint;
  final List<String> scopes;
  final bool includeOfflineAccess;
  final Map<String, String> extraAuthorizationParameters;

  const OAuthConfig({
    required this.providerId,
    required this.clientId,
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
    required this.scopes,
    this.includeOfflineAccess = false,
    this.extraAuthorizationParameters = const {},
  });

  bool get isConfigured => clientId.trim().isNotEmpty;
}

class OAuthToken {
  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAtUtc;
  final String accountLabel;

  const OAuthToken({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAtUtc,
    required this.accountLabel,
  });

  bool get isExpired =>
      DateTime.now().toUtc().isAfter(
        expiresAtUtc.subtract(const Duration(minutes: 1)),
      );

  Map<String, Object?> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAtUtc': expiresAtUtc.toUtc().toIso8601String(),
    'accountLabel': accountLabel,
  };

  factory OAuthToken.fromJson(Map<String, dynamic> json) {
    return OAuthToken(
      accessToken: '${json['accessToken']}',
      refreshToken: json['refreshToken'] as String?,
      expiresAtUtc:
          DateTime.tryParse('${json['expiresAtUtc']}')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      accountLabel: '${json['accountLabel'] ?? ''}',
    );
  }
}
