import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/localization/bs_date_converter.dart';
import '../../../core/utils/amount_in_words.dart';
import '../../../core/utils/local_file_io.dart';
import '../../business_profile/domain/entities/business_profile.dart';
import '../../clients/domain/entities/client.dart';
import '../domain/entities/invoice.dart';

/// 100% offline PDF generator supporting 3 customizable invoice templates
/// (`Modern Minimal`, `Classic Ledger`, `Compact Thermal 80mm`) plus business reports.
class PdfInvoiceService {
  const PdfInvoiceService();

  static final DateFormat _dateFmt = DateFormat('dd MMM yyyy');
  static final NumberFormat _moneyFmt = NumberFormat('#,##0.00');
  static final NumberFormat _qtyFmt = NumberFormat('#,##0.##');

  String _pdfSafeMoney(double amount, String symbol) {
    final trimmed = symbol.trim();
    String safeSymbol;
    if (trimmed.isEmpty || trimmed == '₹' || trimmed.toUpperCase() == 'NPR') {
      safeSymbol = 'Rs. ';
    } else if (trimmed.codeUnits.any((c) => c > 255)) {
      safeSymbol = 'Rs. ';
    } else {
      final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(trimmed);
      safeSymbol = needsSpace ? '$trimmed ' : trimmed;
    }
    final prefix = amount < 0 ? '-' : '';
    return '$prefix$safeSymbol${_moneyFmt.format(amount.abs())}';
  }

