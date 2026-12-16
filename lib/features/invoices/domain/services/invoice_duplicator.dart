import '../entities/invoice.dart';
import '../entities/invoice_item.dart';

class InvoiceDuplicator {
  const InvoiceDuplicator._();

  static Invoice duplicate(
    Invoice source, {
    required String nextInvoiceNumber,
    required DateTime issueDate,
    DateTime? dueDate,
  }) {
    final originalTermDays = source.dueDate.difference(source.issueDate).inDays;
    final safeTermDays = originalTermDays < 0 ? 0 : originalTermDays;
    final normalizedIssue =
        DateTime(issueDate.year, issueDate.month, issueDate.day);
    final resolvedDue =
        dueDate ?? normalizedIssue.add(Duration(days: safeTermDays));

    final clonedItems = source.items
        .map(
          (item) => InvoiceItem.calculated(
            description: item.description,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
          ),
        )
        .toList();

    final totals = InvoiceTotals.calculate(
      items: clonedItems,
      taxRate: source.taxRate,
      discount: source.discount,
    );

    return Invoice(
      invoiceNumber: nextInvoiceNumber,
      clientId: source.clientId,
      clientName: source.clientName,
      issueDate: normalizedIssue,
      dueDate: resolvedDue,
      subtotal: totals.subtotal,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      discount: totals.discount,
      grandTotal: totals.grandTotal,
      status: InvoiceStatus.unpaid,
      notes: source.notes,
      items: clonedItems,
    );
  }
}