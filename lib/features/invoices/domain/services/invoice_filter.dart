import '../entities/invoice.dart';
import '../entities/invoice_extensions.dart';

class InvoiceFilterCriteria {
  const InvoiceFilterCriteria({
    this.query = '',
    this.status,
    this.clientId,
  });

  final String query;
  final InvoiceStatus? status;
  final int? clientId;
}

class InvoiceFilter {
  const InvoiceFilter._();

  static List<Invoice> apply(
    Iterable<Invoice> invoices,
    InvoiceFilterCriteria criteria, {
    DateTime? referenceDate,
  }) {
    final normalizedQuery = criteria.query.trim().toLowerCase();
    final ref = referenceDate ?? DateTime.now();

    return invoices.where((invoice) {
      if (criteria.clientId != null && invoice.clientId != criteria.clientId) {
        return false;
      }

      if (criteria.status != null) {
        final effectiveStatus =
            (invoice.status == InvoiceStatus.unpaid && invoice.isOverdueAt(ref))
                ? InvoiceStatus.overdue
                : invoice.status;
        if (effectiveStatus != criteria.status) return false;
      }

      if (normalizedQuery.isNotEmpty) {
        final numberMatch =
            invoice.invoiceNumber.toLowerCase().contains(normalizedQuery);
        final clientMatch =
            (invoice.clientName ?? '').toLowerCase().contains(normalizedQuery);
        final notesMatch =
            (invoice.notes ?? '').toLowerCase().contains(normalizedQuery);
        if (!numberMatch && !clientMatch && !notesMatch) return false;
      }

      return true;
    }).toList();
  }
}