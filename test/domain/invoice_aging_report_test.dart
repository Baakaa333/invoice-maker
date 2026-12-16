import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/invoice_aging_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceAgingReport', () {
    test('classifies unpaid invoices into aging intervals and skips paid ones', () {
      final asOf = DateTime(2026, 12, 16);
      final invoices = [
        Invoice(
          invoiceNumber: 'INV-1',
          clientId: 1,
          issueDate: DateTime(2026, 12, 10),
          dueDate: DateTime(2026, 12, 20),
          subtotal: 100,
          grandTotal: 100,
        ),
        Invoice(
          invoiceNumber: 'INV-2',
          clientId: 1,
          issueDate: DateTime(2026, 11, 15),
          dueDate: DateTime(2026, 12, 1),
          subtotal: 250,
          grandTotal: 250,
        ),
        Invoice(
          invoiceNumber: 'INV-3',
          clientId: 1,
          issueDate: DateTime(2026, 8, 1),
          dueDate: DateTime(2026, 8, 15),
          subtotal: 600,
          grandTotal: 600,
        ),
        Invoice(
          invoiceNumber: 'INV-4',
          clientId: 1,
          issueDate: DateTime(2026, 8, 1),
          dueDate: DateTime(2026, 8, 15),
          subtotal: 900,
          grandTotal: 900,
          status: InvoiceStatus.paid,
        ),
      ];

      final report = InvoiceAgingReport.generate(invoices, asOf: asOf);
      expect(report.current, 100);
      expect(report.days1To30, 250);
      expect(report.daysOver90, 600);
      expect(report.totalOutstanding, 950);
    });
  });
}