import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/invoice_duplicator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceDuplicator', () {
    test('clones line items, resets ID and status to unpaid, and preserves term days', () {
      final original = Invoice(
        id: 42,
        invoiceNumber: 'INV-0042',
        clientId: 7,
        clientName: 'Lalitpur Crafts',
        issueDate: DateTime(2026, 11, 1),
        dueDate: DateTime(2026, 11, 16),
        subtotal: 200,
        taxRate: 13,
        taxAmount: 26,
        grandTotal: 226,
        status: InvoiceStatus.paid,
        items: [
          InvoiceItem(
            id: 9,
            invoiceId: 42,
            description: 'Handmade Notebook',
            quantity: 2,
            unitPrice: 100,
            total: 200,
          ),
        ],
      );

      final cloned = InvoiceDuplicator.duplicate(
        original,
        nextInvoiceNumber: 'INV-0043',
        issueDate: DateTime(2026, 12, 16),
      );

      expect(cloned.id, isNull);
      expect(cloned.invoiceNumber, 'INV-0043');
      expect(cloned.status, InvoiceStatus.unpaid);
      expect(cloned.dueDate, DateTime(2026, 12, 31));
      expect(cloned.items.single.id, isNull);
      expect(cloned.grandTotal, 226);
    });
  });
}