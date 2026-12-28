import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../invoices/domain/entities/invoice.dart';
import '../../../invoices/presentation/providers/invoice_providers.dart';
import '../../../invoices/presentation/screens/create_invoice_screen.dart';
import '../../../invoices/presentation/screens/invoice_detail_screen.dart';
import '../../../ledger/data/ledger_repository.dart';
import '../../../ledger/presentation/providers/ledger_providers.dart';
import '../../../ledger/presentation/widgets/record_ledger_entry_sheet.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/presentation/reminders_ui.dart';
import '../../domain/entities/client.dart';
import '../providers/client_providers.dart';
import 'client_form_screen.dart';

/// Karobar-style Party Khata Profile with chronological running-balance timeline
/// and one-tap WhatsApp/SMS payment reminder generator.
class PartyKhataScreen extends ConsumerWidget {
  const PartyKhataScreen({
    super.key,
    required this.partyId,
  });

  final int partyId;

  void _showReminderDialog(
    BuildContext context, {
    required Client party,
    required double dueAmount,
    required BusinessProfile business,
  }) {
    final symbol = business.currencySymbol;
    final formattedDue = AppFormatters.currency(dueAmount.abs(), symbol: symbol);
    final bsToday = BsDateConverter.adToBs(DateTime.now()).format();
    final phone = (party.phone ?? '').replaceAll(RegExp(r'[^0-9+]'), '');

    final message =
        'Namaste ${party.name},\n'
        'This is a friendly payment reminder from ${business.businessName}.\n'
        'Your current pending balance as of $bsToday is $formattedDue.\n'
        '${business.paymentQrData.isNotEmpty ? 'Payment details: ${business.paymentQrData}\n' : ''}'
        'Thank you!';

    final waUrl =
        'https://wa.me/${phone.replaceAll('+', '')}?text=${Uri.encodeComponent(message)}';
    final smsUrl = 'sms:$phone?body=${Uri.encodeComponent(message)}';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send payment reminder'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: SelectableText(
                  message,
                  style: const TextStyle(fontSize: 13.5, height: 1.45),
                ),
              ),
              const SizedBox(height: 12),
              SelectableText(
                'WhatsApp link: $waUrl\nSMS link: $smsUrl',
                style: TextStyle(
                  fontSize: 11.5,
                  fontFamily: 'monospace',
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: waUrl));
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('WhatsApp reminder link copied to clipboard.'),
                ),
              );
            },
            icon: const Icon(Icons.link_rounded, size: 18),
            label: const Text('Copy WhatsApp link'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.emeraldGreen,
            ),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: message));
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Reminder message copied — ready to paste in WhatsApp/SMS!'),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy message'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPartyStatementPdf(
    BuildContext context,
    WidgetRef ref, {
    required Client party,
    required List<KhataTimelineRow> timeline,
    required double netBalance,
    required BusinessProfile business,
  }) async {
    final symbol = business.currencySymbol;
    final chronological = timeline.reversed.toList();
    final savedPath = await ref
        .read(pdfInvoiceServiceProvider)
        .exportTabularReportPdf(
          reportTitle: 'Party Statement — ${party.name}',
          subtitle:
              '${party.partyType.label}  •  Generated ${BsDateConverter.adToBs(DateTime.now()).format()}',
          business: business,
          headers: const [
            'Date (BS)',
            'Particulars',
            'Debit (+)',
            'Credit (-)',
            'Running Balance',
          ],
          rows: chronological
              .map(
                (r) => [
                  BsDateConverter.adToBs(r.date).format(),
                  '${r.title}${r.subtitle.isNotEmpty ? ' (${r.subtitle})' : ''}',
                  r.debitReceivable > 0
                      ? AppFormatters.currency(r.debitReceivable, symbol: symbol)
                      : '-',
                  r.creditReceived > 0
                      ? AppFormatters.currency(r.creditReceived, symbol: symbol)
                      : '-',
                  '${AppFormatters.currency(r.runningBalance.abs(), symbol: symbol)} ${r.runningBalance >= 0 ? 'Dr' : 'Cr'}',
                ],
              )
              .toList(),
          summaryMetrics: [
            (
              label: netBalance >= 0 ? 'Net Receivable' : 'Net Payable',
              value: AppFormatters.currency(netBalance.abs(), symbol: symbol),
            ),
            (label: 'Transactions', value: '${timeline.length}'),
          ],
          fileName:
              'Statement_${party.name.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}.pdf',
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Statement PDF saved to $savedPath')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partyAsync = ref.watch(clientByIdProvider(partyId));
    final timeline = ref.watch(partyKhataTimelineProvider(partyId));
    final metrics = ref.watch(smartDashboardMetricsProvider).valueOrNull;
    final business =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final symbol = business.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    return partyAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Party Khata')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Party Khata')),
        body: Center(child: Text('Error: $e')),
      ),
      data: (party) {
        if (party == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Party Khata')),
            body: const Center(child: Text('Party not found.')),
          );
        }

        final partyInvoices = (ref.watch(allInvoicesProvider).valueOrNull ??
                const <Invoice>[])
            .where(
              (inv) =>
                  inv.clientId == partyId &&
                  !inv.isEstimate &&
                  inv.status != InvoiceStatus.draft,
            );
        double totalPaid = 0.0;
        double totalDue = 0.0;
        for (final inv in partyInvoices) {
          totalPaid += inv.effectivePaid;
          totalDue += inv.balanceDue;
        }
        final hasInvoiceTotals = totalPaid > 0.01 || totalDue > 0.01;

        final netBalance = metrics?.partyBalances[partyId] ?? 0.0;
        final isReceivable = netBalance > 0.01;
        final isPayable = netBalance < -0.01;
        final balanceColor = isReceivable
            ? AppTheme.emeraldGreen
            : (isPayable ? AppTheme.roseRed : colorScheme.onSurfaceVariant);

        return Scaffold(
          appBar: AppBar(
            title: Text(party.name),
            actions: [
              IconButton(
                tooltip: 'Download Statement PDF',
                onPressed: () => _exportPartyStatementPdf(
                  context,
                  ref,
                  party: party,
                  timeline: timeline,
                  netBalance: netBalance,
                  business: business,
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
              ),
              IconButton(
                tooltip: 'Edit party',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ClientFormScreen(existingClient: party),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Balance Summary & One-Tap Reminder Banner
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isReceivable
                                          ? 'To Receive'
                                          : (isPayable
                                              ? 'To Pay'
                                              : 'Settled'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: balanceColor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppFormatters.currency(
                                        netBalance.abs(),
                                        symbol: symbol,
                                      ),
                                      style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        color: balanceColor,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                    if (hasInvoiceTotals) ...[
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 4,
                                        children: [
                                          Text(
                                            'Paid: ${AppFormatters.currency(totalPaid, symbol: symbol)}',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.emeraldGreen,
                                              fontFeatures:
                                                  AppTheme.tabularNums,
                                            ),
                                          ),
                                          Text(
                                            'Due: ${AppFormatters.currency(totalDue, symbol: symbol)}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: totalDue > 0.01
                                                  ? AppTheme.roseRed
                                                  : AppTheme.emeraldGreen,
                                              fontFeatures:
                                                  AppTheme.tabularNums,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (party.phone != null &&
                                        party.phone!.isNotEmpty)
                                      Text(
                                        '${party.partyType.label}  •  ${party.phone}'
                                        '${party.panNumber != null && party.panNumber!.isNotEmpty ? '  •  PAN: ${party.panNumber}' : ''}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                                if (isReceivable)
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.emeraldGreen,
                                    ),
                                    onPressed: () => _showReminderDialog(
                                      context,
                                      party: party,
                                      dueAmount: netBalance,
                                      business: business,
                                    ),
                                    icon: const Icon(
                                      Icons.notifications_active_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      AppStrings.sendReminder(uiPrefs.language),
                                    ),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => AddReminderDialog.show(
                                    context,
                                    initialTitle:
                                        'Follow up with ${party.name}',
                                    initialCategory: ReminderCategory.party,
                                    linkedId: party.id,
                                    initialNotes: isReceivable
                                        ? 'To Receive: ${AppFormatters.currency(netBalance, symbol: symbol)}'
                                        : (isPayable
                                            ? 'To Pay: ${AppFormatters.currency(netBalance.abs(), symbol: symbol)}'
                                            : ''),
                                  ),
                                  icon: const Icon(
                                    Icons.schedule_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Set reminder'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Divider(),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                FilledButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CreateInvoiceScreen(
                                          preselectedClientId: party.id,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.receipt_long_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('New invoice'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.emeraldGreen,
                                  ),
                                  onPressed: () => RecordLedgerEntrySheet.show(
                                    context,
                                    initialType: LedgerEntryType.paymentIn,
                                    preselectedPartyId: party.id,
                                    suggestedAmount:
                                        isReceivable ? netBalance : null,
                                  ),
                                  icon: const Icon(
                                    Icons.south_west_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Payment in'),
                                ),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.roseRed,
                                  ),
                                  onPressed: () => RecordLedgerEntrySheet.show(
                                    context,
                                    initialType: LedgerEntryType.paymentOut,
                                    preselectedPartyId: party.id,
                                    suggestedAmount:
                                        isPayable ? netBalance.abs() : null,
                                  ),
                                  icon: const Icon(
                                    Icons.north_east_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Payment out'),
                                ),
                                if (party.isSupplier)
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        RecordLedgerEntrySheet.show(
                                      context,
                                      initialType: LedgerEntryType.purchase,
                                      preselectedPartyId: party.id,
                                    ),
                                    icon: const Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Add purchase bill'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Chronological Transaction Timeline with Running Balance
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Transaction timeline & running balance',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (timeline.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 28),
                                child: Center(
                                  child: Text(
                                    'No transactions recorded for ${party.name} yet.',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              )
                            else
                              for (int i = 0; i < timeline.length; i++) ...[
                                if (i > 0) const Divider(height: 20),
                                _TimelineEntryTile(
                                  row: timeline[i],
                                  symbol: symbol,
                                  calendarMode: uiPrefs.calendarMode,
                                  nepali: uiPrefs.isNepali,
                                  onTapInvoice: timeline[i].invoiceId == null
                                      ? null
                                      : () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  InvoiceDetailScreen(
                                                invoiceId:
                                                    timeline[i].invoiceId!,
                                              ),
                                            ),
                                          );
                                        },
                                ),
                              ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TimelineEntryTile extends StatelessWidget {
  const _TimelineEntryTile({
    required this.row,
    required this.symbol,
    required this.calendarMode,
    required this.nepali,
    this.onTapInvoice,
  });

  final KhataTimelineRow row;
  final String symbol;
  final CalendarMode calendarMode;
  final bool nepali;
  final VoidCallback? onTapInvoice;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDebit = row.debitReceivable > 0;
    final amount = isDebit ? row.debitReceivable : row.creditReceived;
    final amtColor = isDebit ? AppTheme.primaryIndigo : AppTheme.emeraldGreen;

    return InkWell(
      onTap: onTapInvoice,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: amtColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isDebit
                    ? Icons.arrow_outward_rounded
                    : Icons.south_west_rounded,
                size: 18,
                color: amtColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${BsDateConverter.formatDate(row.date, mode: calendarMode, nepali: nepali)}'
                    '${row.subtitle.isNotEmpty ? '  •  ${row.subtitle}' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isDebit ? '+' : '-'}${AppFormatters.currency(amount, symbol: symbol)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: amtColor,
                    fontFeatures: AppTheme.tabularNums,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bal: ${AppFormatters.currency(row.runningBalance.abs(), symbol: symbol)} ${row.runningBalance >= 0 ? 'To Rec' : 'To Pay'}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: row.runningBalance >= 0
                        ? AppTheme.emeraldGreen
                        : AppTheme.roseRed,
                    fontFeatures: AppTheme.tabularNums,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
