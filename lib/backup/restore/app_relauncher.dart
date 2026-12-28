import 'dart:io';

import 'package:restart_app/restart_app.dart';

/// Starts a fresh application process so a staged restore is applied before
/// any database or preference is opened.
abstract interface class AppRelauncher {
  /// Returns false when the current platform cannot relaunch automatically.
  Future<bool> relaunch();
}

class PlatformAppRelauncher implements AppRelauncher {
  @override
  Future<bool> relaunch() async {
    if (!Platform.isAndroid && !Platform.isWindows) return false;
    try {
      final result = await Restart.restartApp(
        mode: Platform.isAndroid
            ? RestartMode.process
            : RestartMode.platformDefault,
      );
      return result.success;
    } catch (_) {
      return false;
    }
  }
}
