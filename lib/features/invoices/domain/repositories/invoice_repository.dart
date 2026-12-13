import '../entities/invoice.dart';

abstract class InvoiceRepository {
  /// Synchronizes any `UNPAID` invoices whose `due_date` has passed to `OVERDUE`,
  /// then returns invoices ordered newest first.
  Future<List<Invoice>> getAllInvoices({
    InvoiceStatus? statusFilter,
    String? searchQuery,
    int? clientId,
  });

  /// Returns a single [Invoice] with its [Invoice.items] and joined client name.
  Future<Invoice?> getInvoiceById(int id);

  /// Queries the last invoice ID in SQLite and generates the next sequential
  /// number (`INV-0001`, `INV-0002`, etc.).
  Future<String> generateNextInvoiceNumber({String prefix = 'INV'});

  /// Atomically inserts the invoice header and all line items in a transaction.
  Future<int> createInvoice(Invoice invoice);

  /// Atomically updates the invoice header and replaces its line items.
  Future<void> updateInvoice(Invoice invoice);

  /// Updates only the status (`UNPAID`, `PAID`, `OVERDUE`) of an invoice.
  Future<void> updateInvoiceStatus(int id, InvoiceStatus status);

  /// Deletes an invoice (line items cascade automatically via SQLite FK).
  Future<void> deleteInvoice(int id);
}
