import '../entities/invoice.dart';

abstract class InvoiceRepository {
  Future<List<Invoice>> getAllInvoices({
    InvoiceStatus? statusFilter,
    InvoiceDocType? docTypeFilter,
    String? searchQuery,
    int? clientId,
  });

  Future<Invoice?> getInvoiceById(int id);

  Future<String> generateNextInvoiceNumber({String prefix = 'INV'});

  Future<int> createInvoice(Invoice invoice);

  Future<void> updateInvoice(Invoice invoice);

  Future<void> updateInvoiceStatus(int id, InvoiceStatus status);

  /// Converts an `ESTIMATE` into an active `INVOICE` with a fresh invoice number
  /// and automatically deducts inventory stock for linked products.
  Future<Invoice> convertEstimateToInvoice(
    int estimateId, {
    String prefix = 'INV',
  });

  Future<void> deleteInvoice(int id);
}
