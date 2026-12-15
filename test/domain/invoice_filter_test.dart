import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/invoice_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceFilter', () {
    final invoices = [
      Invoice(
        invoiceNumber: 'INV-0101',
        clientId: 1,
        clientName: 'Himalayan Traders',
        issueDate: DateTime(2026, 12, 1),
        dueDate: DateTime(2026, 12, 10),
        subtotal: 400,
        grandTotal: 400,
        status: InvoiceStatus.unpaid,
      ),
      Invoice(
        invoiceNumber: 'INV-0102',
        clientId: 2,
        clientName: 'Everest Studio',
        issueDate: DateTime(2026, 12, 5),
        dueDate: DateTime(2026, 12, 25),
        subtotal: 750,
        grandTotal: 750,
        status: InvoiceStatus.paid,
      ),
    ];

    test('filters by text query across invoice number and client name', () {
      final result = InvoiceFilter.apply(
        invoices,
        const InvoiceFilterCriteria(query: 'himalayan'),
      );
      expect(result.length, 1);
      expect(result.first.invoiceNumber, 'INV-0101');
    });

    test('treats past-due unpaid invoices as overdue when filtering', () {
      final overdue = InvoiceFilter.apply(
        invoices,
        const InvoiceFilterCriteria(status: InvoiceStatus.overdue),
        referenceDate: DateTime(2026, 12, 15),
      );
      expect(overdue.length, 1);
      expect(overdue.first.invoiceNumber, 'INV-0101');
    });
  });
}