  pw.MemoryImage? _tryDecodeBase64Image(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      final cleaned = trimmed.contains(',') ? trimmed.split(',').last : trimmed;
      return pw.MemoryImage(base64Decode(cleaned));
    } catch (_) {
      return null;
    }
  }

  /// Generates PDF bytes for the selected template (`MODERN`, `CLASSIC`, `THERMAL80`).
  Future<Uint8List> generateInvoicePdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
    InvoiceTemplate? overrideTemplate,
  }) async {
    final activeTemplate = overrideTemplate ?? invoice.template;
    return switch (activeTemplate) {
      InvoiceTemplate.thermal80 => _buildThermal80Pdf(
          invoice: invoice,
          business: business,
          client: client,
        ),
      InvoiceTemplate.classic => _buildA4Pdf(
          invoice: invoice,
          business: business,
          client: client,
          isClassic: true,
        ),
      InvoiceTemplate.modern => _buildA4Pdf(
          invoice: invoice,
          business: business,
          client: client,
          isClassic: false,
        ),
    };
  }

  Future<Uint8List> _buildThermal80Pdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    final pdf = pw.Document(title: invoice.invoiceNumber);
    final symbol = business.currencySymbol;
    final clientName =
        client?.name ?? invoice.clientName ?? 'Walk-in Customer';
    final bsIssue = BsDateConverter.adToBs(invoice.issueDate).format();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                business.businessName.isEmpty
                    ? 'Business'
                    : business.businessName,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            if (business.address.trim().isNotEmpty)
              pw.Center(
                child: pw.Text(
                  business.address.trim(),
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            if (business.phone.trim().isNotEmpty)
              pw.Center(
                child: pw.Text(
                  'Tel: ${business.phone.trim()}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            if (business.panNumber.trim().isNotEmpty)
              pw.Center(
                child: pw.Text(
                  'PAN/VAT: ${business.panNumber.trim()}',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            pw.SizedBox(height: 6),
            pw.Divider(thickness: 0.6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  invoice.isEstimate ? 'ESTIMATE' : 'TAX INVOICE',
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  invoice.invoiceNumber,
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
            pw.Text(
              'Date: $bsIssue (${_dateFmt.format(invoice.issueDate)})',
              style: const pw.TextStyle(fontSize: 7.5),
            ),
            pw.Text(
              'Party: $clientName',
              style: const pw.TextStyle(fontSize: 8),
            ),
            if (client?.panNumber != null && client!.panNumber!.isNotEmpty)
              pw.Text(
                'Buyer PAN: ${client.panNumber}',
                style: const pw.TextStyle(fontSize: 7.5),
              ),
            pw.Divider(thickness: 0.6),
            for (final item in invoice.items) ...[
              pw.Text(
                item.description,
                style: const pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    '${_qtyFmt.format(item.quantity)} ${item.unit} x ${_pdfSafeMoney(item.unitPrice, symbol)}'
                    '${item.itemDiscount > 0 ? ' (-${_pdfSafeMoney(item.itemDiscount, symbol)})' : ''}',
                    style: const pw.TextStyle(fontSize: 7.5),
                  ),
                  pw.Text(
                    _pdfSafeMoney(item.lineTotal, symbol),
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
            ],
            pw.Divider(thickness: 0.6),
            _thermalRow('Subtotal', _pdfSafeMoney(invoice.subtotal, symbol)),
            if (invoice.discount > 0)
              _thermalRow(
                'Discount',
                '-${_pdfSafeMoney(invoice.discount, symbol)}',
              ),
            if (invoice.taxRate > 0 || invoice.taxAmount > 0)
              _thermalRow(
                'VAT (${_qtyFmt.format(invoice.taxRate)}%)',
                _pdfSafeMoney(invoice.taxAmount, symbol),
              ),
            if (invoice.shippingCharge > 0)
              _thermalRow(
                'Shipping/Charges',
                _pdfSafeMoney(invoice.shippingCharge, symbol),
              ),
            pw.Divider(thickness: 0.8),
            _thermalRow(
              'GRAND TOTAL',
              _pdfSafeMoney(invoice.grandTotal, symbol),
              bold: true,
            ),
            if (!invoice.isEstimate) ...[
              _thermalRow(
                'Paid',
                _pdfSafeMoney(invoice.effectivePaid, symbol),
              ),
              _thermalRow(
                'Balance Due',
                _pdfSafeMoney(invoice.balanceDue, symbol),
                bold: invoice.balanceDue > 0,
              ),
            ],
            if (business.paymentQrData.trim().isNotEmpty) ...[
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: business.paymentQrData.trim(),
                  width: 78,
                  height: 78,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Center(
                child: pw.Text(
                  'Scan to Pay',
                  style: const pw.TextStyle(fontSize: 7.5),
                ),
              ),
            ],
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Text(
                invoice.notes?.trim().isNotEmpty == true
                    ? invoice.notes!.trim()
                    : 'Thank you for your business!',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 7.5),
              ),
            ),
          ],
        ),
      ),
    );
    return pdf.save();
  }

  Future<Uint8List> _buildA4Pdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
    required bool isClassic,
  }) async {
    final pdf = pw.Document(
      title: invoice.invoiceNumber,
      author: business.businessName,
    );

    final inkColor = PdfColor.fromHex('#0F172A');
    final mutedColor = PdfColor.fromHex('#475569');
    final borderColor = PdfColor.fromHex(isClassic ? '#94A3B8' : '#E2E8F0');
    final subtleBg = PdfColor.fromHex('#F8FAFC');
    final accentColor =
        PdfColor.fromHex(isClassic ? '#0F172A' : '#1E40AF');
    final emeraldColor = PdfColor.fromHex('#059669');
    final roseColor = PdfColor.fromHex('#E11D48');

    final (statusBg, statusFg) = switch (invoice.status) {
      InvoiceStatus.paid => (
          PdfColor.fromHex('#ECFDF5'),
          emeraldColor,
        ),
      InvoiceStatus.overdue => (
          PdfColor.fromHex('#FFF1F2'),
          roseColor,
        ),
      InvoiceStatus.partial => (
          PdfColor.fromHex('#FFFBEB'),
          PdfColor.fromHex('#B45309'),
        ),
      InvoiceStatus.draft => (
          PdfColor.fromHex('#F1F5F9'),
          mutedColor,
        ),
      InvoiceStatus.sent || InvoiceStatus.unpaid => (
          PdfColor.fromHex('#EFF6FF'),
          PdfColor.fromHex('#1E40AF'),
        ),
    };

    final logoImage = _tryDecodeBase64Image(business.logoBase64);
    final signatureImage = _tryDecodeBase64Image(business.signatureBase64);
    final clientDisplayName =
        client?.name ?? invoice.clientName ?? 'Client #${invoice.clientId}';
    final symbol = business.currencySymbol;
    final bsIssue = BsDateConverter.adToBs(invoice.issueDate).format();
    final bsDue = BsDateConverter.adToBs(invoice.dueDate).format();
    final docTitle = invoice.isEstimate
        ? 'ESTIMATE / QUOTATION'
        : (invoice.vatEnabled ? 'TAX INVOICE' : 'INVOICE');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 38, vertical: 34),
        build: (context) => [
          // Header
          pw.Container(
            padding: isClassic ? const pw.EdgeInsets.all(14) : pw.EdgeInsets.zero,
            decoration: isClassic
                ? pw.BoxDecoration(
                    border: pw.Border.all(color: borderColor, width: 1),
                    color: subtleBg,
                  )
                : null,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  flex: 3,
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logoImage != null) ...[
                        pw.Container(
                          width: 48,
                          height: 48,
                          margin: const pw.EdgeInsets.only(right: 12),
                          child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                        ),
                      ],
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              business.businessName.isEmpty
                                  ? 'Business'
                                  : business.businessName,
                              style: pw.TextStyle(
                                fontSize: 19,
                                fontWeight: pw.FontWeight.bold,
                                color: inkColor,
                              ),
                            ),
                            if (business.address.trim().isNotEmpty) ...[
                              pw.SizedBox(height: 3),
                              pw.Text(
                                business.address.trim(),
                                style: pw.TextStyle(
                                  fontSize: 9.5,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                            if (business.phone.trim().isNotEmpty ||
                                business.email.trim().isNotEmpty) ...[
                              pw.SizedBox(height: 2),
                              pw.Text(
                                [
                                  if (business.phone.trim().isNotEmpty)
                                    business.phone.trim(),
                                  if (business.email.trim().isNotEmpty)
                                    business.email.trim(),
                                ].join('  |  '),
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: mutedColor,
                                ),
                              ),
                            ],
                            if (business.panNumber.trim().isNotEmpty) ...[
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'PAN / VAT No: ${business.panNumber.trim()}',
                                style: pw.TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: pw.FontWeight.bold,
                                  color: inkColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      docTitle,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      invoice.invoiceNumber,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: inkColor,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: pw.BoxDecoration(
                        color: statusBg,
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        invoice.status.label.toUpperCase(),
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: statusFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 18),
          if (!isClassic) ...[
            pw.Divider(color: borderColor, thickness: 0.8),
            pw.SizedBox(height: 14),
          ],

          // Bill To & Dual Dates
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Billed to',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: mutedColor,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      clientDisplayName,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: inkColor,
                      ),
                    ),
                    if (client?.panNumber != null &&
                        client!.panNumber!.trim().isNotEmpty)
                      pw.Text(
                        'Buyer PAN/VAT: ${client.panNumber!.trim()}',
                        style: pw.TextStyle(fontSize: 9, color: inkColor),
                      ),
                    if (client?.address != null &&
                        client!.address!.trim().isNotEmpty)
                      pw.Text(
                        client.address!.trim(),
                        style: pw.TextStyle(fontSize: 9, color: mutedColor),
                      ),
                    if (client?.phone != null &&
                        client!.phone!.trim().isNotEmpty)
                      pw.Text(
                        client.phone!.trim(),
                        style: pw.TextStyle(fontSize: 9, color: mutedColor),
                      ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  _metaPair(
                    'Issue date',
                    '$bsIssue (${_dateFmt.format(invoice.issueDate)})',
                    mutedColor,
                    inkColor,
                  ),
                  pw.SizedBox(height: 5),
                  _metaPair(
                    invoice.isEstimate ? 'Valid until' : 'Due date',
                    '$bsDue (${_dateFmt.format(invoice.dueDate)})',
                    mutedColor,
                    inkColor,
                  ),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 20),

          // Line Items Table
          pw.Table(
            border: isClassic
                ? pw.TableBorder.all(color: borderColor, width: 0.7)
                : pw.TableBorder(
                    horizontalInside:
                        pw.BorderSide(color: borderColor, width: 0.5),
                    bottom: pw.BorderSide(color: borderColor, width: 0.8),
                  ),
            columnWidths: const {
              0: pw.FixedColumnWidth(26),
              1: pw.FlexColumnWidth(4),
              2: pw.FixedColumnWidth(56),
              3: pw.FixedColumnWidth(76),
              4: pw.FixedColumnWidth(66),
              5: pw.FixedColumnWidth(88),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: subtleBg),
                children: [
                  _tableHeader('#', inkColor),
                  _tableHeader('Item description', inkColor),
                  _tableHeader('Qty', inkColor, alignRight: true),
                  _tableHeader('Rate', inkColor, alignRight: true),
                  _tableHeader('Disc.', inkColor, alignRight: true),
                  _tableHeader('Amount', inkColor, alignRight: true),
                ],
              ),
              for (int i = 0; i < invoice.items.length; i++)
                pw.TableRow(
                  children: [
                    _tableCell('${i + 1}', mutedColor),
                    _tableCell(invoice.items[i].description, inkColor),
                    _tableCell(
                      '${_qtyFmt.format(invoice.items[i].quantity)} ${invoice.items[i].unit}',
                      inkColor,
                      alignRight: true,
                    ),
                    _tableCell(
                      _pdfSafeMoney(invoice.items[i].unitPrice, symbol),
                      inkColor,
                      alignRight: true,
                    ),
                    _tableCell(
                      invoice.items[i].itemDiscount > 0
                          ? _pdfSafeMoney(
                              invoice.items[i].itemDiscount,
                              symbol,
                            )
                          : '-',
                      mutedColor,
                      alignRight: true,
                    ),
                    _tableCell(
                      _pdfSafeMoney(invoice.items[i].lineTotal, symbol),
                      inkColor,
                      alignRight: true,
                      bold: true,
                    ),
                  ],
                ),
            ],
          ),

          pw.SizedBox(height: 16),

          // Bottom Split: QR + Words on Left, Financial Summary on Right
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Padding(
                  padding: const pw.EdgeInsets.only(right: 20),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'In words: ${AmountInWords.formatCurrencyWords(invoice.grandTotal)}',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontStyle: pw.FontStyle.italic,
                          color: mutedColor,
                        ),
                      ),
                      if (business.paymentQrData.trim().isNotEmpty) ...[
                        pw.SizedBox(height: 12),
                        pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: [
                            pw.Container(
                              padding: const pw.EdgeInsets.all(5),
                              decoration: pw.BoxDecoration(
                                border: pw.Border.all(
                                  color: borderColor,
                                  width: 0.8,
                                ),
                                borderRadius: pw.BorderRadius.circular(6),
                              ),
                              child: pw.BarcodeWidget(
                                barcode: pw.Barcode.qrCode(),
                                data: business.paymentQrData.trim(),
                                width: 64,
                                height: 64,
                              ),
                            ),
                            pw.SizedBox(width: 10),
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    'Scan to Pay (eSewa / Khalti / Fonepay)',
                                    style: pw.TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: pw.FontWeight.bold,
                                      color: inkColor,
                                    ),
                                  ),
                                  pw.SizedBox(height: 2),
                                  pw.Text(
                                    business.paymentQrData.trim(),
                                    style: pw.TextStyle(
                                      fontSize: 8,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              pw.Container(
                width: 225,
                child: pw.Column(
                  children: [
                    _totalRow(
                      'Subtotal',
                      _pdfSafeMoney(invoice.subtotal, symbol),
                      mutedColor,
                      inkColor,
                    ),
                    if (invoice.discount > 0) ...[
                      pw.SizedBox(height: 4),
                      _totalRow(
                        'Discount',
                        '-${_pdfSafeMoney(invoice.discount, symbol)}',
                        mutedColor,
                        inkColor,
                      ),
                    ],
                    if (invoice.taxRate > 0 || invoice.taxAmount > 0) ...[
                      pw.SizedBox(height: 4),
                      _totalRow(
                        'VAT (${_qtyFmt.format(invoice.taxRate)}%)',
                        _pdfSafeMoney(invoice.taxAmount, symbol),
                        mutedColor,
                        inkColor,
                      ),
                    ],
                    if (invoice.shippingCharge > 0) ...[
                      pw.SizedBox(height: 4),
                      _totalRow(
                        'Shipping / Extra',
                        _pdfSafeMoney(invoice.shippingCharge, symbol),
                        mutedColor,
                        inkColor,
                      ),
                    ],
                    pw.SizedBox(height: 6),
                    pw.Divider(color: inkColor, thickness: 1),
                    pw.SizedBox(height: 5),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Grand Total',
                          style: pw.TextStyle(
                            fontSize: 11.5,
                            fontWeight: pw.FontWeight.bold,
                            color: inkColor,
                          ),
                        ),
                        pw.Text(
                          _pdfSafeMoney(invoice.grandTotal, symbol),
                          style: pw.TextStyle(
                            fontSize: 12.5,
                            fontWeight: pw.FontWeight.bold,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                    if (!invoice.isEstimate) ...[
                      pw.SizedBox(height: 5),
                      _totalRow(
                        'Paid Amount',
                        _pdfSafeMoney(invoice.effectivePaid, symbol),
                        mutedColor,
                        emeraldColor,
                      ),
                      pw.SizedBox(height: 4),
                      _totalRow(
                        'Balance Due',
                        _pdfSafeMoney(invoice.balanceDue, symbol),
                        inkColor,
                        invoice.balanceDue > 0 ? roseColor : emeraldColor,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 24),

          // Notes + Authorized Digital Signature Row
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                flex: 3,
                child: (invoice.notes != null &&
                        invoice.notes!.trim().isNotEmpty)
                    ? pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          color: subtleBg,
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Notes & Terms',
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                fontWeight: pw.FontWeight.bold,
                                color: mutedColor,
                              ),
                            ),
                            pw.SizedBox(height: 3),
                            pw.Text(
                              invoice.notes!.trim(),
                              style: pw.TextStyle(fontSize: 9, color: inkColor),
                            ),
                          ],
                        ),
                      )
                    : pw.SizedBox(),
              ),
              pw.SizedBox(width: 24),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (signatureImage != null)
                    pw.Container(
                      width: 110,
                      height: 42,
                      child: pw.Image(signatureImage, fit: pw.BoxFit.contain),
                    )
                  else
                    pw.SizedBox(width: 110, height: 32),
                  pw.Container(
                    width: 120,
                    decoration: pw.BoxDecoration(
                      border: pw.Border(
                        top: pw.BorderSide(color: borderColor, width: 0.8),
                      ),
                    ),
                    padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text(
                      'Authorized Signature',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(fontSize: 8.5, color: mutedColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            '${invoice.invoiceNumber}  •  Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: mutedColor),
          ),
        ),
      ),
    );

    return pdf.save();
  }

  /// Generates & downloads/prints a clean tabular A4 PDF for any Business Report.
  Future<String> exportTabularReportPdf({
    required String reportTitle,
    required String subtitle,
    required BusinessProfile business,
    required List<String> headers,
    required List<List<String>> rows,
    required List<({String label, String value})> summaryMetrics,
    required String fileName,
  }) async {
    final pdf = pw.Document(title: reportTitle, author: business.businessName);
    final ink = PdfColor.fromHex('#0F172A');
    final muted = PdfColor.fromHex('#475569');
    final border = PdfColor.fromHex('#E2E8F0');
    final subtle = PdfColor.fromHex('#F8FAFC');
    final accent = PdfColor.fromHex('#1E40AF');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(34),
        build: (_) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    business.businessName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: ink,
                    ),
                  ),
                  if (business.panNumber.trim().isNotEmpty)
                    pw.Text(
                      'PAN/VAT: ${business.panNumber.trim()}',
                      style: pw.TextStyle(fontSize: 9, color: muted),
                    ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    reportTitle,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  pw.Text(
                    subtitle,
                    style: pw.TextStyle(fontSize: 9, color: muted),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          if (summaryMetrics.isNotEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: subtle,
                border: pw.Border.all(color: border, width: 0.8),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: summaryMetrics
                    .map(
                      (m) => pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            m.label,
                            style: pw.TextStyle(fontSize: 8.5, color: muted),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            m.value.replaceAll('₹', 'Rs. '),
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows
                .map(
                  (r) =>
                      r.map((cell) => cell.replaceAll('₹', 'Rs. ')).toList(),
                )
                .toList(),
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: ink,
            ),
            headerDecoration: pw.BoxDecoration(color: subtle),
            cellStyle: pw.TextStyle(fontSize: 8.5, color: ink),
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: border, width: 0.5),
              bottom: pw.BorderSide(color: border, width: 0.8),
            ),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    return saveBytesToDeviceSubdir(
      bytes: bytes,
      subdir: 'reports',
      fileName: fileName,
    );
  }

  /// Exports a UTF-8 CSV/Excel-compatible report file locally or via browser download.
  Future<String> exportCsvReport({
    required List<String> headers,
    required List<List<String>> rows,
    required String fileName,
  }) async {
    String esc(String v) {
      if (v.contains(',') || v.contains('"') || v.contains('\n')) {
        return '"${v.replaceAll('"', '""')}"';
      }
      return v;
    }

    final buf = StringBuffer()..writeln(headers.map(esc).join(','));
    for (final r in rows) {
      buf.writeln(r.map(esc).join(','));
    }
    // Prepend UTF-8 BOM so Microsoft Excel opens Nepali / Devanagari cleanly.
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(buf.toString())]);
    return saveBytesToDeviceSubdir(
      bytes: bytes,
      subdir: 'reports',
      fileName: fileName,
    );
  }

  Future<String> savePdfToDevice({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
    InvoiceTemplate? overrideTemplate,
  }) async {
    final bytes = await generateInvoicePdf(
      invoice: invoice,
      business: business,
      client: client,
      overrideTemplate: overrideTemplate,
    );
    final safeName =
        invoice.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return saveBytesToDeviceSubdir(
      bytes: bytes,
      subdir: 'invoices',
      fileName: '$safeName.pdf',
    );
  }

  Future<void> printInvoice({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
    InvoiceTemplate? overrideTemplate,
  }) async {
    final tpl = overrideTemplate ?? invoice.template;
    await Printing.layoutPdf(
      name: invoice.invoiceNumber,
      format: tpl == InvoiceTemplate.thermal80
          ? PdfPageFormat.roll80
          : PdfPageFormat.a4,
      onLayout: (_) => generateInvoicePdf(
        invoice: invoice,
        business: business,
        client: client,
        overrideTemplate: overrideTemplate,
      ),
    );
  }

  Future<void> shareInvoicePdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
    InvoiceTemplate? overrideTemplate,
  }) async {
    final bytes = await generateInvoicePdf(
      invoice: invoice,
      business: business,
      client: client,
      overrideTemplate: overrideTemplate,
    );
    final safeName =
        invoice.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    await Printing.sharePdf(bytes: bytes, filename: '$safeName.pdf');
  }

  static pw.Widget _thermalRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    final style = pw.TextStyle(
      fontSize: bold ? 9 : 8,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [pw.Text(label, style: style), pw.Text(value, style: style)],
      ),
    );
  }

  static pw.Widget _metaPair(
    String label,
    String value,
    PdfColor mutedColor,
    PdfColor inkColor,
  ) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Text(
          '$label: ',
          style: pw.TextStyle(fontSize: 9, color: mutedColor),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            color: inkColor,
          ),
        ),
      ],
    );
  }

  static pw.Widget _tableHeader(
    String text,
    PdfColor color, {
    bool alignRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6.5),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  static pw.Widget _tableCell(
    String text,
    PdfColor color, {
    bool alignRight = false,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }

  static pw.Widget _totalRow(
    String label,
    String value,
    PdfColor labelColor,
    PdfColor valueColor,
  ) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 9, color: labelColor)),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 9.5,
            fontWeight: pw.FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
