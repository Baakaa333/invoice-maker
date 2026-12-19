/// Converts an arbitrary invoice or client name into a safe filesystem token.
String sanitizeExportFilename(String raw, {String fallback = 'invoice'}) {
  final stripped = raw
      .trim()
      .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
      .replaceAll(RegExp(r'\s+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return stripped.isEmpty ? fallback : stripped;
}