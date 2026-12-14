import 'package:arish_craft_invoice/features/invoices/data/models/invoice_item_model.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceItemModel', () {
    test('throws StateError when persisting without invoice_id', () {
      final item = InvoiceItem.calculated(
        description: 'Unbound line',
        quantity: 2,
        unitPrice: 50,
      );
      final model = InvoiceItemModel.fromEntity(item);

      expect(() => model.toMap(), throwsStateError);
    });

    test('serializes valid invoice_id and round-trips through fromMap', () {
      final item = InvoiceItem.calculated(
        description: 'Gloss Lamination',
        quantity: 3,
        unitPrice: 75,
      );
      final model = InvoiceItemModel.fromEntity(item, overrideInvoiceId: 99);
      final map = model.toMap();

      expect(map['invoice_id'], 99);
      expect(map['line_total'], 225.0);

      final restored = InvoiceItemModel.fromMap(map).toEntity();
      expect(restored.description, 'Gloss Lamination');
      expect(restored.lineTotal, 225.0);
    });
  });
}
