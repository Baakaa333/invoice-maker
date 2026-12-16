import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/services/invoice_csv_exporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InvoiceCsvExporter', () {
    test('renders header row and quotes fields containing commas', () {
      final csv = InvoiceCsvExporter.export([
        Invoice(
          invoiceNumber: 'INV-0200',
          clientId: 3,
          clientName: 'Kathmandu Paper, Co.',
          issueDate: DateTime(2026, 12, 15),
          dueDate: DateTime(2026, 12, 30),
          subtotal: 1000,
          discount: 50,
          taxRate: 13,
          taxAmount: 123.5,
          grandTotal: 1073.5,
          status: InvoiceStatus.unpaid,
        ),
      ]);

      final lines = csv.trim().split('\n');
      expect(lines.length, 2);
      expect(lines.first, startsWith('Invoice Number,Client Name,'));
      expect(lines.last, contains('"Kathmandu Paper, Co."'));
      expect(lines.last, endsWith('1073.50'));
    });
  });
}