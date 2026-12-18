import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/due_status_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DueStatusLabel', () {
    final base = Invoice(
      invoiceNumber: 'INV-10',
      clientId: 1,
      issueDate: DateTime(2026, 12, 1),
      dueDate: DateTime(2026, 12, 18),
      subtotal: 100,
      grandTotal: 100,
    );

    test('renders Due today, upcoming countdown, and overdue phrasing', () {
      expect(DueStatusLabel.format(base, referenceDate: DateTime(2026, 12, 18)), 'Due today');
      expect(DueStatusLabel.format(base, referenceDate: DateTime(2026, 12, 15)), 'Due in 3 days');
      expect(
        DueStatusLabel.format(base, referenceDate: DateTime(2026, 12, 20)),
        'Overdue by 2 days',
      );
    });
  });
}