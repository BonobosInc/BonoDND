/// Compile-time feature switch for native cloud providers.
///
/// Native providers are disabled unless the release build explicitly passes
/// `--dart-define=CLOUD_BACKUP_ENABLED=true` and the provider's public client
/// ID is configured. Folder/SAF destinations are independent of this switch.
class CloudFeatureFlags {
  CloudFeatureFlags._();

  static const bool enabled = bool.fromEnvironment(
    'CLOUD_BACKUP_ENABLED',
    defaultValue: false,
  );
}
