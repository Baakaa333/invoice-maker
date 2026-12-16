import '../../../../core/utils/formatters.dart';
import '../entities/invoice.dart';

class InvoiceCsvExporter {
  const InvoiceCsvExporter._();

  static const List<String> headers = [
    'Invoice Number',
    'Client Name',
    'Issue Date',
    'Due Date',
    'Status',
    'Subtotal',
    'Discount',
    'Tax Rate (%)',
    'Tax Amount',
    'Grand Total',
  ];

  static String export(Iterable<Invoice> invoices) {
    final buffer = StringBuffer()..writeln(headers.join(','));
    for (final inv in invoices) {
      final row = [
        _escape(inv.invoiceNumber),
        _escape(inv.clientName ?? ''),
        AppFormatters.isoDate(inv.issueDate),
        AppFormatters.isoDate(inv.dueDate),
        inv.status.dbValue,
        inv.subtotal.toStringAsFixed(2),
        inv.discount.toStringAsFixed(2),
        inv.taxRate.toStringAsFixed(2),
        inv.taxAmount.toStringAsFixed(2),
        inv.grandTotal.toStringAsFixed(2),
      ];
      buffer.writeln(row.join(','));
    }
    return buffer.toString();
  }

  static String _escape(String value) {
    final needsQuotes =
        value.contains(',') || value.contains('"') || value.contains('\n');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}