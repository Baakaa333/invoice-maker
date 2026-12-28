import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/presentation/reminders_ui.dart';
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

  Future<void> _openCreate(InvoiceDocType docType) async {
    final createdId = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => CreateInvoiceScreen(initialDocType: docType),
      ),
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
    final selectedStatus = ref.watch(invoiceStatusFilterProvider);
    final selectedDocType = ref.watch(invoiceDocTypeFilterProvider);
    final searchQuery = ref.watch(invoiceSearchQueryProvider);
    final profile =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final symbol = profile.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: CustomScrollView(
          slivers: [
            // Top Action & DocType Filter Strip
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    SegmentedButton<InvoiceDocType?>(
                      segments: const [
                        ButtonSegment(value: null, label: Text('All')),
                        ButtonSegment(
                          value: InvoiceDocType.invoice,
                          label: Text('Invoices'),
                        ),
                        ButtonSegment(
                          value: InvoiceDocType.estimate,
                          label: Text('Estimates'),
                        ),
                      ],
                      selected: {selectedDocType},
                      onSelectionChanged: (s) => ref
                          .read(invoiceDocTypeFilterProvider.notifier)
                          .state = s.first,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              _openCreate(InvoiceDocType.estimate),
                          icon: const Icon(
                            Icons.request_quote_outlined,
                            size: 18,
                          ),
                          label: const Text('New estimate'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () => _openCreate(InvoiceDocType.invoice),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('New invoice'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Search & Status Chips
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (v) => ref
                          .read(invoiceSearchQueryProvider.notifier)
                          .state = v,
                      decoration: InputDecoration(
                        labelText: 'Search by invoice/estimate # or party name',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(invoiceSearchQueryProvider.notifier)
                                      .state = '';
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All statuses'),
                            selected: selectedStatus == null,
                            onSelected: (_) => ref
                                .read(invoiceStatusFilterProvider.notifier)
                                .state = null,
                          ),
                          const SizedBox(width: 8),
                          for (final s in InvoiceStatus.displayStatuses) ...[
                            ChoiceChip(
                              label: Text(s.label),
                              selected: selectedStatus == s,
                              onSelected: (_) => ref
                                  .read(invoiceStatusFilterProvider.notifier)
                                  .state = s,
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

            // List
            invoicesAsync.when(
              loading: () => const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text('Error: $err')),
              ),
              data: (invoices) {
                if (invoices.isEmpty) {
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
                            const SizedBox(height: 12),
                            const Text(
                              'No invoices or estimates found',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Create VAT/PAN invoices or quotations with instant A4 & Thermal 80mm PDF export.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () =>
                                  _openCreate(InvoiceDocType.invoice),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Create first invoice'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  sliver: SliverList.separated(
                    itemCount: invoices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final inv = invoices[index];
                      final due = inv.balanceDue;
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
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
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          Text(
                                            inv.invoiceNumber,
                                            style: TextStyle(
                                              fontFamily: 'monospace',
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: colorScheme.primary,
                                            ),
                                          ),
                                          if (inv.isEstimate)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFEFF6FF),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                'Estimate',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.primaryIndigo,
                                                ),
                                              ),
                                            ),
                                          InvoiceStatusBadge(
                                            status: inv.status,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        inv.clientName ??
                                            'Party #${inv.clientId}',
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${BsDateConverter.formatDate(inv.issueDate, mode: uiPrefs.calendarMode, nepali: uiPrefs.isNepali)}  •  ${inv.items.length} item(s)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      AppFormatters.currency(
                                        inv.grandTotal,
                                        symbol: symbol,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                    if (!inv.isEstimate && due > 0.01)
                                      Text(
                                        'Due: ${AppFormatters.currency(due, symbol: symbol)}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.roseRed,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      )
                                    else if (!inv.isEstimate &&
                                        inv.effectivePaid > 0.01)
                                      Text(
                                        'Paid: ${AppFormatters.currency(inv.effectivePaid, symbol: symbol)}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.emeraldGreen,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Set reminder',
                                  onPressed: () => AddReminderDialog.show(
                                    context,
                                    initialTitle: inv.isEstimate
                                        ? 'Give order / follow up ${inv.invoiceNumber}'
                                        : 'Payment due: ${inv.invoiceNumber}',
                                    initialCategory: inv.isEstimate
                                        ? ReminderCategory.order
                                        : ReminderCategory.invoice,
                                    linkedId: inv.id,
                                    initialDueAt: inv.dueDate,
                                    initialNotes: !inv.isEstimate && due > 0.01
                                        ? '${inv.clientName ?? 'Party'} • Due: ${AppFormatters.currency(due, symbol: symbol)}'
                                        : (inv.clientName ?? ''),
                                  ),
                                  icon: const Icon(
                                    Icons.notifications_outlined,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CreateInvoiceScreen(
                                          existingInvoice: inv,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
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
    );
  }
}
