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
    builder: (_) => AlertDialog(
      title: Text(loc.updateAvailableTitle),
      content: Text(
        loc.updateAvailableContent(latestVersion, appVersion),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text(loc.skip),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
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

Future<void> _downloadAndInstallApk(BuildContext context, String url) async {
  final dir = await getExternalStorageDirectory();
  final filePath = '${dir!.path}/update.apk';
  final file = File(filePath);

  if (context.mounted) {
    final loc = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(loc.downloadingTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(loc.downloadingContent),
            ],
          ),
        ),
      ),
    );
  }

  try {
    final response = await http.get(Uri.parse(url));
    await file.writeAsBytes(response.bodyBytes);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pending_apk_cleanup', filePath);

    if (context.mounted) {
      Navigator.of(context).pop();
    }

    await _installerChannel.invokeMethod('installApk', {'apkPath': filePath});
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context).pop();
    }

    if (!context.mounted) return;

    final loc = AppLocalizations.of(context)!;

    if (e.toString().contains("INSTALL_FAILED_PERMISSION_DENIED")) {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(loc.installPermissionTitle),
            content: Text(loc.installPermissionContent),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  openAppSettings();
                },
                child: Text(loc.openSettings),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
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
          builder: (_) => AlertDialog(
            title: Text(loc.updateFailedTitle),
            content: Text(loc.updateFailedContent),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(loc.ok),
              )
            ],
          ),
        );
      }
    }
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
