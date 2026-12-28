import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/bs_date_converter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../../ledger/data/ledger_repository.dart';
import '../../../ledger/presentation/widgets/record_ledger_entry_sheet.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../reminders/presentation/reminders_ui.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/services/invoice_duplicator.dart';
import '../providers/invoice_providers.dart';
import '../widgets/invoice_status_badge.dart';
import 'create_invoice_screen.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  const InvoiceDetailScreen({
    super.key,
    required this.invoiceId,
  });

  final int invoiceId;

  @override
  ConsumerState<InvoiceDetailScreen> createState() =>
      _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  bool _isBusy = false;
  InvoiceTemplate? _previewTemplate;

  Future<void> _togglePaidStatus(Invoice invoice) async {
    final nextStatus = invoice.status == InvoiceStatus.paid
        ? InvoiceStatus.sent
        : InvoiceStatus.paid;
    await ref
        .read(invoicesProvider.notifier)
        .markStatus(widget.invoiceId, nextStatus);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status updated to ${nextStatus.label}.')),
    );
  }

  Future<void> _convertEstimateToInvoice(Invoice estimate) async {
    setState(() => _isBusy = true);
    try {
      final converted = await ref
          .read(invoicesProvider.notifier)
          .convertEstimateToInvoice(widget.invoiceId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Converted to Invoice ${converted.invoiceNumber} & deducted stock!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Conversion failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _duplicateInvoice(
    Invoice source,
    BusinessProfile business,
  ) async {
    setState(() => _isBusy = true);
    try {
      final nextNum = await ref
          .read(invoiceRepositoryProvider)
          .generateNextInvoiceNumber(prefix: business.invoicePrefix);
      final cloned = InvoiceDuplicator.duplicate(
        source,
        nextInvoiceNumber:
            source.isEstimate ? nextNum.replaceFirst('INV', 'EST') : nextNum,
        issueDate: DateTime.now(),
      );
      final newId =
          await ref.read(invoicesProvider.notifier).createInvoice(cloned);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Duplicated as ${cloned.invoiceNumber}.')),
      );
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(invoiceId: newId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Duplicate failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _confirmDelete(Invoice invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${invoice.isEstimate ? 'estimate' : 'invoice'}?'),
        content: Text(
          'Permanently delete ${invoice.invoiceNumber}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.roseRed),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(invoicesProvider.notifier).deleteInvoice(widget.invoiceId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _openInteractivePdfPreview({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
    required InvoiceTemplate activeTemplate,
  }) {
    final pdfService = ref.read(pdfInvoiceServiceProvider);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(
              '${invoice.invoiceNumber} — ${activeTemplate.label}',
            ),
          ),
          body: PdfPreview(
            initialPageFormat: activeTemplate == InvoiceTemplate.thermal80
                ? PdfPageFormat.roll80
                : PdfPageFormat.a4,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            pdfFileName: '${invoice.invoiceNumber}.pdf',
            build: (_) => pdfService.generateInvoicePdf(
              invoice: invoice,
              business: business,
              client: client,
              overrideTemplate: activeTemplate,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoiceAsync = ref.watch(invoiceDetailProvider(widget.invoiceId));
    final business =
        ref.watch(businessProfileProvider).valueOrNull ?? BusinessProfile.defaults();
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final symbol = business.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    return invoiceAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Document')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Document')),
        body: Center(child: Text('Error: $err')),
      ),
      data: (invoice) {
        if (invoice == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Document')),
            body: const Center(child: Text('Not found.')),
          );
        }

        final activeTemplate = _previewTemplate ?? invoice.template;
        final client =
            ref.watch(clientByIdProvider(invoice.clientId)).valueOrNull;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              invoice.invoiceNumber,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Duplicate',
                onPressed: _isBusy
                    ? null
                    : () => _duplicateInvoice(invoice, business),
                icon: const Icon(Icons.copy_all_rounded),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CreateInvoiceScreen(existingInvoice: invoice),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _confirmDelete(invoice),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppTheme.roseRed,
                ),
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
                    // Status, Convert Estimate, Duplicate & Record Payment Banner
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (invoice.isEstimate)
                                  Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFF6FF),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Estimate / Quotation',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primaryIndigo,
                                      ),
                                    ),
                                  ),
                                InvoiceStatusBadge(status: invoice.status),
                                const SizedBox(width: 10),
                                Text(
                                  'Due ${BsDateConverter.formatDate(invoice.dueDate, mode: uiPrefs.calendarMode, nepali: uiPrefs.isNepali)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (invoice.isEstimate)
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppTheme.emeraldGreen,
                                    ),
                                    onPressed: _isBusy
                                        ? null
                                        : () => _convertEstimateToInvoice(
                                              invoice,
                                            ),
                                    icon: const Icon(
                                      Icons.transform_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Convert to Invoice'),
                                  )
                                else ...[
                                  if (invoice.balanceDue > 0.01)
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppTheme.emeraldGreen,
                                      ),
                                      onPressed: () =>
                                          RecordLedgerEntrySheet.show(
                                        context,
                                        initialType: LedgerEntryType.paymentIn,
                                        preselectedPartyId: invoice.clientId,
                                        linkedInvoiceId: invoice.id,
                                        suggestedAmount: invoice.balanceDue,
                                        suggestedNotes:
                                            'Payment for ${invoice.invoiceNumber}',
                                      ),
                                      icon: const Icon(
                                        Icons.add_card_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Record payment'),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _togglePaidStatus(invoice),
                                    icon: Icon(
                                      invoice.status == InvoiceStatus.paid
                                          ? Icons.undo_rounded
                                          : Icons.check_circle_outline_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      invoice.status == InvoiceStatus.paid
                                          ? 'Mark unpaid'
                                          : 'Mark full paid',
                                    ),
                                  ),
                                ],
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CreateInvoiceScreen(
                                          existingInvoice: invoice,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Edit'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => AddReminderDialog.show(
                                    context,
                                    initialTitle:
                                        'Follow up ${invoice.invoiceNumber}',
                                    initialCategory: ReminderCategory.invoice,
                                    linkedId: invoice.id,
                                    initialDueAt: invoice.dueDate,
                                    initialNotes: invoice.balanceDue > 0.01
                                        ? 'Due: ${AppFormatters.currency(invoice.balanceDue, symbol: symbol)}'
                                        : '',
                                  ),
                                  icon: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Remind'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isBusy
                                      ? null
                                      : () =>
                                          _duplicateInvoice(invoice, business),
                                  icon: const Icon(
                                    Icons.copy_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Duplicate'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Template Switcher & PDF Export Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                const Text(
                                  'PDF template & print / export',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: InvoiceTemplate.values.map((t) {
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: ChoiceChip(
                                          label: Text(t.label),
                                          selected: activeTemplate == t,
                                          onSelected: (_) => setState(
                                            () => _previewTemplate = t,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => _openInteractivePdfPreview(
                                    invoice: invoice,
                                    business: business,
                                    client: client,
                                    activeTemplate: activeTemplate,
                                  ),
                                  icon: const Icon(
                                    Icons.picture_as_pdf_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Preview PDF'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => ref
                                      .read(pdfInvoiceServiceProvider)
                                      .printInvoice(
                                        invoice: invoice,
                                        business: business,
                                        client: client,
                                        overrideTemplate: activeTemplate,
                                      ),
                                  icon: const Icon(
                                    Icons.print_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Print'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final path = await ref
                                        .read(pdfInvoiceServiceProvider)
                                        .savePdfToDevice(
                                          invoice: invoice,
                                          business: business,
                                          client: client,
                                          overrideTemplate: activeTemplate,
                                        );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Saved PDF to $path'),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Download PDF'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Invoice Sheet Summary
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Billed to',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        client?.name ??
                                            invoice.clientName ??
                                            'Party #${invoice.clientId}',
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (client?.panNumber != null &&
                                          client!.panNumber!.isNotEmpty)
                                        Text(
                                          'PAN/VAT: ${client.panNumber}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      if (client?.phone != null &&
                                          client!.phone!.isNotEmpty)
                                        Text(
                                          client.phone!,
                                          style: TextStyle(
                                            fontSize: 13,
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
                                      'Issued: ${BsDateConverter.formatDate(invoice.issueDate, mode: uiPrefs.calendarMode, nepali: uiPrefs.isNepali)}',
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Due: ${BsDateConverter.formatDate(invoice.dueDate, mode: uiPrefs.calendarMode, nepali: uiPrefs.isNepali)}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Divider(),
                            ),
                            for (final item in invoice.items) ...[
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 7),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: Row(
                                        children: [
                                          if (item.imageUrl != null &&
                                              item.imageUrl!.trim().isNotEmpty) ...[
                                            Container(
                                              width: 40,
                                              height: 40,
                                              margin: const EdgeInsets.only(
                                                right: 10,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme
                                                    .surfaceContainerLow,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: colorScheme
                                                      .outlineVariant,
                                                ),
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: Image.network(
                                                item.imageUrl!,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    Icon(
                                                  Icons.broken_image_outlined,
                                                  size: 18,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                          Expanded(
                                            child: Text(
                                              item.description,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        '${AppFormatters.quantity(item.quantity)} ${item.unit} × ${AppFormatters.currency(item.unitPrice, symbol: symbol)}'
                                        '${item.itemDiscount > 0 ? ' (-${AppFormatters.currency(item.itemDiscount, symbol: symbol)})' : ''}',
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        AppFormatters.currency(
                                          item.lineTotal,
                                          symbol: symbol,
                                        ),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(),
                            ],
                            const SizedBox(height: 12),
                            _TotalLine(
                              label: 'Subtotal',
                              value: AppFormatters.currency(
                                invoice.subtotal,
                                symbol: symbol,
                              ),
                            ),
                            if (invoice.discount > 0) ...[
                              const SizedBox(height: 6),
                              _TotalLine(
                                label: 'Bill discount',
                                value:
                                    '-${AppFormatters.currency(invoice.discount, symbol: symbol)}',
                              ),
                            ],
                            if (invoice.taxRate > 0 ||
                                invoice.taxAmount > 0) ...[
                              const SizedBox(height: 6),
                              _TotalLine(
                                label:
                                    'VAT (${AppFormatters.percent(invoice.taxRate)})',
                                value: AppFormatters.currency(
                                  invoice.taxAmount,
                                  symbol: symbol,
                                ),
                              ),
                            ],
                            if (invoice.shippingCharge > 0) ...[
                              const SizedBox(height: 6),
                              _TotalLine(
                                label: 'Shipping / additional charges',
                                value: AppFormatters.currency(
                                  invoice.shippingCharge,
                                  symbol: symbol,
                                ),
                              ),
                            ],
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(),
                            ),
                            _TotalLine(
                              label: 'Grand total',
                              value: AppFormatters.currency(
                                invoice.grandTotal,
                                symbol: symbol,
                              ),
                              bold: true,
                            ),
                            if (!invoice.isEstimate) ...[
                              const SizedBox(height: 6),
                              _TotalLine(
                                label: 'Paid amount',
                                value: AppFormatters.currency(
                                  invoice.effectivePaid,
                                  symbol: symbol,
                                ),
                                color: AppTheme.emeraldGreen,
                              ),
                              const SizedBox(height: 6),
                              _TotalLine(
                                label: 'Balance due',
                                value: AppFormatters.currency(
                                  invoice.balanceDue,
                                  symbol: symbol,
                                ),
                                bold: true,
                                color: invoice.balanceDue > 0
                                    ? AppTheme.roseRed
                                    : AppTheme.emeraldGreen,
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

class _TotalLine extends StatelessWidget {
  const _TotalLine({
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 15.5 : 13.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: bold ? cs.onSurface : cs.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 17.5 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: color ?? (bold ? cs.primary : cs.onSurface),
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ],
    );
  }
}
