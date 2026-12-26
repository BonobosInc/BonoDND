const String appVersion = "4.14.0";

/// Compares dotted app versions such as `4.7.0` and `4.10.1`.
///
/// Missing numeric segments are treated as zero.
int compareAppVersions(String a, String b) {
  final aParts = a.split('.').map((part) => int.tryParse(part) ?? 0).toList();
  final bParts = b.split('.').map((part) => int.tryParse(part) ?? 0).toList();
  final length = aParts.length > bParts.length ? aParts.length : bParts.length;
  for (var i = 0; i < length; i++) {
    final aPart = i < aParts.length ? aParts[i] : 0;
    final bPart = i < bParts.length ? bParts[i] : 0;
    if (aPart != bPart) return aPart.compareTo(bPart);
  }
  return 0;
}
