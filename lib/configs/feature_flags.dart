/// Compile-time feature flags.
///
/// Override values at build/run time with `--dart-define`, for example:
/// `flutter run --dart-define=ENABLE_FOUNDRY_VTT=true`.
library;

/// Shows the Foundry VTT integration ("Join Foundry VTT") in the Session Lobby.
///
/// Hidden by default while the integration is not ready for general use.
const bool kEnableFoundryVtt = bool.fromEnvironment(
  'ENABLE_FOUNDRY_VTT',
  defaultValue: false,
);
