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
            productId: item.productId,
            description: item.description,
            unit: item.unit,
            quantity: item.quantity,
            unitPrice: item.unitPrice,
            itemDiscount: item.itemDiscount,
            imageUrl: item.imageUrl,
          ),
        )
        .toList();

    final totals = InvoiceTotals.calculate(
      items: clonedItems,
      taxRate: source.taxRate,
      discount: source.discount,
      shippingCharge: source.shippingCharge,
    );

    return Invoice(
      invoiceNumber: nextInvoiceNumber,
      docType: source.docType,
      clientId: source.clientId,
      clientName: source.clientName,
      issueDate: normalizedIssue,
      dueDate: resolvedDue,
      subtotal: totals.subtotal,
      taxRate: totals.taxRate,
      taxAmount: totals.taxAmount,
      discount: totals.discount,
      shippingCharge: totals.shippingCharge,
      grandTotal: totals.grandTotal,
      paidAmount: 0.0,
      vatEnabled: source.vatEnabled,
      template: source.template,
      status: InvoiceStatus.sent,
      notes: source.notes,
      items: clonedItems,
    );
  }
}
