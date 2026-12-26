import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const String bonoDndPackageId = 'com.bonobo.dnd';
const String playStoreListingUrl =
    'https://play.google.com/store/apps/details?id=$bonoDndPackageId';
final Uri playStoreListingUri = Uri.parse(playStoreListingUrl);
final Uri playStoreMarketUri = Uri.parse(
  'market://details?id=$bonoDndPackageId',
);

/// How the app link was presented to the user.
enum AppShareOutcome { shared, copied }

/// Shares the app link through the system sheet on mobile and copies it on
/// desktop platforms where no share sheet is available.
Future<AppShareOutcome> shareBonoDnd(String message) async {
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    await SharePlus.instance.share(ShareParams(text: message));
    return AppShareOutcome.shared;
  }
  await Clipboard.setData(ClipboardData(text: message));
  return AppShareOutcome.copied;
}

/// Opens the Play Store listing for rating on Android, preferring the Play
/// Store app and falling back to the HTTPS listing.
Future<bool> openPlayStoreRating() async {
  if (kIsWeb || !Platform.isAndroid) return false;
  if (await _tryLaunch(playStoreMarketUri)) return true;
  return _tryLaunch(playStoreListingUri);
}

Future<bool> _tryLaunch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
