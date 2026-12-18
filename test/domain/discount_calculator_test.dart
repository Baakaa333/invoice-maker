import 'package:arish_craft_invoice/features/invoices/domain/services/discount_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceDiscountCalculator', () {
    test('computes percentage discounts and clamps flat discounts to subtotal', () {
      expect(
        InvoiceDiscountCalculator.resolveAmount(
          subtotal: 800,
          type: InvoiceDiscountType.percentage,
          value: 12.5,
        ),
        100.0,
      );
      expect(
        InvoiceDiscountCalculator.resolveAmount(
          subtotal: 500,
          type: InvoiceDiscountType.flat,
          value: 750,
        ),
        500.0,
      );
    });
  });
}