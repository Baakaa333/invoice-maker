import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../data/datasources/invoice_local_datasource.dart';
import '../../data/repositories/invoice_repository_impl.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoice_repository.dart';
import '../../services/pdf_invoice_service.dart';

class InvoiceDashboardSummary {
  const InvoiceDashboardSummary({
    required this.totalCollected,
    required this.totalUnpaid,
    required this.totalOverdue,
    required this.totalInvoices,
    required this.overdueCount,
  });

  final double totalCollected;
  final double totalUnpaid;
  final double totalOverdue;
  final int totalInvoices;
  final int overdueCount;
}

final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return InvoiceRepositoryImpl(InvoiceLocalDataSource(db));
});

final pdfInvoiceServiceProvider = Provider<PdfInvoiceService>((ref) {
  return const PdfInvoiceService();
});

final invoiceStatusFilterProvider = StateProvider<InvoiceStatus?>(
  (ref) => null,
);

final invoiceDocTypeFilterProvider = StateProvider<InvoiceDocType?>(
  (ref) => null,
);

final invoiceSearchQueryProvider = StateProvider<String>((ref) => '');

final allInvoicesProvider = FutureProvider<List<Invoice>>((ref) {
  return ref.watch(invoiceRepositoryProvider).getAllInvoices();
});

final invoiceSummaryProvider =
    Provider<AsyncValue<InvoiceDashboardSummary>>((ref) {
  final allAsync = ref.watch(allInvoicesProvider);
  return allAsync.whenData((invoices) {
    double collected = 0.0;
    double unpaid = 0.0;
    double overdue = 0.0;
    int overdueCount = 0;

    for (final inv in invoices) {
      if (inv.isEstimate || inv.status == InvoiceStatus.draft) continue;
      collected += inv.effectivePaid;
      final due = inv.balanceDue;
      if (inv.status == InvoiceStatus.overdue && due > 0) {
        overdue += due;
        overdueCount++;
      } else if (due > 0) {
        unpaid += due;
      }
    }

    return InvoiceDashboardSummary(
      totalCollected: collected,
      totalUnpaid: unpaid,
      totalOverdue: overdue,
      totalInvoices: invoices.where((i) => !i.isEstimate).length,
      overdueCount: overdueCount,
    );
  });
});

final invoiceDetailProvider =
    FutureProvider.family<Invoice?, int>((ref, invoiceId) {
  return ref.watch(invoiceRepositoryProvider).getInvoiceById(invoiceId);
});

final nextInvoiceNumberProvider =
    FutureProvider.autoDispose<String>((ref) async {
  final profile = await ref.watch(businessProfileProvider.future).catchError(
        (_) => BusinessProfile.defaults(),
      );
  return ref
      .watch(invoiceRepositoryProvider)
      .generateNextInvoiceNumber(prefix: profile.invoicePrefix);
});

class InvoicesNotifier extends AsyncNotifier<List<Invoice>> {
  @override
  Future<List<Invoice>> build() {
    final status = ref.watch(invoiceStatusFilterProvider);
    final docType = ref.watch(invoiceDocTypeFilterProvider);
    final search = ref.watch(invoiceSearchQueryProvider);
    return ref.watch(invoiceRepositoryProvider).getAllInvoices(
          statusFilter: status,
          docTypeFilter: docType,
          searchQuery: search,
        );
  }

  Future<int> createInvoice(Invoice invoice) async {
    final repo = ref.read(invoiceRepositoryProvider);
    final newId = await repo.createInvoice(invoice);
    _refreshAll();
    return newId;
  }

  Future<void> updateInvoice(Invoice invoice) async {
    final repo = ref.read(invoiceRepositoryProvider);
    await repo.updateInvoice(invoice);
    if (invoice.id != null) {
      ref.invalidate(invoiceDetailProvider(invoice.id!));
    }
    _refreshAll();
  }

  Future<void> markStatus(int id, InvoiceStatus status) async {
    final repo = ref.read(invoiceRepositoryProvider);
    await repo.updateInvoiceStatus(id, status);
    ref.invalidate(invoiceDetailProvider(id));
    _refreshAll();
  }

  Future<Invoice> convertEstimateToInvoice(int estimateId) async {
    final profile =
        ref.read(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final converted = await ref
        .read(invoiceRepositoryProvider)
        .convertEstimateToInvoice(estimateId, prefix: profile.invoicePrefix);
    ref.invalidate(invoiceDetailProvider(estimateId));
    _refreshAll();
    return converted;
  }

  Future<void> deleteInvoice(int id) async {
    final repo = ref.read(invoiceRepositoryProvider);
    await repo.deleteInvoice(id);
    ref.invalidate(invoiceDetailProvider(id));
    _refreshAll();
  }

  void _refreshAll() {
    ref.invalidateSelf();
    ref.invalidate(allInvoicesProvider);
    ref.invalidate(nextInvoiceNumberProvider);
    ref.invalidate(allProductsProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(databaseStatsProvider);
  }
}

final invoicesProvider =
    AsyncNotifierProvider<InvoicesNotifier, List<Invoice>>(
  InvoicesNotifier.new,
);
