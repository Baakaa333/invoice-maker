import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_extensions.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceDomainExtensions', () {
    final sample = Invoice(
      invoiceNumber: 'INV-0005',
      clientId: 1,
      issueDate: DateTime(2026, 12, 1),
      dueDate: DateTime(2026, 12, 10),
      subtotal: 300,
      discount: 20,
      taxRate: 13,
      taxAmount: 36.4,
      grandTotal: 316.4,
      status: InvoiceStatus.unpaid,
      items: [
        InvoiceItem.calculated(description: 'A4 Paper', quantity: 2, unitPrice: 100),
        InvoiceItem.calculated(description: 'Envelopes', quantity: 4, unitPrice: 25),
      ],
    );

    test('computes itemCount, totalQuantity, hasDiscount, and hasTax', () {
      expect(sample.itemCount, 2);
      expect(sample.totalQuantity, 6.0);
      expect(sample.hasDiscount, isTrue);
      expect(sample.hasTax, isTrue);
    });

    test('detects overdue status relative to a reference date', () {
      expect(sample.isOverdueAt(DateTime(2026, 12, 14)), isTrue);
      expect(sample.isOverdueAt(DateTime(2026, 12, 10)), isFalse);
      expect(
        sample.copyWith(status: InvoiceStatus.paid).isOverdueAt(DateTime(2026, 12, 14)),
        isFalse,
      );
    });
  });
}
