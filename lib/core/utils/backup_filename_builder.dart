class BackupFilenameBuilder {
  const BackupFilenameBuilder._();

  static String build(DateTime timestamp, {String prefix = 'arish_invoice_backup'}) {
    final cleanPrefix = prefix
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_');
    final y = timestamp.year.toString().padLeft(4, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    return '${cleanPrefix}_$y$m${d}_$hh$mm.db';
  }
}