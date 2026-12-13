import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../business_profile/domain/entities/business_profile.dart';
import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../../clients/domain/entities/client.dart';
import '../../../clients/presentation/providers/client_providers.dart';
import '../../domain/entities/invoice.dart';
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

  Future<void> _togglePaidStatus(Invoice invoice) async {
    final nextStatus = invoice.status == InvoiceStatus.paid
        ? InvoiceStatus.unpaid
        : InvoiceStatus.paid;
    await ref
        .read(invoicesProvider.notifier)
        .markStatus(widget.invoiceId, nextStatus);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Marked invoice as ${nextStatus.label}.')),
    );
  }

  Future<void> _confirmDelete(Invoice invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete invoice?'),
        content: Text(
          'Permanently delete ${invoice.invoiceNumber}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete invoice'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref.read(invoicesProvider.notifier).deleteInvoice(widget.invoiceId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _savePdfToDevice({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    setState(() => _isBusy = true);
    try {
      final file = await ref.read(pdfInvoiceServiceProvider).savePdfToDevice(
            invoice: invoice,
            business: business,
            client: client,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved A4 PDF to ${file.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _printPdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    try {
      await ref.read(pdfInvoiceServiceProvider).printInvoice(
            invoice: invoice,
            business: business,
            client: client,
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Print error: $e')),
      );
    }
  }

  Future<void> _sharePdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    try {
      await ref.read(pdfInvoiceServiceProvider).shareInvoicePdf(
            invoice: invoice,
            business: business,
            client: client,
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Share error: $e')),
      );
    }
  }

  void _openInteractivePdfPreview({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) {
    final pdfService = ref.read(pdfInvoiceServiceProvider);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text('${invoice.invoiceNumber} — A4 PDF'),
          ),
          body: PdfPreview(
            initialPageFormat: PdfPageFormat.a4,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            pdfFileName: '${invoice.invoiceNumber}.pdf',
            build: (_) => pdfService.generateInvoicePdf(
              invoice: invoice,
              business: business,
              client: client,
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
    final symbol = business.currencySymbol;
    final colorScheme = Theme.of(context).colorScheme;

    return invoiceAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Invoice')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Invoice')),
        body: Center(child: Text('Error loading invoice: $err')),
      ),
      data: (invoice) {
        if (invoice == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Invoice')),
            body: const Center(child: Text('Invoice not found.')),
          );
        }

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
                tooltip: 'Edit invoice',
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
                tooltip: 'Delete invoice',
                onPressed: () => _confirmDelete(invoice),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Status & Primary Action Banner
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InvoiceStatusBadge(status: invoice.status),
                                const SizedBox(width: 12),
                                Text(
                                  'Due ${AppFormatters.date(invoice.dueDate)}',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: colorScheme.onSurfaceVariant,
                                    fontFeatures: AppTheme.tabularNums,
                                  ),
                                ),
                              ],
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _togglePaidStatus(invoice),
                              icon: Icon(
                                invoice.status == InvoiceStatus.paid
                                    ? Icons.undo_rounded
                                    : Icons.check_circle_outline_rounded,
                                size: 18,
                              ),
                              label: Text(
                                invoice.status == InvoiceStatus.paid
                                    ? 'Mark unpaid'
                                    : 'Mark as paid',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Offline PDF Export Actions Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Offline A4 PDF actions',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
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
                                  ),
                                  icon: const Icon(
                                    Icons.picture_as_pdf_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Preview PDF'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isBusy
                                      ? null
                                      : () => _printPdf(
                                            invoice: invoice,
                                            business: business,
                                            client: client,
                                          ),
                                  icon: const Icon(
                                    Icons.print_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Print'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isBusy
                                      ? null
                                      : () => _savePdfToDevice(
                                            invoice: invoice,
                                            business: business,
                                            client: client,
                                          ),
                                  icon: const Icon(
                                    Icons.save_alt_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Save to device'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isBusy
                                      ? null
                                      : () => _sharePdf(
                                            invoice: invoice,
                                            business: business,
                                            client: client,
                                          ),
                                  icon: const Icon(
                                    Icons.ios_share_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Share offline'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Main Invoice Sheet Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Billed to',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        client?.name ??
                                            invoice.clientName ??
                                            'Client #${invoice.clientId}',
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (client?.phone != null &&
                                          client!.phone!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          client.phone!,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                      if (client?.email != null &&
                                          client!.email!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          client.email!,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                      if (client?.address != null &&
                                          client!.address!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          client.address!,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Issued: ${AppFormatters.date(invoice.issueDate)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: colorScheme.onSurfaceVariant,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Due: ${AppFormatters.date(invoice.dueDate)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface,
                                        fontFeatures: AppTheme.tabularNums,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 18),
                              child: Divider(),
                            ),

                            // Itemized table header
                            Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    'Description',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Qty × Price',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Amount',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            for (final item in invoice.items) ...[
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: Text(
                                        item.description,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${AppFormatters.quantity(item.quantity)} × ${AppFormatters.currency(item.unitPrice, symbol: symbol)}',
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: colorScheme.onSurfaceVariant,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        AppFormatters.currency(
                                          item.lineTotal,
                                          symbol: symbol,
                                        ),
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: AppTheme.tabularNums,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(),
                            ],

                            const SizedBox(height: 14),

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
                                label: 'Discount',
                                value:
                                    '-${AppFormatters.currency(invoice.discount, symbol: symbol)}',
                              ),
                            ],
                            if (invoice.taxRate > 0 ||
                                invoice.taxAmount > 0) ...[
                              const SizedBox(height: 6),
                              _TotalLine(
                                label:
                                    'Tax (${AppFormatters.percent(invoice.taxRate)})',
                                value: AppFormatters.currency(
                                  invoice.taxAmount,
                                  symbol: symbol,
                                ),
                              ),
                            ],
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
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

                            if (invoice.notes != null &&
                                invoice.notes!.trim().isNotEmpty) ...[
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Notes',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      invoice.notes!,
                                      style: const TextStyle(fontSize: 13.5),
                                    ),
                                  ],
                                ),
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
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: bold ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 18 : 14.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: bold ? colorScheme.primary : colorScheme.onSurface,
            fontFeatures: AppTheme.tabularNums,
          ),
        ),
      ],
    );
  }
}
