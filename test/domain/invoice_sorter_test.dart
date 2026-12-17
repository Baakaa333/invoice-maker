import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/invoice_sorter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceSorter', () {
    final sample = [
      Invoice(
        invoiceNumber: 'INV-0002',
        clientId: 1,
        issueDate: DateTime(2026, 12, 10),
        dueDate: DateTime(2026, 12, 25),
        subtotal: 200,
        grandTotal: 200,
      ),
      Invoice(
        invoiceNumber: 'INV-0001',
        clientId: 1,
        issueDate: DateTime(2026, 12, 15),
        dueDate: DateTime(2026, 12, 18),
        subtotal: 950,
        grandTotal: 950,
      ),
    ];

    test('sorts by descending grandTotal and ascending dueDate', () {
      final byAmount = InvoiceSorter.sort(sample, by: InvoiceSortField.amountDesc);
      expect(byAmount.first.grandTotal, 950);

      final byDue = InvoiceSorter.sort(sample, by: InvoiceSortField.dueDateAsc);
      expect(byDue.first.invoiceNumber, 'INV-0001');
    });
  });
}