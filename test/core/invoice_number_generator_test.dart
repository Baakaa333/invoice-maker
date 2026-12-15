import 'package:arish_craft_invoice/core/utils/invoice_number_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceNumberGenerator', () {
    test('formats padded invoice numbers with optional fiscal year', () {
      expect(InvoiceNumberGenerator.format(prefix: 'inv', sequence: 12), 'INV-0012');
      expect(
        InvoiceNumberGenerator.format(prefix: 'AC', sequence: 7, year: 2026),
        'AC-2026-0007',
      );
    });

    test('extracts trailing sequence integers safely', () {
      expect(InvoiceNumberGenerator.extractTrailingSequence('INV-2026-0042'), 42);
      expect(InvoiceNumberGenerator.extractTrailingSequence('NO-DIGITS'), isNull);
    });
  });
}