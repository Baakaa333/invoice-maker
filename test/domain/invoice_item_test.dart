import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceItem.calculated', () {
    test('calculates and rounds lineTotal to 2 decimal places', () {
      final item = InvoiceItem.calculated(
        description: '300 GSM Art Card',
        quantity: 3,
        unitPrice: 19.995,
      );

      expect(item.lineTotal, 59.99);
    });

    test('clamps negative quantity and unitPrice to zero', () {
      final item = InvoiceItem.calculated(
        description: 'Invalid entry',
        quantity: -5,
        unitPrice: -10,
      );

      expect(item.quantity, 0.0);
      expect(item.unitPrice, 0.0);
      expect(item.lineTotal, 0.0);
    });

    test('recalculates lineTotal on copyWith when quantity changes', () {
      final item = InvoiceItem.calculated(
        description: 'Kraft Roll',
        quantity: 2,
        unitPrice: 150.0,
      );
      final updated = item.copyWith(quantity: 4);

      expect(updated.lineTotal, 600.0);
    });
  });
}
