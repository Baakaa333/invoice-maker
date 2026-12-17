import 'package:arish_craft_invoice/features/clients/domain/services/client_billing_stats.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientBillingStats', () {
    test('aggregates invoices belonging only to target clientId', () {
      final invoices = [
        Invoice(
          invoiceNumber: 'INV-1',
          clientId: 10,
          issueDate: DateTime(2026, 12, 1),
          dueDate: DateTime(2026, 12, 10),
          subtotal: 500,
          grandTotal: 500,
          status: InvoiceStatus.paid,
        ),
        Invoice(
          invoiceNumber: 'INV-2',
          clientId: 10,
          issueDate: DateTime(2026, 12, 5),
          dueDate: DateTime(2026, 12, 20),
          subtotal: 300,
          grandTotal: 300,
          status: InvoiceStatus.unpaid,
        ),
        Invoice(
          invoiceNumber: 'INV-3',
          clientId: 99,
          issueDate: DateTime(2026, 12, 5),
          dueDate: DateTime(2026, 12, 20),
          subtotal: 1000,
          grandTotal: 1000,
        ),
      ];

      final stats = ClientBillingStats.forClient(10, invoices);
      expect(stats.invoiceCount, 2);
      expect(stats.lifetimeBilled, 800);
      expect(stats.outstandingBalance, 300);
      expect(stats.hasUnpaidBalance, isTrue);
    });
  });
}