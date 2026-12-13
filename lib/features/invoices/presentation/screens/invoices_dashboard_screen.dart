import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../domain/entities/invoice.dart';
import '../providers/invoice_providers.dart';
import '../widgets/invoice_status_badge.dart';
import 'create_invoice_screen.dart';
import 'invoice_detail_screen.dart';

class InvoicesDashboardScreen extends ConsumerStatefulWidget {
  const InvoicesDashboardScreen({super.key});

  @override
  ConsumerState<InvoicesDashboardScreen> createState() =>
      _InvoicesDashboardScreenState();
}

class _InvoicesDashboardScreenState
    extends ConsumerState<InvoicesDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateInvoice() async {
    final createdId = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => const CreateInvoiceScreen()),
    );
    if (createdId != null && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: createdId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesProvider);
    final summaryAsync = ref.watch(invoiceSummaryProvider);
    final selectedStatus = ref.watch(invoiceStatusFilterProvider);
    final searchQuery = ref.watch(invoiceSearchQueryProvider);
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final symbol = profile.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          profile.businessName.isEmpty ? 'Invoices' : profile.businessName,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _openCreateInvoice,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New invoice'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: CustomScrollView(
              slivers: [
                // Financial Ledger Summary Strip (single flat bordered surface, no nested cards)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: summaryAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (summary) => Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 16,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final compact = constraints.maxWidth < 520;
                              final metrics = [
                                _LedgerMetric(
                                  label: 'Collected',
                                  value: AppFormatters.currency(
                                    summary.totalCollected,
                                    symbol: symbol,
                                  ),
                                ),
                                _LedgerMetric(
                                  label: 'Unpaid',
                                  value: AppFormatters.currency(
                                    summary.totalUnpaid,
                                    symbol: symbol,
                                  ),
                                ),
                                _LedgerMetric(
                                  label: summary.overdueCount > 0
                                      ? 'Overdue (${summary.overdueCount})'
                                      : 'Overdue',
                                  value: AppFormatters.currency(
                                    summary.totalOverdue,
                                    symbol: symbol,
                                  ),
                                  highlightError: summary.totalOverdue > 0,
                                ),
                              ];

                              if (compact) {
                                return Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(child: metrics[0]),
                                        const SizedBox(width: 12),
                                        Expanded(child: metrics[1]),
                                      ],
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 12),
                                      child: Divider(),
                                    ),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: metrics[2],
                                    ),
                                  ],
                                );
                              }

                              return IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(child: metrics[0]),
                                    const VerticalDivider(width: 28),
                                    Expanded(child: metrics[1]),
                                    const VerticalDivider(width: 28),
                                    Expanded(child: metrics[2]),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Search & Status Filter Chips
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            ref
                                .read(invoiceSearchQueryProvider.notifier)
                                .state = value;
                          },
                          decoration: InputDecoration(
                            labelText: 'Search invoices',
                            hintText: 'Filter by invoice number or client name',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: searchQuery.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () {
                                      _searchController.clear();
                                      ref
                                          .read(
                                            invoiceSearchQueryProvider.notifier,
                                          )
                                          .state = '';
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: const Text('All'),
                                selected: selectedStatus == null,
                                onSelected: (_) => ref
                                    .read(invoiceStatusFilterProvider.notifier)
                                    .state = null,
                              ),
                              const SizedBox(width: 8),
                              for (final status in InvoiceStatus.values) ...[
                                ChoiceChip(
                                  label: Text(status.label),
                                  selected: selectedStatus == status,
                                  onSelected: (_) => ref
                                      .read(
                                        invoiceStatusFilterProvider.notifier,
                                      )
                                      .state = status,
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // Invoice List
                invoicesAsync.when(
                  loading: () => const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Could not load invoices: $err'),
                      ),
                    ),
                  ),
                  data: (invoices) {
                    if (invoices.isEmpty) {
                      final hasFilter =
                          selectedStatus != null || searchQuery.trim().isNotEmpty;
                      return SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 44,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  hasFilter
                                      ? 'No matching invoices'
                                      : 'No invoices created yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  hasFilter
                                      ? 'Clear the active filter or create a new invoice.'
                                      : 'Create your first offline invoice and export a printable A4 PDF.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: _openCreateInvoice,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Create invoice'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      sliver: SliverList.separated(
                        itemCount: invoices.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final invoice = invoices[index];
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                if (invoice.id == null) return;
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => InvoiceDetailScreen(
                                      invoiceId: invoice.id!,
                                    ),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                invoice.invoiceNumber,
                                                style: TextStyle(
                                                  fontFamily: 'monospace',
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              InvoiceStatusBadge(
                                                status: invoice.status,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            invoice.clientName ??
                                                'Client #${invoice.clientId}',
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'Due ${AppFormatters.date(invoice.dueDate)}  •  ${invoice.items.length} ${invoice.items.length == 1 ? 'item' : 'items'}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                              fontFeatures:
                                                  AppTheme.tabularNums,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          AppFormatters.currency(
                                            invoice.grandTotal,
                                            symbol: symbol,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: AppTheme.tabularNums,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 20,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerMetric extends StatelessWidget {
  const _LedgerMetric({
    required this.label,
    required this.value,
    this.highlightError = false,
  });

  final String label;
  final String value;
  final bool highlightError;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: highlightError ? colorScheme.error : colorScheme.onSurface,
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ],
    );
  }
}
