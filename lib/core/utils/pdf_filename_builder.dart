class PdfFilenameBuilder {
  const PdfFilenameBuilder._();

  static String build({
    required String invoiceNumber,
    String? clientName,
  }) {
    final safeInvoice = _sanitizeSegment(invoiceNumber, fallback: 'invoice');
    final safeClient =
        clientName == null ? '' : _sanitizeSegment(clientName, fallback: '');

    if (safeClient.isEmpty) {
      return '$safeInvoice.pdf';
    }
    return '${safeInvoice}_$safeClient.pdf';
  }

  static String _sanitizeSegment(String raw, {required String fallback}) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return cleaned.isEmpty ? fallback : cleaned;
  }
}