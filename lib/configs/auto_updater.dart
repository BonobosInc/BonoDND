import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:dnd/configs/version.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

const String repoOwner = 'BonobosInc';
const String repoName = 'BonoDND';
const String customBaseUrl = 'https://dnd.bonodnd.de';
const String customReleasesJson = '$customBaseUrl/data/releases.json';
const String skippedUpdateVersionKey = 'skipped_update_version';
const String lastUpdateCheckKey = 'last_checked_timestamp';
const Duration updateCheckThrottle = Duration(hours: 12);
const bool updateChecksEnabled = bool.fromEnvironment(
  'CHECK_UPDATES',
  defaultValue: true,
);
const MethodChannel _installerChannel = MethodChannel(
  'com.bonobo.dnd/installer',
);

/// Outcome of a manual or automatic update check.
enum UpdateCheckStatus {
  updateAvailable,
  upToDate,
  failed,
  skipped,
  unsupported,
}

@immutable
class UpdateCheckResult {
  final UpdateCheckStatus status;
  final String? latestVersion;
  final String? apkUrl;
  final String? checksumUrl;

  const UpdateCheckResult({
    required this.status,
    this.latestVersion,
    this.apkUrl,
    this.checksumUrl,
  });

  const UpdateCheckResult.unsupported()
    : this(status: UpdateCheckStatus.unsupported);

  const UpdateCheckResult.skipped({String? latestVersion})
    : this(status: UpdateCheckStatus.skipped, latestVersion: latestVersion);

  const UpdateCheckResult.upToDate() : this(status: UpdateCheckStatus.upToDate);

  const UpdateCheckResult.failed() : this(status: UpdateCheckStatus.failed);
}

/// Whether this build can install in-app updates.
///
/// Desktop, web, Play Store builds (`CHECK_UPDATES=false`) and installs whose
/// installer is the Play Store are unsupported and must hide the Updates UI.
Future<bool> isInAppUpdateSupported({
  bool? isAndroid,
  bool? checksEnabled,
  Future<String?> Function()? installerLookup,
}) async {
  final android = isAndroid ?? (!kIsWeb && Platform.isAndroid);
  if (!android) return false;
  if (!(checksEnabled ?? updateChecksEnabled)) return false;
  try {
    final installer = await (installerLookup ?? _getInstallerPackageName)();
    if (installer != null && installer.contains('com.android.vending')) {
      return false;
    }
  } catch (e) {
    if (kDebugMode) print('Installer check failed: $e');
  }
  return true;
}

/// Extracts the latest release entry from the custom releases.json payload.
/// Returns null when no usable release entry exists.
UpdateCheckResult? parseCustomReleaseCheck(
  Map<String, dynamic> data,
  String currentVersion, {
  String baseUrl = customBaseUrl,
}) {
  final rawReleases = data['releases'];
  if (rawReleases is! List || rawReleases.isEmpty) return null;
  String? latestVersion;
  Map<String, dynamic>? latestRelease;
  for (final item in rawReleases) {
    if (item is! Map) continue;
    final version = item['version']?.toString();
    if (version == null || version.isEmpty) continue;
    if (latestVersion == null ||
        compareAppVersions(version, latestVersion) > 0) {
      latestVersion = version;
      latestRelease = Map<String, dynamic>.from(item);
    }
  }
  if (latestVersion == null || latestRelease == null) return null;
  if (!isNewerVersion(latestVersion, currentVersion)) {
    return const UpdateCheckResult.upToDate();
  }
  final artifacts = latestRelease['artifacts'];
  final apkRelativePath = artifacts is Map
      ? artifacts['android_apk']?.toString()
      : null;
  if (apkRelativePath == null || apkRelativePath.isEmpty) return null;
  return UpdateCheckResult(
    status: UpdateCheckStatus.updateAvailable,
    latestVersion: latestVersion,
    apkUrl: '$baseUrl/$apkRelativePath',
    checksumUrl: '$baseUrl/$latestVersion/SHA256SUMS',
  );
}

/// Parses the GitHub latest-release payload. Requires both the APK and the
/// published SHA256SUMS asset so downloads can always be verified.
UpdateCheckResult parseGitHubReleaseCheck(
  Map<String, dynamic> data,
  String currentVersion,
) {
  final latestVersion = data['tag_name']?.toString().replaceFirst('v', '');
  if (latestVersion == null || latestVersion.isEmpty) {
    return const UpdateCheckResult.failed();
  }
  if (!isNewerVersion(latestVersion, currentVersion)) {
    return const UpdateCheckResult.upToDate();
  }
  final assets = data['assets'];
  if (assets is! List) return const UpdateCheckResult.failed();
  String? apkUrl;
  String? checksumUrl;
  for (final asset in assets) {
    if (asset is! Map) continue;
    final name = asset['name']?.toString() ?? '';
    final url = asset['browser_download_url']?.toString();
    if (url == null || url.isEmpty) continue;
    if (name.endsWith('.apk')) apkUrl ??= url;
    if (name == 'SHA256SUMS') checksumUrl ??= url;
  }
  if (apkUrl == null || checksumUrl == null) {
    return UpdateCheckResult(
      status: UpdateCheckStatus.failed,
      latestVersion: latestVersion,
    );
  }
  return UpdateCheckResult(
    status: UpdateCheckStatus.updateAvailable,
    latestVersion: latestVersion,
    apkUrl: apkUrl,
    checksumUrl: checksumUrl,
  );
}

