/// Compile-time feature switch for native cloud providers.
///
/// Native cloud providers are intentionally dormant for now. The Google Drive
/// implementation and tests remain in the codebase for a future release, but
/// no build flag can expose them in the current product. Folder/SAF
/// destinations are independent of this switch.
class CloudFeatureFlags {
  CloudFeatureFlags._();

  static const bool enabled = false;
}
