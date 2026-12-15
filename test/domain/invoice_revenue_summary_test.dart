import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/invoice_revenue_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceRevenueSummary', () {
    test('buckets paid, pending, and overdue totals accurately', () {
      final ref = DateTime(2026, 12, 15);
      final list = [
        Invoice(
          invoiceNumber: 'INV-0001',
          clientId: 1,
          issueDate: DateTime(2026, 12, 1),
          dueDate: DateTime(2026, 12, 10),
          subtotal: 500,
          grandTotal: 500,
          status: InvoiceStatus.paid,
        ),
        Invoice(
          invoiceNumber: 'INV-0002',
          clientId: 1,
          issueDate: DateTime(2026, 12, 1),
          dueDate: DateTime(2026, 12, 10),
          subtotal: 300,
          grandTotal: 300,
          status: InvoiceStatus.unpaid,
        ),
        Invoice(
          invoiceNumber: 'INV-0003',
          clientId: 2,
          issueDate: DateTime(2026, 12, 12),
          dueDate: DateTime(2026, 12, 20),
          subtotal: 200,
          grandTotal: 200,
          status: InvoiceStatus.unpaid,
        ),
      ];

      final summary = InvoiceRevenueSummary.fromInvoices(list, referenceDate: ref);
      expect(summary.totalBilled, 1000);
      expect(summary.totalCollected, 500);
      expect(summary.totalOverdue, 300);
      expect(summary.totalPending, 200);
      expect(summary.paidCount, 1);
      expect(summary.overdueCount, 1);
      expect(summary.unpaidCount, 1);
      expect(summary.collectionRate, 50.0);
    });
  });
}