import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:dnd/configs/version.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/widgets/dnd_components.dart';

const String repoOwner = 'BonobosInc';
const String repoName = 'dnd';
const String customBaseUrl = 'https://dnd.bonodnd.de';
const String customReleasesJson = '$customBaseUrl/data/releases.json';
const bool updateChecksEnabled = bool.fromEnvironment('CHECK_UPDATES', defaultValue: true);
const MethodChannel _installerChannel = MethodChannel('com.bonobo.dnd/installer');

Future<void> checkForUpdate(BuildContext context, {bool forceCheck = false}) async {
  if (!Platform.isAndroid) return;

  if (!updateChecksEnabled) {
    if (kDebugMode) print('Update checks disabled via dart-define.');
    return;
  }

  // Throttling logic
  final prefs = await SharedPreferences.getInstance();
  final lastChecked = prefs.getInt('last_checked_timestamp') ?? 0;
  final now = DateTime.now().millisecondsSinceEpoch;

  if (!forceCheck && (now - lastChecked) < (12 * 60 * 60 * 1000)) {
    if (kDebugMode) print('Skipping automatic update check (last check < 12h).');
    return;
  }

  // If the app was installed from the Play Store, skip update checks.
  try {
    final installer = await _getInstallerPackageName();
    if (installer != null && installer.contains('com.android.vending')) {
      if (kDebugMode) print('Skipping update check (Play Store install): $installer');
      return;
    }
  } catch (e) {
    if (kDebugMode) print('Installer check failed: $e');
  }

  // Update timestamp upon initiating the check
  await prefs.setInt('last_checked_timestamp', now);

  bool primaryCheckSuccess = false;

  // 1. Primary Check: Custom Webpage
  try {
    final response = await http.get(Uri.parse(customReleasesJson)).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final List releases = data['releases'] ?? [];
      
      if (releases.isNotEmpty) {
        // Assume the last one is the latest
        final latestRelease = releases.last;
        final latestVersion = latestRelease['version']?.toString();
        final artifacts = latestRelease['artifacts'] as Map?;
        final apkRelativePath = artifacts?['android_apk']?.toString();

        if (latestVersion != null &&
            isNewerVersion(latestVersion, appVersion) &&
            apkRelativePath != null) {
          final apkUrl = '$customBaseUrl/$apkRelativePath';
          if (context.mounted) {
            _showUpdateDialog(context, latestVersion, apkUrl);
          }
          primaryCheckSuccess = true;
        } else {
          // Check successful, but no new version
          primaryCheckSuccess = true;
          if (kDebugMode) print('Custom source check: App is up to date.');
        }
      }
    }
  } catch (e) {
    if (kDebugMode) print('Custom source update check failed: $e');
  }

  if (primaryCheckSuccess) return;

  // 2. Fallback: GitHub Releases
  try {
    final response = await http.get(Uri.parse(
        'https://api.github.com/repos/$repoOwner/$repoName/releases/latest')).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final latestVersion = data['tag_name']?.toString().replaceFirst('v', '');
      final apkAsset = (data['assets'] as List)
          .firstWhere((a) => a['name'].toString().endsWith('.apk'), orElse: () => null);

      if (latestVersion != null &&
          isNewerVersion(latestVersion, appVersion) &&
          apkAsset != null) {
        final apkUrl = apkAsset['browser_download_url'];

        if (context.mounted) {
          _showUpdateDialog(context, latestVersion, apkUrl);
        }
      }
    }
  } catch (e) {
    if (kDebugMode) {
      print('GitHub update fallback check failed: $e');
    }
  }
}

void _showUpdateDialog(BuildContext context, String latestVersion, String apkUrl) {
  final loc = AppLocalizations.of(context)!;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(loc.updateAvailableTitle),
      content: Text(
        loc.updateAvailableContent(latestVersion, appVersion),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
          },
          child: Text(loc.skip),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            _downloadAndInstallApk(context, apkUrl);
          },
          child: Text(loc.update),
        ),
      ],
    ),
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

bool isNewerVersion(String latest, String current) {
  final latestParts = latest.split('.').map(int.parse).toList();
  final currentParts = current.split('.').map(int.parse).toList();

  for (int i = 0; i < latestParts.length; i++) {
    if (latestParts[i] > currentParts[i]) return true;
    if (latestParts[i] < currentParts[i]) return false;
  }

  return false;
}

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

  const UpdateDownloadDialogContent({
    super.key,
    required this.progress,
    required this.loc,
  });

  @override
  Widget build(BuildContext context) {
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
        DndCircularProgressIndicator(
          size: DndSpinnerSize.large,
          value: fraction,
        ),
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

Future<void> _downloadAndInstallApk(BuildContext context, String url) async {
  final dir = await getExternalStorageDirectory();
  final filePath = '${dir!.path}/update.apk';
  final file = File(filePath);

  var progress = const DownloadProgress(receivedBytes: 0);
  StateSetter? setDialogState;
  var dialogOpen = false;

  void updateProgress(DownloadProgress next) {
    progress = next;
    if (dialogOpen && setDialogState != null) {
      setDialogState!(() {});
    }
  }

  void closeUpdateDialog() {
    if (!dialogOpen) return;
    dialogOpen = false;
    setDialogState = null;
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  if (context.mounted) {
    final loc = AppLocalizations.of(context)!;
    dialogOpen = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(loc.downloadingTitle),
          content: StatefulBuilder(
            builder: (_, setState) {
              setDialogState = setState;
              return UpdateDownloadDialogContent(progress: progress, loc: loc);
            },
          ),
        ),
      ),
    );
  }

  final client = http.Client();
  IOSink? sink;
  var downloadCompleted = false;
  try {
    final response = await client.send(buildApkDownloadRequest(url));
    if (response.statusCode != 200) {
      await response.stream.drain<void>();
      throw HttpException('Download failed with status ${response.statusCode}');
    }

    final contentLength = response.contentLength;
    final totalBytes =
        contentLength != null && contentLength > 0 ? contentLength : null;
    updateProgress(DownloadProgress(receivedBytes: 0, totalBytes: totalBytes));

    var receivedBytes = 0;
    sink = file.openWrite();
    await for (final chunk in response.stream) {
      sink.add(chunk);
      receivedBytes += chunk.length;
      updateProgress(
        DownloadProgress(receivedBytes: receivedBytes, totalBytes: totalBytes),
      );
    }
    await sink.flush();
    await sink.close();
    sink = null;
    downloadCompleted = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pending_apk_cleanup', filePath);

    closeUpdateDialog();

    await _installerChannel.invokeMethod('installApk', {'apkPath': filePath});
  } catch (e) {
    try {
      await sink?.close();
    } catch (_) {}
    sink = null;
    if (!downloadCompleted) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }

    closeUpdateDialog();

    if (!context.mounted) return;

    final loc = AppLocalizations.of(context)!;

    if (e.toString().contains("INSTALL_FAILED_PERMISSION_DENIED")) {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(loc.installPermissionTitle),
            content: Text(loc.installPermissionContent),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  openAppSettings();
                },
                child: Text(loc.openSettings),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.cancel),
              ),
            ],
          ),
        );
      }
    } else {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(loc.updateFailedTitle),
            content: Text(loc.updateFailedContent),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.ok),
              )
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
