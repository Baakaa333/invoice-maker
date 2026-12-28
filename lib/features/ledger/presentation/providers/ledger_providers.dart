import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../../../invoices/presentation/providers/invoice_providers.dart';
import '../../data/ledger_repository.dart';

/// Single row in a Karobar-style Party Khata statement with running balance.
/// Positive `runningBalance` = Receivable (To Receive), Negative = Payable (To Pay).
class KhataTimelineRow {
  const KhataTimelineRow({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.debitReceivable,
    required this.creditReceived,
    required this.runningBalance,
    this.invoiceId,
    this.ledgerEntryId,
  });

  final DateTime date;
  final String title;
  final String subtitle;

  /// Increases what the party owes us (e.g. Sales Invoice, Payment Out to Supplier).
  final double debitReceivable;

  /// Decreases what the party owes us / increases what we owe them
  /// (e.g. Payment In, Purchase Bill, Sales Return).
  final double creditReceived;

  final double runningBalance;
  final int? invoiceId;
  final int? ledgerEntryId;
}

class ChartBucket {
  const ChartBucket({
    required this.label,
    required this.sales,
    required this.expenses,
  });

  final String label;
  final double sales;
  final double expenses;
}

class SmartDashboardMetrics {
  const SmartDashboardMetrics({
    required this.totalReceivable,
    required this.totalPayable,
    required this.cashBankBalance,
    required this.monthlySales,
    required this.chartBuckets,
    required this.partyBalances,
  });

  final double totalReceivable;
  final double totalPayable;
  final double cashBankBalance;
  final double monthlySales;
  final List<ChartBucket> chartBuckets;
  final Map<int, double> partyBalances;
}

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  return LedgerRepository(ref.watch(appDatabaseProvider));
});

class LedgerNotifier extends AsyncNotifier<List<LedgerEntry>> {
  @override
  Future<List<LedgerEntry>> build() {
    return ref.watch(ledgerRepositoryProvider).getEntries();
  }

  Future<int> addEntry(LedgerEntry entry) async {
    final id = await ref.read(ledgerRepositoryProvider).createEntry(entry);
    _refresh();
    if (entry.invoiceId != null) {
      ref.invalidate(invoiceDetailProvider(entry.invoiceId!));
    }
    return id;
  }

  Future<void> removeEntry(int id) async {
    await ref.read(ledgerRepositoryProvider).deleteEntry(id);
    _refresh();
  }

  void _refresh() {
    ref.invalidateSelf();
    ref.invalidate(allInvoicesProvider);
    ref.invalidate(invoicesProvider);
    ref.invalidate(databaseStatsProvider);
  }
}

final ledgerEntriesProvider =
    AsyncNotifierProvider<LedgerNotifier, List<LedgerEntry>>(
  LedgerNotifier.new,
);

