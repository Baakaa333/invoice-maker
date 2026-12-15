class InvoiceNumberGenerator {
  const InvoiceNumberGenerator._();

  static String format({
    String prefix = 'INV',
    required int sequence,
    int padWidth = 4,
    int? year,
  }) {
    final cleanPrefix = prefix
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9-]'), '');
    final effectivePrefix = cleanPrefix.isEmpty ? 'INV' : cleanPrefix;
    final safeSeq = sequence < 1 ? 1 : sequence;
    final padded = safeSeq.toString().padLeft(padWidth, '0');
    if (year != null) {
      return '$effectivePrefix-$year-$padded';
    }
    return '$effectivePrefix-$padded';
  }

  static int? extractTrailingSequence(String invoiceNumber) {
    final match = RegExp(r'(\d+)$').firstMatch(invoiceNumber.trim());
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }
}