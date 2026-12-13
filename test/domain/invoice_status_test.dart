import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceStatus.fromDb', () {
    test('parses PAID, OVERDUE, and UNPAID case-insensitively', () {
      expect(InvoiceStatus.fromDb('PAID'), InvoiceStatus.paid);
      expect(InvoiceStatus.fromDb('paid'), InvoiceStatus.paid);
      expect(InvoiceStatus.fromDb('OVERDUE'), InvoiceStatus.overdue);
      expect(InvoiceStatus.fromDb('UNPAID'), InvoiceStatus.unpaid);
    });

    test('falls back to unpaid for unrecognized values', () {
      expect(InvoiceStatus.fromDb('UNKNOWN'), InvoiceStatus.unpaid);
    });
  });
}