/// Computes each party's exact Karobar Khata balance and top-level business KPIs.
final smartDashboardMetricsProvider =
    Provider<AsyncValue<SmartDashboardMetrics>>((ref) {
  final clientsAsync = ref.watch(allClientsProvider);
  final invoicesAsync = ref.watch(allInvoicesProvider);
  final ledgerAsync = ref.watch(ledgerEntriesProvider);
  final profile =
      ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();

  if (clientsAsync.isLoading ||
      invoicesAsync.isLoading ||
      ledgerAsync.isLoading) {
    return const AsyncLoading();
  }
  if (clientsAsync.hasError) {
    return AsyncError(clientsAsync.error!, clientsAsync.stackTrace!);
  }
  if (invoicesAsync.hasError) {
    return AsyncError(invoicesAsync.error!, invoicesAsync.stackTrace!);
  }
  if (ledgerAsync.hasError) {
    return AsyncError(ledgerAsync.error!, ledgerAsync.stackTrace!);
  }

  final clients = clientsAsync.value ?? const <Client>[];
  final invoices = invoicesAsync.value ?? const <Invoice>[];
  final entries = ledgerAsync.value ?? const <LedgerEntry>[];

  final balances = <int, double>{
    for (final c in clients)
      if (c.id != null) c.id!: c.openingBalance,
  };

  // Invoices add to receivable; note initial/settled payments on invoices are
  // tracked in ledger_entries when recorded via v2, and for migrated v1 PAID
  // invoices without a ledger row we account cleanly below.
  final ledgerPaidByInvoice = <int, double>{};
  for (final e in entries) {
    if (e.entryType == LedgerEntryType.paymentIn && e.invoiceId != null) {
      ledgerPaidByInvoice[e.invoiceId!] =
          (ledgerPaidByInvoice[e.invoiceId!] ?? 0.0) + e.amount;
    }
  }

  final now = DateTime.now();
  double monthlySales = 0.0;
  double legacyCashCollected = 0.0;

  for (final inv in invoices) {
    if (inv.isEstimate || inv.status == InvoiceStatus.draft) continue;
    balances[inv.clientId] = (balances[inv.clientId] ?? 0.0) + inv.grandTotal;

    if (inv.issueDate.year == now.year && inv.issueDate.month == now.month) {
      monthlySales += inv.grandTotal;
    }

    // Backward compatibility for invoices marked PAID before ledger_entries existed.
    final recordedInLedger = ledgerPaidByInvoice[inv.id] ?? 0.0;
    final unaccountedPaid = inv.effectivePaid - recordedInLedger;
    if (unaccountedPaid > 0.01) {
      balances[inv.clientId] =
          (balances[inv.clientId] ?? 0.0) - unaccountedPaid;
      legacyCashCollected += unaccountedPaid;
    }
  }

  double cashIn = profile.openingCashBalance + legacyCashCollected;
  double cashOut = 0.0;

  for (final e in entries) {
    final pid = e.partyId;
    switch (e.entryType) {
      case LedgerEntryType.paymentIn:
        cashIn += e.amount;
        if (pid != null) balances[pid] = (balances[pid] ?? 0.0) - e.amount;
      case LedgerEntryType.paymentOut:
        cashOut += e.amount;
        if (pid != null) balances[pid] = (balances[pid] ?? 0.0) + e.amount;
      case LedgerEntryType.expense:
        cashOut += e.amount;
      case LedgerEntryType.purchase:
        if (pid != null) balances[pid] = (balances[pid] ?? 0.0) - e.amount;
      case LedgerEntryType.saleReturn:
        if (pid != null) balances[pid] = (balances[pid] ?? 0.0) - e.amount;
    }
  }

  double totalReceivable = 0.0;
  double totalPayable = 0.0;
  for (final bal in balances.values) {
    if (bal > 0.01) {
      totalReceivable += bal;
    } else if (bal < -0.01) {
      totalPayable += bal.abs();
    }
  }

  // Build 6 five-day buckets covering the last 30 days for the mini-chart.
  final today = DateTime(now.year, now.month, now.day);
  final buckets = <ChartBucket>[];
  for (int b = 5; b >= 0; b--) {
    final end = today.subtract(Duration(days: b * 5));
    final start = end.subtract(const Duration(days: 4));
    double bSales = 0.0;
    double bExpenses = 0.0;

    for (final inv in invoices) {
      if (inv.isEstimate || inv.status == InvoiceStatus.draft) continue;
      final d =
          DateTime(inv.issueDate.year, inv.issueDate.month, inv.issueDate.day);
      if (!d.isBefore(start) && !d.isAfter(end)) {
        bSales += inv.grandTotal;
      }
    }
    for (final e in entries) {
      if (e.entryType != LedgerEntryType.expense &&
          e.entryType != LedgerEntryType.purchase) {
        continue;
      }
      final d =
          DateTime(e.entryDate.year, e.entryDate.month, e.entryDate.day);
      if (!d.isBefore(start) && !d.isAfter(end)) {
        bExpenses += e.amount;
      }
    }
    final label = '${start.day}/${start.month}–${end.day}/${end.month}';
    buckets.add(ChartBucket(label: label, sales: bSales, expenses: bExpenses));
  }

  return AsyncData(
    SmartDashboardMetrics(
      totalReceivable: totalReceivable,
      totalPayable: totalPayable,
      cashBankBalance: cashIn - cashOut,
      monthlySales: monthlySales,
      chartBuckets: buckets,
      partyBalances: balances,
    ),
  );
});

