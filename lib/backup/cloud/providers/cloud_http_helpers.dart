import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:http/http.dart' as http;

Duration? parseRetryAfter(http.Response response) {
  final raw = response.headers['retry-after'];
  if (raw == null) return null;
  final seconds = int.tryParse(raw.trim());
  if (seconds != null) return Duration(seconds: seconds);
  try {
    final date = DateTime.parse(raw);
    final delta = date.difference(DateTime.now().toUtc());
    return delta.isNegative ? Duration.zero : delta;
  } catch (_) {
    return null;
  }
}

Never throwHttpFailure(
  int statusCode, {
  required String provider,
  String? message,
  Duration? retryAfter,
}) {
  switch (statusCode) {
    case 401:
      throw CloudFailure(
        CloudFailureKind.authRequired,
        '$provider authorization has expired or was revoked.',
      );
    case 403:
      final lower = (message ?? '').toLowerCase();
      if (lower.contains('quota') || lower.contains('storage')) {
        throw CloudFailure(
          CloudFailureKind.quotaExceeded,
          message ?? '$provider storage quota is full.',
        );
      }
      throw CloudFailure(
        CloudFailureKind.permissionDenied,
        message ?? '$provider denied access to the backup folder.',
      );
    case 404:
      throw CloudFailure(
        CloudFailureKind.notFound,
        message ?? '$provider could not find the requested item.',
      );
    case 409:
      throw CloudFailure(
        CloudFailureKind.conflict,
        message ?? '$provider reported a file conflict.',
      );
    case 429:
      throw CloudFailure(
        CloudFailureKind.rateLimited,
        message ?? '$provider is temporarily limiting requests.',
        retryAfter: retryAfter,
      );
    case 507:
      throw CloudFailure(
        CloudFailureKind.quotaExceeded,
        message ?? '$provider storage quota is full.',
      );
  }
  if (statusCode >= 500) {
    throw CloudFailure(
      CloudFailureKind.server,
      message ?? '$provider is temporarily unavailable.',
      retryAfter: retryAfter,
    );
  }
  throw CloudFailure(
    CloudFailureKind.invalidResponse,
    message ?? '$provider returned an unexpected response ($statusCode).',
  );
}
