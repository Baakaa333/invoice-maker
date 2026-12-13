import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceTotals.calculate', () {
    test('computes subtotal, discount, taxAmount, and grandTotal accurately', () {
      final items = [
        InvoiceItem.calculated(
          description: 'Brochure Printing',
          quantity: 10,
          unitPrice: 100.0,
        ),
        InvoiceItem.calculated(
          description: 'Lamination',
          quantity: 5,
          unitPrice: 40.0,
        ),
      ];

      final totals = InvoiceTotals.calculate(
        items: items,
        discount: 200.0,
        taxRate: 13.0,
      );

      expect(totals.subtotal, 1200.0);
      expect(totals.discount, 200.0);
      expect(totals.taxAmount, 130.0);
      expect(totals.grandTotal, 1130.0);
    });

    test('clamps taxable base at zero when discount exceeds subtotal', () {
      final items = [
        InvoiceItem.calculated(
          description: 'Sample Pack',
          quantity: 1,
          unitPrice: 50.0,
        ),
      ];

      final totals = InvoiceTotals.calculate(
        items: items,
        discount: 100.0,
        taxRate: 10.0,
      );

      expect(totals.subtotal, 50.0);
      expect(totals.taxAmount, 0.0);
      expect(totals.grandTotal, 0.0);
    });
  });
}