/// Chronological Khata timeline for a single Party (`partyId`) with running balance.
final partyKhataTimelineProvider =
    Provider.family<List<KhataTimelineRow>, int>((ref, partyId) {
  final clients = ref.watch(allClientsProvider).valueOrNull ?? const [];
  final invoices = ref.watch(allInvoicesProvider).valueOrNull ?? const [];
  final entries = ref.watch(ledgerEntriesProvider).valueOrNull ?? const [];

  final party = clients.where((c) => c.id == partyId).firstOrNull;
  if (party == null) return const [];

  final rawEvents = <({
    DateTime date,
    String title,
    String subtitle,
    double debit,
    double credit,
    int? invoiceId,
    int? ledgerId,
  })>[];

  if (party.openingBalance.abs() > 0.009) {
    rawEvents.add((
      date: party.createdAt,
      title: 'Opening balance',
      subtitle: party.openingBalance >= 0
          ? 'Initial receivable'
          : 'Initial payable',
      debit: party.openingBalance > 0 ? party.openingBalance : 0.0,
      credit: party.openingBalance < 0 ? party.openingBalance.abs() : 0.0,
      invoiceId: null,
      ledgerId: null,
    ));
  }

  final partyEntries = entries.where((e) => e.partyId == partyId).toList();
  final ledgerPaidByInv = <int, double>{};
  for (final e in partyEntries) {
    if (e.entryType == LedgerEntryType.paymentIn && e.invoiceId != null) {
      ledgerPaidByInv[e.invoiceId!] =
          (ledgerPaidByInv[e.invoiceId!] ?? 0.0) + e.amount;
    }
  }

  for (final inv in invoices) {
    if (inv.clientId != partyId ||
        inv.isEstimate ||
        inv.status == InvoiceStatus.draft) {
      continue;
    }
    rawEvents.add((
      date: inv.issueDate,
      title: 'Invoice ${inv.invoiceNumber}',
      subtitle: '${inv.items.length} item(s) • ${inv.status.label}',
      debit: inv.grandTotal,
      credit: 0.0,
      invoiceId: inv.id,
      ledgerId: null,
    ));

    final unaccountedPaid =
        inv.effectivePaid - (ledgerPaidByInv[inv.id] ?? 0.0);
    if (unaccountedPaid > 0.01) {
      rawEvents.add((
        date: inv.issueDate,
        title: 'Payment on ${inv.invoiceNumber}',
        subtitle: 'Settled on invoice',
        debit: 0.0,
        credit: unaccountedPaid,
        invoiceId: inv.id,
        ledgerId: null,
      ));
    }
  }

  for (final e in partyEntries) {
    final (double debit, double credit) = switch (e.entryType) {
      LedgerEntryType.paymentIn => (0.0, e.amount),
      LedgerEntryType.paymentOut => (e.amount, 0.0),
      LedgerEntryType.purchase => (0.0, e.amount),
      LedgerEntryType.saleReturn => (0.0, e.amount),
      LedgerEntryType.expense => (0.0, 0.0),
    };
    rawEvents.add((
      date: e.entryDate,
      title: e.entryType.label,
      subtitle: [
        e.paymentMode.label,
        if (e.notes.isNotEmpty) e.notes,
      ].join(' • '),
      debit: debit,
      credit: credit,
      invoiceId: e.invoiceId,
      ledgerId: e.id,
    ));
  }

  rawEvents.sort((a, b) => a.date.compareTo(b.date));

  double running = 0.0;
  final timeline = <KhataTimelineRow>[];
  for (final ev in rawEvents) {
    running += (ev.debit - ev.credit);
    timeline.add(
      KhataTimelineRow(
        date: ev.date,
        title: ev.title,
        subtitle: ev.subtitle,
        debitReceivable: ev.debit,
        creditReceived: ev.credit,
        runningBalance: running,
        invoiceId: ev.invoiceId,
        ledgerEntryId: ev.ledgerId,
      ),
    );
  }
  return timeline.reversed.toList();
});