/// Returns the lowercase SHA-256 hash for [apkFileName] from `sha256sum`
/// output, or null when the file is absent or malformed.
String? checksumForApk(String sumsContent, String apkFileName) {
  final target = apkFileName.toLowerCase();
  for (final rawLine in const LineSplitter().convert(sumsContent)) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final match = RegExp(r'^([0-9a-fA-F]{64})\s+\*?(.+)$').firstMatch(line);
    if (match == null) continue;
    var name = match.group(2)!.trim();
    if (name.contains('/') || name.contains('\\')) {
      name = name.split(RegExp(r'[/\\]')).last;
    }
    if (name.toLowerCase() == target) {
      return match.group(1)!.toLowerCase();
    }
  }
  return null;
}

String apkFileNameFromUrl(String url) {
  final segments = Uri.parse(url).pathSegments;
  return segments.isEmpty ? '' : segments.last;
}

Future<bool> isUpdateVersionSkipped(
  String version, {
  SharedPreferences? preferences,
}) async {
  final prefs = preferences ?? await SharedPreferences.getInstance();
  return prefs.getString(skippedUpdateVersionKey) == version;
}

Future<void> skipUpdateVersion(
  String version, {
  SharedPreferences? preferences,
}) async {
  final prefs = preferences ?? await SharedPreferences.getInstance();
  await prefs.setString(skippedUpdateVersionKey, version);
}

Future<void> checkForUpdate(
  BuildContext context, {
  bool forceCheck = false,
}) async {
  await checkForUpdateResult(context, forceCheck: forceCheck);
}

Future<UpdateCheckResult> checkForUpdateResult(
  BuildContext context, {
  bool forceCheck = false,
  http.Client Function()? clientFactory,
  Future<bool> Function()? supportCheck,
}) async {
  final supported = await (supportCheck ?? isInAppUpdateSupported)();
  if (!supported) return const UpdateCheckResult.unsupported();

  final prefs = await SharedPreferences.getInstance();
  final lastChecked = prefs.getInt(lastUpdateCheckKey) ?? 0;
  final now = DateTime.now().millisecondsSinceEpoch;

  if (!forceCheck && (now - lastChecked) < updateCheckThrottle.inMilliseconds) {
    if (kDebugMode) {
      print('Skipping automatic update check (last check < 12h).');
    }
    return const UpdateCheckResult.skipped();
  }

  await prefs.setInt(lastUpdateCheckKey, now);

  final createClient = clientFactory ?? http.Client.new;
  var result = await _checkCustomSource(createClient);
  if (result.status != UpdateCheckStatus.updateAvailable &&
      result.status != UpdateCheckStatus.upToDate) {
    result = await _checkGitHubSource(createClient);
  }

  final latestVersion = result.latestVersion;
  if (result.status == UpdateCheckStatus.updateAvailable &&
      !forceCheck &&
      latestVersion != null &&
      await isUpdateVersionSkipped(latestVersion, preferences: prefs)) {
    return UpdateCheckResult.skipped(latestVersion: latestVersion);
  }

  if (result.status == UpdateCheckStatus.updateAvailable &&
      context.mounted &&
      result.apkUrl != null) {
    unawaited(_showUpdateDialog(context, result));
  }
  return result;
}

Future<UpdateCheckResult> _checkCustomSource(
  http.Client Function() createClient,
) async {
  final client = createClient();
  try {
    final response = await client
        .get(Uri.parse(customReleasesJson))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      return const UpdateCheckResult.failed();
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return const UpdateCheckResult.failed();
    }
    final result = parseCustomReleaseCheck(decoded, appVersion);
    if (result == null) return const UpdateCheckResult.failed();
    if (result.status == UpdateCheckStatus.upToDate && kDebugMode) {
      debugPrint('Custom source check: App is up to date.');
    }
    return result;
  } catch (e) {
    if (kDebugMode) print('Custom source update check failed: $e');
    return const UpdateCheckResult.failed();
  } finally {
    client.close();
  }
}

