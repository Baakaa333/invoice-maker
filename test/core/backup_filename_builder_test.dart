import 'package:arish_craft_invoice/core/utils/backup_filename_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BackupFilenameBuilder', () {
    test('produces zero-padded sortable SQLite backup filenames', () {
      final name = BackupFilenameBuilder.build(DateTime(2026, 12, 18, 9, 5));
      expect(name, 'arish_invoice_backup_20261218_0905.db');
    });
  });
}