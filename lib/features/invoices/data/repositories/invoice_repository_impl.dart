import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoice_repository.dart';
import '../datasources/invoice_local_datasource.dart';
import '../models/invoice_model.dart';

class InvoiceRepositoryImpl implements InvoiceRepository {
  const InvoiceRepositoryImpl(this._localDataSource);

  final InvoiceLocalDataSource _localDataSource;

  @override
  Future<List<Invoice>> getAllInvoices({
    InvoiceStatus? statusFilter,
    InvoiceDocType? docTypeFilter,
    String? searchQuery,
    int? clientId,
  }) async {
    final models = await _localDataSource.getAllInvoices(
      statusFilter: statusFilter?.dbValue,
      docTypeFilter: docTypeFilter?.dbValue,
      searchQuery: searchQuery,
      clientId: clientId,
    );
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Invoice?> getInvoiceById(int id) async {
    final model = await _localDataSource.getInvoiceById(id);
    return model?.toEntity();
  }

  @override
  Future<String> generateNextInvoiceNumber({String prefix = 'INV'}) {
    return _localDataSource.generateNextInvoiceNumber(prefix: prefix);
  }

  @override
  Future<int> createInvoice(Invoice invoice) {
    final model = InvoiceModel.fromEntity(invoice);
    return _localDataSource.insertInvoice(model);
  }

  @override
  Future<void> updateInvoice(Invoice invoice) {
    final model = InvoiceModel.fromEntity(invoice);
    return _localDataSource.updateInvoice(model);
  }

  @override
  Future<void> updateInvoiceStatus(int id, InvoiceStatus status) {
    return _localDataSource.updateInvoiceStatus(id, status.dbValue);
  }

  @override
  Future<Invoice> convertEstimateToInvoice(
    int estimateId, {
    String prefix = 'INV',
  }) async {
    final model = await _localDataSource.convertEstimateToInvoice(
      estimateId,
      prefix: prefix,
    );
    return model.toEntity();
  }

  @override
  Future<void> deleteInvoice(int id) {
    return _localDataSource.deleteInvoice(id);
  }
}
