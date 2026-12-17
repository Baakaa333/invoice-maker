import 'package:arish_craft_invoice/features/invoices/domain/services/line_item_preset_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LineItemTemplate', () {
    test('converts template into calculated InvoiceItem with custom quantity', () {
      const tpl = LineItemTemplate(
        title: 'Custom Brand Logo Print',
        defaultUnitPrice: 450,
      );
      final item = tpl.toInvoiceItem(quantity: 3);
      expect(item.description, 'Custom Brand Logo Print');
      expect(item.quantity, 3);
      expect(item.total, 1350);
    });
  });
}