Future<UpdateCheckResult> _checkGitHubSource(
  http.Client Function() createClient,
) async {
  final client = createClient();
  try {
    final response = await client
        .get(
          Uri.parse(
            'https://api.github.com/repos/$repoOwner/$repoName/releases/latest',
          ),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      return const UpdateCheckResult.failed();
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return const UpdateCheckResult.failed();
    }
    return parseGitHubReleaseCheck(decoded, appVersion);
  } catch (e) {
    if (kDebugMode) {
      print('GitHub update fallback check failed: $e');
    }
    return const UpdateCheckResult.failed();
  } finally {
    client.close();
  }
}

Future<void> _showUpdateDialog(
  BuildContext context,
  UpdateCheckResult result,
) async {
  final loc = AppLocalizations.of(context)!;
  final latestVersion = result.latestVersion!;
  await showDndDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final p = DndPalette.of(dialogContext);
      return DndDialog(
        title: loc.updateAvailableTitle,
        subtitle: 'v$latestVersion',
        iconAsset: DndIcons.star,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.updateAvailableContent(latestVersion, appVersion),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.5,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              loc.updateSkipNote(latestVersion),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.45,
                color: p.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              unawaited(skipUpdateVersion(latestVersion));
              Navigator.of(dialogContext).pop();
            },
            child: Text(loc.updateNotNow),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(
                _downloadAndInstallApk(
                  context,
                  result.apkUrl!,
                  result.checksumUrl,
                ),
              );
            },
            child: Text(loc.update),
          ),
        ],
      );
    },
  );
}

Future<String?> _getInstallerPackageName() async {
  try {
    final res = await _installerChannel.invokeMethod('getInstallerPackage');
    if (res == null) return null;
    final installer = res as String;
    if (installer.isEmpty) return null;
    return installer;
  } catch (e) {
    if (kDebugMode) print('Failed to get installer package: $e');
    return null;
  }
}

bool isNewerVersion(String latest, String current) =>
    compareAppVersions(latest, current) > 0;

/// Snapshot of an in-progress APK download.
@immutable
class DownloadProgress {
  final int receivedBytes;
  final int? totalBytes;

  const DownloadProgress({required this.receivedBytes, this.totalBytes});

  /// Clamped 0..1 progress, or null when total size is unknown.
  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0).toDouble();
  }

  /// Whole-number percentage clamped 0..100, or null when total is unknown.
  int? get percent {
    final value = fraction;
    if (value == null) return null;
    return (value * 100).round().clamp(0, 100);
  }
}

String formatDownloadSize(int bytes) {
  const int kb = 1024;
  const int mb = kb * 1024;
  const int gb = mb * 1024;
  if (bytes < kb) return '$bytes B';
  if (bytes < mb) return '${(bytes / kb).toStringAsFixed(1)} KB';
  if (bytes < gb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  return '${(bytes / gb).toStringAsFixed(1)} GB';
}

class UpdateDownloadDialogContent extends StatelessWidget {
  final DownloadProgress progress;
  final AppLocalizations loc;
  final bool verifying;

  const UpdateDownloadDialogContent({
    super.key,
    required this.progress,
    required this.loc,
    this.verifying = false,
  });

  @override
  Widget build(BuildContext context) {
    if (verifying) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const DndCircularProgressIndicator(size: DndSpinnerSize.large),
          const SizedBox(height: 16),
          Text(loc.updateVerifying, textAlign: TextAlign.center),
        ],
      );
    }
    final fraction = progress.fraction;
    final percent = progress.percent;
    final received = formatDownloadSize(progress.receivedBytes);
    final progressText = fraction == null || percent == null
        ? loc.downloadProgressUnknown(received)
        : loc.downloadProgress(
            received,
            formatDownloadSize(progress.totalBytes!),
            percent.toString(),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const DndCircularProgressIndicator(size: DndSpinnerSize.large),
        const SizedBox(height: 16),
        Text(progressText, textAlign: TextAlign.center),
      ],
    );
  }
}

http.Request buildApkDownloadRequest(String url) {
  final request = http.Request('GET', Uri.parse(url));
  // The release site is fronted by Cloudflare and serves APKs as text/plain.
  // Requesting identity avoids Brotli/gzip recompression and keeps Content-Length
  // available so the updater can show determinate byte progress.
  request.headers['Accept-Encoding'] = 'identity';
  return request;
}

class _UpdateVerificationException implements Exception {
  const _UpdateVerificationException();
}

class _DownloadCancelledException implements Exception {
  const _DownloadCancelledException();
}

