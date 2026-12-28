import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../../inventory/data/product_repository.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../../../invoices/presentation/providers/invoice_providers.dart';
import '../../../ledger/data/ledger_repository.dart';
import '../../../ledger/presentation/providers/ledger_providers.dart';

enum BusinessReportType {
  salesSummary('Sales Summary'),
  purchaseSummary('Purchase Summary'),
  dayBook('Day Book'),
  partyStatement('Party Statement'),
  profitAndLoss('Profit & Loss'),
  stockSummary('Stock Summary');

  const BusinessReportType(this.label);
  final String label;
}

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  BusinessReportType _reportType = BusinessReportType.salesSummary;
  late DateTime _fromDate;
  late DateTime _toDate;
  int? _selectedPartyId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = _toDate.subtract(const Duration(days: 30));
  }

  bool _inDateRange(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(_fromDate) && !day.isAfter(_toDate);
  }

  ({
    List<String> headers,
    List<List<String>> rows,
    List<({String label, String value})> summary,
  }) _buildReportPayload({
    required List<Invoice> invoices,
    required List<LedgerEntry> entries,
    required List<Product> products,
    required List<Client> clients,
    required Map<int, double> partyBalances,
    required List<KhataTimelineRow> partyTimeline,
    required String symbol,
    required CalendarMode calMode,
    required bool nepali,
  }) {
    String fmtD(DateTime d) =>
        BsDateConverter.formatDate(d, mode: calMode, nepali: nepali);
    String fmtM(double v) => AppFormatters.currency(v, symbol: symbol);

    switch (_reportType) {
      case BusinessReportType.salesSummary:
        final sales = invoices
            .where(
              (i) =>
                  !i.isEstimate &&
                  i.status != InvoiceStatus.draft &&
                  _inDateRange(i.issueDate),
            )
            .toList();
        final totalBilled =
            sales.fold<double>(0.0, (s, i) => s + i.grandTotal);
        final totalVat = sales.fold<double>(0.0, (s, i) => s + i.taxAmount);
        final totalDue = sales.fold<double>(0.0, (s, i) => s + i.balanceDue);
        return (
          headers: const [
            'Date',
            'Invoice #',
            'Party',
            'Status',
            'VAT',
            'Grand Total',
            'Balance Due',
          ],
          rows: sales
              .map(
                (i) => [
                  fmtD(i.issueDate),
                  i.invoiceNumber,
                  i.clientName ?? 'Party #${i.clientId}',
                  i.status.label,
                  fmtM(i.taxAmount),
                  fmtM(i.grandTotal),
                  fmtM(i.balanceDue),
                ],
              )
              .toList(),
          summary: [
            (label: 'Total Sales', value: fmtM(totalBilled)),
            (label: 'Total VAT', value: fmtM(totalVat)),
            (label: 'Unpaid Balance', value: fmtM(totalDue)),
          ],
        );

      case BusinessReportType.purchaseSummary:
        final purchases = entries
            .where(
              (e) =>
                  e.entryType == LedgerEntryType.purchase &&
                  _inDateRange(e.entryDate),
            )
            .toList();
        final totalPurch =
            purchases.fold<double>(0.0, (s, e) => s + e.amount);
        return (
          headers: const ['Date', 'Supplier', 'Payment Mode', 'Notes', 'Amount'],
          rows: purchases
              .map(
                (e) => [
                  fmtD(e.entryDate),
                  e.partyName ?? '-',
                  e.paymentMode.label,
                  e.notes.isEmpty ? '-' : e.notes,
                  fmtM(e.amount),
                ],
              )
              .toList(),
          summary: [
            (label: 'Total Purchases', value: fmtM(totalPurch)),
            (label: 'Purchase Bills', value: '${purchases.length}'),
          ],
        );

      case BusinessReportType.dayBook:
        final dayRows = <({DateTime d, List<String> cols, double inAmt, double outAmt})>[];
        for (final i in invoices) {
          if (i.isEstimate ||
              i.status == InvoiceStatus.draft ||
              !_inDateRange(i.issueDate)) {
            continue;
          }
          dayRows.add((
            d: i.issueDate,
            cols: [
              fmtD(i.issueDate),
              'Sales Invoice',
              '${i.invoiceNumber} (${i.clientName ?? ''})',
              fmtM(i.grandTotal),
              '-',
            ],
            inAmt: i.grandTotal,
            outAmt: 0.0,
          ));
        }
        for (final e in entries) {
          if (!_inDateRange(e.entryDate)) continue;
          final isIn = e.entryType == LedgerEntryType.paymentIn;
          dayRows.add((
            d: e.entryDate,
            cols: [
              fmtD(e.entryDate),
              e.entryType.label,
              [e.partyName, e.category, e.notes]
                  .where((s) => s != null && s.isNotEmpty)
                  .join(' • '),
              isIn ? fmtM(e.amount) : '-',
              !isIn ? fmtM(e.amount) : '-',
            ],
            inAmt: isIn ? e.amount : 0.0,
            outAmt: !isIn ? e.amount : 0.0,
          ));
        }
        dayRows.sort((a, b) => b.d.compareTo(a.d));
        final totIn = dayRows.fold<double>(0.0, (s, r) => s + r.inAmt);
        final totOut = dayRows.fold<double>(0.0, (s, r) => s + r.outAmt);
        return (
          headers: const ['Date', 'Type', 'Particulars', 'In / Debit', 'Out / Credit'],
          rows: dayRows.map((r) => r.cols).toList(),
          summary: [
            (label: 'Total In / Sales', value: fmtM(totIn)),
            (label: 'Total Out / Purchases', value: fmtM(totOut)),
            (label: 'Entries', value: '${dayRows.length}'),
          ],
        );

      case BusinessReportType.partyStatement:
        final party =
            clients.where((c) => c.id == _selectedPartyId).firstOrNull;
        final net = _selectedPartyId != null
            ? (partyBalances[_selectedPartyId!] ?? 0.0)
            : 0.0;
        return (
          headers: const [
            'Date',
            'Transaction',
            'Debit (+)',
            'Credit (-)',
            'Running Balance',
          ],
          rows: partyTimeline
              .map(
                (r) => [
                  fmtD(r.date),
                  '${r.title}${r.subtitle.isNotEmpty ? ' (${r.subtitle})' : ''}',
                  r.debitReceivable > 0 ? fmtM(r.debitReceivable) : '-',
                  r.creditReceived > 0 ? fmtM(r.creditReceived) : '-',
                  '${fmtM(r.runningBalance.abs())} ${r.runningBalance >= 0 ? 'To Rec' : 'To Pay'}',
                ],
              )
              .toList(),
          summary: [
            (label: 'Party', value: party?.name ?? 'Select a party'),
            (
              label: net >= 0 ? 'Net Receivable' : 'Net Payable',
              value: fmtM(net.abs()),
            ),
          ],
        );

      case BusinessReportType.profitAndLoss:
        final sales = invoices
            .where(
              (i) =>
                  !i.isEstimate &&
                  i.status != InvoiceStatus.draft &&
                  _inDateRange(i.issueDate),
            )
            .fold<double>(0.0, (s, i) => s + (i.grandTotal - i.taxAmount));
        final returns = entries
            .where(
              (e) =>
                  e.entryType == LedgerEntryType.saleReturn &&
                  _inDateRange(e.entryDate),
            )
            .fold<double>(0.0, (s, e) => s + e.amount);
        final purchases = entries
            .where(
              (e) =>
                  e.entryType == LedgerEntryType.purchase &&
                  _inDateRange(e.entryDate),
            )
            .fold<double>(0.0, (s, e) => s + e.amount);
        final expenses = entries
            .where(
              (e) =>
                  e.entryType == LedgerEntryType.expense &&
                  _inDateRange(e.entryDate),
            )
            .fold<double>(0.0, (s, e) => s + e.amount);
        final grossProfit = (sales - returns) - purchases;
        final netProfit = grossProfit - expenses;
        return (
          headers: const ['Account Head', 'Category', 'Amount'],
          rows: [
            ['Gross Sales (excl. VAT)', 'Revenue', fmtM(sales)],
            ['Less: Sales Returns', 'Contra Revenue', '-${fmtM(returns)}'],
            ['Less: Purchases / COGS', 'Direct Cost', '-${fmtM(purchases)}'],
            ['Gross Profit', 'Subtotal', fmtM(grossProfit)],
            ['Less: Operating Expenses', 'Indirect Cost', '-${fmtM(expenses)}'],
            ['Net Profit / (Loss)', 'Bottom Line', fmtM(netProfit)],
          ],
          summary: [
            (label: 'Net Revenue', value: fmtM(sales - returns)),
            (label: 'Total Costs & Expenses', value: fmtM(purchases + expenses)),
            (label: 'Net Profit', value: fmtM(netProfit)),
          ],
        );

      case BusinessReportType.stockSummary:
        final totCost =
            products.fold<double>(0.0, (s, p) => s + p.stockCostValue);
        final totSale =
            products.fold<double>(0.0, (s, p) => s + p.stockSaleValue);
        return (
          headers: const [
            'Item Name',
            'SKU',
            'Stock Qty',
            'Buy Price',
            'Sell Price',
            'Stock Value (Cost)',
            'Status',
          ],
          rows: products
              .map(
                (p) => [
                  p.name,
                  p.sku.isEmpty ? '-' : p.sku,
                  '${AppFormatters.quantity(p.stockQty)} ${p.unit}',
                  fmtM(p.purchasePrice),
                  fmtM(p.sellingPrice),
                  fmtM(p.stockCostValue),
                  p.isLowStock ? 'Low Stock' : 'In Stock',
                ],
              )
              .toList(),
          summary: [
            (label: 'Items', value: '${products.length}'),
            (label: 'Cost Valuation', value: fmtM(totCost)),
            (label: 'Retail Valuation', value: fmtM(totSale)),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoices = ref.watch(allInvoicesProvider).valueOrNull ?? const [];
    final entries = ref.watch(ledgerEntriesProvider).valueOrNull ?? const [];
    final products = ref.watch(allProductsProvider).valueOrNull ?? const [];
    final clients = ref.watch(allClientsProvider).valueOrNull ?? const [];
    final metrics = ref.watch(smartDashboardMetricsProvider).valueOrNull;
    final business =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final uiPrefs = ref.watch(uiPreferencesProvider);

    if (_selectedPartyId == null && clients.isNotEmpty) {
      _selectedPartyId = clients.first.id;
    }
    final partyTimeline = _selectedPartyId != null
        ? ref.watch(partyKhataTimelineProvider(_selectedPartyId!))
        : const <KhataTimelineRow>[];

    final payload = _buildReportPayload(
      invoices: invoices,
      entries: entries,
      products: products,
      clients: clients,
      partyBalances: metrics?.partyBalances ?? const {},
      partyTimeline: partyTimeline,
      symbol: business.currencySymbol,
      calMode: uiPrefs.calendarMode,
      nepali: uiPrefs.isNepali,
    );

    final rangeLabel =
        '${BsDateConverter.adToBs(_fromDate).format()} – ${BsDateConverter.adToBs(_toDate).format()}';
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            // Report Selector Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: BusinessReportType.values.map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t.label),
                      selected: _reportType == t,
                      onSelected: (_) => setState(() => _reportType = t),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 14),

            // Filter & One-Click PDF / Excel-CSV Export Toolbar
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (_reportType == BusinessReportType.partyStatement &&
                        clients.isNotEmpty)
                      SizedBox(
                        width: 260,
                        child: DropdownButtonFormField<int>(
                          initialValue: clients.any(
                            (c) => c.id == _selectedPartyId,
                          )
                              ? _selectedPartyId
                              : clients.first.id,
                          decoration: const InputDecoration(
                            labelText: 'Select party',
                          ),
                          items: clients
                              .where((c) => c.id != null)
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id!,
                                  child: Text(c.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedPartyId = v),
                        ),
                      )
                    else if (_reportType != BusinessReportType.stockSummary)
                      Wrap(
                        spacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2015),
                                lastDate: DateTime(2100),
                                initialDateRange: DateTimeRange(
                                  start: _fromDate,
                                  end: _toDate,
                                ),
                              );
                              if (picked != null) {
                                setState(() {
                                  _fromDate = picked.start;
                                  _toDate = picked.end;
                                });
                              }
                            },
                            icon: const Icon(
                              Icons.date_range_outlined,
                              size: 18,
                            ),
                            label: Text(rangeLabel),
                          ),
                        ],
                      )
                    else
                      const Text(
                        'Live real-time inventory valuation',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    Wrap(
                      spacing: 10,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final slug = _reportType.name;
                            final saved = await ref
                                .read(pdfInvoiceServiceProvider)
                                .exportCsvReport(
                                  headers: payload.headers,
                                  rows: payload.rows,
                                  fileName: '${slug}_report.csv',
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Excel/CSV exported to $saved'),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.table_view_outlined,
                            size: 18,
                          ),
                          label: const Text('Export Excel / CSV'),
                        ),
                        FilledButton.icon(
                          onPressed: () async {
                            final slug = _reportType.name;
                            final saved = await ref
                                .read(pdfInvoiceServiceProvider)
                                .exportTabularReportPdf(
                                  reportTitle: _reportType.label,
                                  subtitle: rangeLabel,
                                  business: business,
                                  headers: payload.headers,
                                  rows: payload.rows,
                                  summaryMetrics: payload.summary,
                                  fileName: '${slug}_report.pdf',
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('PDF report saved to $saved'),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 18,
                          ),
                          label: const Text('Export PDF'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Summary KPI Strip
            if (payload.summary.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 32,
                    runSpacing: 12,
                    children: payload.summary
                        .map(
                          (m) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                m.value,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: AppTheme.tabularNums,
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),

            const SizedBox(height: 14),

            // Report Data Table
            Card(
              child: payload.rows.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No records found for ${_reportType.label} in the selected range.',
                          style: TextStyle(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStatePropertyAll(
                          colorScheme.surfaceContainerLow,
                        ),
                        columns: payload.headers
                            .map(
                              (h) => DataColumn(
                                label: Text(
                                  h,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        rows: payload.rows
                            .map(
                              (r) => DataRow(
                                cells: r
                                    .map(
                                      (cell) => DataCell(
                                        Text(
                                          cell,
                                          style: const TextStyle(
                                            fontFeatures: AppTheme.tabularNums,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            )
                            .toList(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
