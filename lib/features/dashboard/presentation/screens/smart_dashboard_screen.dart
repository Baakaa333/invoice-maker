import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/presentation/screens/client_form_screen.dart';
import '../../../inventory/presentation/providers/inventory_providers.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../../../invoices/presentation/providers/invoice_providers.dart';
import '../../../invoices/presentation/screens/create_invoice_screen.dart';
import '../../../invoices/presentation/screens/invoice_detail_screen.dart';
import '../../../invoices/presentation/widgets/invoice_status_badge.dart';
import '../../../ledger/data/ledger_repository.dart';
import '../../../ledger/presentation/providers/ledger_providers.dart';
import '../../../ledger/presentation/widgets/record_ledger_entry_sheet.dart';
import '../../../reminders/presentation/reminders_ui.dart';

class SmartDashboardScreen extends ConsumerStatefulWidget {
  const SmartDashboardScreen({
    super.key,
    required this.onSelectTab,
  });

  final ValueChanged<int> onSelectTab;

  @override
  ConsumerState<SmartDashboardScreen> createState() =>
      _SmartDashboardScreenState();
}

class _SmartDashboardScreenState extends ConsumerState<SmartDashboardScreen> {
  int _selectedBucketIndex = 5; // Default to latest 5-day bucket

  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(smartDashboardMetricsProvider);
    final lowStockAsync = ref.watch(lowStockProductsProvider);
    final invoicesAsync = ref.watch(allInvoicesProvider);
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final lang = uiPrefs.language;
    final symbol = profile.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            // Top 4 Fintech KPI Cards
            metricsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error loading metrics: $e'),
                ),
              ),
              data: (metrics) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 720;
                    final cards = [
                      _KpiMetricCard(
                        title: AppStrings.toReceive(lang),
                        subtitle: 'Owed by customers',
                        amount: AppFormatters.currency(
                          metrics.totalReceivable,
                          symbol: symbol,
                        ),
                        accent: AppTheme.emeraldGreen,
                        softBg: AppTheme.emeraldSoft,
                        icon: Icons.south_west_rounded,
                        onTap: () => widget.onSelectTab(1),
                      ),
                      _KpiMetricCard(
                        title: AppStrings.toPay(lang),
                        subtitle: 'Owed to suppliers',
                        amount: AppFormatters.currency(
                          metrics.totalPayable,
                          symbol: symbol,
                        ),
                        accent: AppTheme.roseRed,
                        softBg: AppTheme.roseSoft,
                        icon: Icons.north_east_rounded,
                        onTap: () => widget.onSelectTab(1),
                      ),
                      _KpiMetricCard(
                        title: AppStrings.cashBank(lang),
                        subtitle: 'Net liquid balance',
                        amount: AppFormatters.currency(
                          metrics.cashBankBalance,
                          symbol: symbol,
                        ),
                        accent: AppTheme.primaryIndigo,
                        softBg: const Color(0xFFEFF6FF),
                        icon: Icons.account_balance_wallet_outlined,
                        onTap: () => widget.onSelectTab(4),
                      ),
                      _KpiMetricCard(
                        title: AppStrings.monthlySales(lang),
                        subtitle: BsDateConverter.adToBs(DateTime.now())
                            .format(nepali: uiPrefs.isNepali),
                        amount: AppFormatters.currency(
                          metrics.monthlySales,
                          symbol: symbol,
                        ),
                        accent: AppTheme.primaryIndigo,
                        softBg: const Color(0xFFEFF6FF),
                        icon: Icons.trending_up_rounded,
                        onTap: () => widget.onSelectTab(2),
                      ),
                    ];

                    if (wide) {
                      return Row(
                        children: [
                          for (int i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: cards[0]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[1]),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: cards[2]),
                            const SizedBox(width: 12),
                            Expanded(child: cards[3]),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 16),

            // Quick Action Strip
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateInvoiceScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.receipt_long_rounded, size: 18),
                      label: Text(AppStrings.createInvoice(lang)),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.emeraldGreen,
                      ),
                      onPressed: () => RecordLedgerEntrySheet.show(
                        context,
                        initialType: LedgerEntryType.paymentIn,
                      ),
                      icon: const Icon(Icons.add_card_rounded, size: 18),
                      label: Text(AppStrings.recordPaymentIn(lang)),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.roseRed,
                      ),
                      onPressed: () => RecordLedgerEntrySheet.show(
                        context,
                        initialType: LedgerEntryType.expense,
                      ),
                      icon: const Icon(
                        Icons.remove_circle_outline_rounded,
                        size: 18,
                      ),
                      label: Text(AppStrings.addExpense(lang)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ClientFormScreen(),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 18,
                      ),
                      label: Text(AppStrings.addParty(lang)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Interactive 30-Day Sales vs Expenses Chart
            metricsAsync.maybeWhen(
              orElse: () => const SizedBox.shrink(),
              data: (metrics) {
                final buckets = metrics.chartBuckets;
                if (buckets.isEmpty) return const SizedBox.shrink();
                final safeIdx = _selectedBucketIndex.clamp(
                  0,
                  buckets.length - 1,
                );
                final active = buckets[safeIdx];
                double maxVal = 100.0;
                for (final b in buckets) {
                  if (b.sales > maxVal) maxVal = b.sales;
                  if (b.expenses > maxVal) maxVal = b.expenses;
                }

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppStrings.t(
                                    lang,
                                    'Sales vs. expenses (last 30 days)',
                                    'बिक्री बनाम खर्च (पछिल्लो ३० दिन)',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${active.label}:  Sales ${AppFormatters.currency(active.sales, symbol: symbol)}  •  Expenses ${AppFormatters.currency(active.expenses, symbol: symbol)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colorScheme.onSurfaceVariant,
                                    fontFeatures: AppTheme.tabularNums,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _LegendDot(
                                  color: AppTheme.emeraldGreen,
                                  label: AppStrings.t(lang, 'Sales', 'बिक्री'),
                                ),
                                const SizedBox(width: 14),
                                _LegendDot(
                                  color: AppTheme.roseRed,
                                  label:
                                      AppStrings.t(lang, 'Expenses', 'खर्च'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 154,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(buckets.length, (idx) {
                              final b = buckets[idx];
                              final selected = idx == safeIdx;
                              final sHeight =
                                  ((b.sales / maxVal) * 112).clamp(4.0, 112.0);
                              final eHeight = ((b.expenses / maxVal) * 112)
                                  .clamp(4.0, 112.0);
                              return Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => setState(
                                    () => _selectedBucketIndex = idx,
                                  ),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? colorScheme.primary
                                              .withValues(alpha: 0.07)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              width: 13,
                                              height: sHeight,
                                              decoration: BoxDecoration(
                                                color: AppTheme.emeraldGreen,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              width: 13,
                                              height: eHeight,
                                              decoration: BoxDecoration(
                                                color: AppTheme.roseRed,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          b.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: selected
                                                ? colorScheme.primary
                                                : colorScheme.onSurfaceVariant,
                                            fontFeatures: AppTheme.tabularNums,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            // Low-Stock Alerts Section
            lowStockAsync.maybeWhen(
              orElse: () => const SizedBox.shrink(),
              data: (lowProducts) {
                if (lowProducts.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    color: AppTheme.amberWarning,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Low-stock alerts (${lowProducts.length})',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () => widget.onSelectTab(3),
                                child: const Text('Manage inventory'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final p in lowProducts.take(4))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${p.name}${p.sku.isNotEmpty ? ' (${p.sku})' : ''}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.roseSoft,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${AppFormatters.quantity(p.stockQty)} ${p.unit} left',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.roseRed,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // Upcoming & Overdue Reminders
            const DashboardRemindersCard(),

            const SizedBox(height: 16),

            // Recent Invoices & Quotations
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.t(
                            lang,
                            'Recent invoices & estimates',
                            'भर्खरका बिल तथा कोटेसन',
                          ),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: () => widget.onSelectTab(2),
                          child: const Text('View all'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    invoicesAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('Error: $e'),
                      data: (List<Invoice> list) {
                        if (list.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 36,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No invoices yet — create your first invoice or party.',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }
                        return Column(
                          children: list.take(5).map((inv) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              onTap: inv.id == null
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => InvoiceDetailScreen(
                                            invoiceId: inv.id!,
                                          ),
                                        ),
                                      );
                                    },
                              title: Row(
                                children: [
                                  Text(
                                    inv.invoiceNumber,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InvoiceStatusBadge(status: inv.status),
                                ],
                              ),
                              subtitle: Text(
                                '${inv.clientName ?? 'Party'}  •  ${BsDateConverter.formatDate(inv.issueDate, mode: uiPrefs.calendarMode, nepali: uiPrefs.isNepali)}',
                                style: const TextStyle(fontSize: 12.5),
                              ),
                              trailing: Text(
                                AppFormatters.currency(
                                  inv.grandTotal,
                                  symbol: symbol,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  fontFeatures: AppTheme.tabularNums,
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiMetricCard extends StatelessWidget {
  const _KpiMetricCard({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.accent,
    required this.softBg,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String amount;
  final Color accent;
  final Color softBg;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                amount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: accent,
                  fontFeatures: AppTheme.tabularNums,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
