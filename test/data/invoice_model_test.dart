import 'package:arish_craft_invoice/features/invoices/data/models/invoice_model.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceModel', () {
    test('serializes dates as YYYY-MM-DD and excludes joined client_name from toMap', () {
      final entity = Invoice(
        id: 12,
        invoiceNumber: 'INV-0012',
        clientId: 4,
        clientName: 'Joined Name',
        issueDate: DateTime(2026, 12, 13),
        dueDate: DateTime(2026, 12, 20),
        subtotal: 500.0,
        taxRate: 13.0,
        taxAmount: 65.0,
        discount: 0.0,
        grandTotal: 565.0,
        status: InvoiceStatus.unpaid,
        notes: 'Net 7',
        items: [
          InvoiceItem.calculated(
            description: 'Cardstock',
            quantity: 5,
            unitPrice: 100.0,
          ),
        ],
      );

      final model = InvoiceModel.fromEntity(entity);
      final map = model.toMap();

      expect(map.containsKey('client_name'), isFalse);
      expect(map['issue_date'], '2026-12-13');
      expect(map['due_date'], '2026-12-20');
      expect(map['status'], 'UNPAID');
      expect(model.items.single.invoiceId, 12);
    });
  });
}
