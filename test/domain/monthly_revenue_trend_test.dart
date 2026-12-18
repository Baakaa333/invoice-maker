import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/monthly_revenue_trend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonthlyRevenueTrend', () {
    test('groups invoices by YYYY-MM in ascending chronological order', () {
      final points = MonthlyRevenueTrend.build([
        Invoice(
          invoiceNumber: 'INV-2',
          clientId: 1,
          issueDate: DateTime(2026, 12, 5),
          dueDate: DateTime(2026, 12, 20),
          subtotal: 400,
          grandTotal: 400,
          status: InvoiceStatus.paid,
        ),
        Invoice(
          invoiceNumber: 'INV-1',
          clientId: 1,
          issueDate: DateTime(2026, 11, 10),
          dueDate: DateTime(2026, 11, 25),
          subtotal: 250,
          grandTotal: 250,
        ),
      ]);

      expect(points.length, 2);
      expect(points.first.yearMonthKey, '2026-11');
      expect(points.first.collectedTotal, 0);
      expect(points.last.yearMonthKey, '2026-12');
      expect(points.last.collectedTotal, 400);
    });
  });
}