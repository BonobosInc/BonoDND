import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/configs/changelog.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/views/whats_new_page.dart';

/// Stores the last app version for which startup What's New handling ran.
const String whatsNewLastVersionKey = 'whats_new_last_version';

/// Result of evaluating whether What's New should be shown at startup.
class WhatsNewEvaluation {
  final bool shouldPersistVersion;
  final ChangelogRelease? releaseToShow;

  const WhatsNewEvaluation({
    required this.shouldPersistVersion,
    this.releaseToShow,
  });
}

/// Decides whether to show release notes for [currentVersion].
///
/// - Missing stored version: existing installs are treated as upgrades and
///   may see notes; fresh installs only store their baseline version.
/// - Newer current version: show notes if a release exists and store version.
/// - Same or downgraded version: do nothing (keep any newer stored version so
///   re-upgrading does not repeat old notes).
WhatsNewEvaluation evaluateWhatsNew({
  required String? storedVersion,
  required String currentVersion,
  required bool hasExistingInstall,
  ChangelogRelease? release,
}) {
  if (storedVersion == null) {
    if (hasExistingInstall) {
      return WhatsNewEvaluation(
        shouldPersistVersion: true,
        releaseToShow: release,
      );
    }
    return const WhatsNewEvaluation(
      shouldPersistVersion: true,
      releaseToShow: null,
    );
  }

  if (compareAppVersions(currentVersion, storedVersion) > 0) {
    return WhatsNewEvaluation(
      shouldPersistVersion: true,
      releaseToShow: release,
    );
  }

  return const WhatsNewEvaluation(
    shouldPersistVersion: false,
    releaseToShow: null,
  );
}

/// Checks for update release notes and presents them at most once per version.
///
/// Never throws: persistence or navigation problems must not block app startup.
Future<void> showWhatsNewIfNeeded(
  NavigatorState navigator, {
  String currentVersion = appVersion,
  required bool hasExistingInstall,
  SharedPreferences? preferences,
  ChangelogRelease? Function(String version)? releaseLookup,
}) async {
  try {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final storedVersion = prefs.getString(whatsNewLastVersionKey);
    final lookup = releaseLookup ?? changelogForVersion;
    final release = lookup(currentVersion);
    final evaluation = evaluateWhatsNew(
      storedVersion: storedVersion,
      currentVersion: currentVersion,
      hasExistingInstall: hasExistingInstall,
      release: release,
    );

    Future<void> persistVersion() async {
      if (!evaluation.shouldPersistVersion) return;
      try {
        await prefs.setString(whatsNewLastVersionKey, currentVersion);
      } catch (_) {
        // Preference failures are non-fatal; still present the release.
      }
    }

    final releaseToShow = evaluation.releaseToShow;
    if (releaseToShow == null || !navigator.mounted) {
      await persistVersion();
      return;
    }

    // Mark the version as seen only after the page is dismissed so an app
    // killed mid-read shows the release notes again on next launch.
    await navigator.push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => WhatsNewPage(release: releaseToShow),
      ),
    );
    await persistVersion();
  } catch (_) {
    // Changelog failures must never block app startup.
  }
}