Future<void> _downloadAndInstallApk(
  BuildContext context,
  String url,
  String? checksumUrl,
) async {
  final dir = await getExternalStorageDirectory();
  final filePath = '${dir!.path}/update.apk';
  final file = File(filePath);

  var progress = const DownloadProgress(receivedBytes: 0);
  var verifying = false;
  var cancelled = false;
  StateSetter? setDialogState;
  var dialogOpen = false;
  final client = http.Client();

  void refreshDialog() {
    if (dialogOpen && setDialogState != null) {
      setDialogState!(() {});
    }
  }

  void updateProgress(DownloadProgress next) {
    progress = next;
    refreshDialog();
  }

  void setVerifying(bool value) {
    verifying = value;
    refreshDialog();
  }

  void closeUpdateDialog() {
    if (!dialogOpen) return;
    dialogOpen = false;
    setDialogState = null;
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  void cancelDownload() {
    cancelled = true;
    closeUpdateDialog();
    client.close();
  }

  if (context.mounted) {
    final loc = AppLocalizations.of(context)!;
    dialogOpen = true;
    unawaited(
      showDndDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: StatefulBuilder(
            builder: (_, setState) {
              setDialogState = setState;
              return DndDialog(
                title: loc.downloadingTitle,
                iconAsset: DndIcons.time,
                showCloseButton: false,
                content: UpdateDownloadDialogContent(
                  progress: progress,
                  loc: loc,
                  verifying: verifying,
                ),
                actions: [
                  TextButton(
                    onPressed: cancelDownload,
                    child: Text(loc.cancel),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  IOSink? sink;
  var verified = false;
  try {
    final response = await client
        .send(buildApkDownloadRequest(url))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      throw HttpException('Download failed with status ${response.statusCode}');
    }

    final contentLength = response.contentLength;
    final totalBytes = contentLength != null && contentLength > 0
        ? contentLength
        : null;
    updateProgress(DownloadProgress(receivedBytes: 0, totalBytes: totalBytes));

    var receivedBytes = 0;
    sink = file.openWrite();
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 30),
    )) {
      if (cancelled) throw const _DownloadCancelledException();
      sink.add(chunk);
      receivedBytes += chunk.length;
      updateProgress(
        DownloadProgress(receivedBytes: receivedBytes, totalBytes: totalBytes),
      );
    }
    await sink.flush();
    await sink.close();
    sink = null;
    if (cancelled) throw const _DownloadCancelledException();

    setVerifying(true);
    if (checksumUrl == null || checksumUrl.isEmpty) {
      throw const _UpdateVerificationException();
    }
    final sumsResponse = await client
        .get(Uri.parse(checksumUrl))
        .timeout(const Duration(seconds: 15));
    if (sumsResponse.statusCode != 200) {
      throw const _UpdateVerificationException();
    }
    final expected = checksumForApk(
      utf8.decode(sumsResponse.bodyBytes, allowMalformed: true),
      apkFileNameFromUrl(url),
    );
    if (expected == null) {
      throw const _UpdateVerificationException();
    }
    final actual = (await sha256.bind(file.openRead()).first).toString();
    if (cancelled) throw const _DownloadCancelledException();
    if (actual.toLowerCase() != expected) {
      throw const _UpdateVerificationException();
    }
    verified = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pending_apk_cleanup', filePath);

    closeUpdateDialog();

    await _installerChannel.invokeMethod('installApk', {'apkPath': filePath});
  } catch (e) {
    try {
      await sink?.close();
    } catch (_) {}
    sink = null;
    if (!verified) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }

    closeUpdateDialog();

    if (cancelled || e is _DownloadCancelledException) return;
    if (!context.mounted) return;

    final loc = AppLocalizations.of(context)!;

    if (e.toString().contains('INSTALL_FAILED_PERMISSION_DENIED')) {
      if (context.mounted) {
        showDndDialog<void>(
          context: context,
          builder: (dialogContext) => DndDialog(
            title: loc.installPermissionTitle,
            iconAsset: DndIcons.hazard,
            content: Text(loc.installPermissionContent),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.cancel),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  openAppSettings();
                },
                child: Text(loc.openSettings),
              ),
            ],
          ),
        );
      }
    } else {
      if (context.mounted) {
        final content = e is _UpdateVerificationException
            ? loc.updateVerificationFailed
            : loc.updateFailedContent;
        showDndDialog<void>(
          context: context,
          builder: (dialogContext) => DndDialog(
            title: loc.updateFailedTitle,
            iconAsset: DndIcons.hazard,
            content: Text(content),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.ok),
              ),
            ],
          ),
        );
      }
    }
  } finally {
    client.close();
  }
}

Future<void> cleanupPendingApk() async {
  final prefs = await SharedPreferences.getInstance();
  final apkPath = prefs.getString('pending_apk_cleanup');

  if (apkPath != null) {
    final file = File(apkPath);
    if (await file.exists()) {
      try {
        await file.delete();
        if (kDebugMode) print("Old APK file deleted.");
      } catch (e) {
        if (kDebugMode) print("Failed to delete old APK file: $e");
      }
    }
    await prefs.remove('pending_apk_cleanup');
  }
}
