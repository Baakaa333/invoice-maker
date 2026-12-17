import '../entities/invoice.dart';

enum InvoiceSortField {
  issueDateDesc,
  dueDateAsc,
  amountDesc,
  amountAsc,
  invoiceNumberAsc,
}

class InvoiceSorter {
  const InvoiceSorter._();

  static List<Invoice> sort(
    Iterable<Invoice> invoices, {
    InvoiceSortField by = InvoiceSortField.issueDateDesc,
  }) {
    final copy = invoices.toList();
    copy.sort((a, b) {
      switch (by) {
        case InvoiceSortField.issueDateDesc:
          return b.issueDate.compareTo(a.issueDate);
        case InvoiceSortField.dueDateAsc:
          return a.dueDate.compareTo(b.dueDate);
        case InvoiceSortField.amountDesc:
          return b.grandTotal.compareTo(a.grandTotal);
        case InvoiceSortField.amountAsc:
          return a.grandTotal.compareTo(b.grandTotal);
        case InvoiceSortField.invoiceNumberAsc:
          return a.invoiceNumber.compareTo(b.invoiceNumber);
      }
    });
    return copy;
  }
}