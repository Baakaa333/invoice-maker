import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../business_profile/domain/entities/business_profile.dart';
import '../../clients/domain/entities/client.dart';
import '../domain/entities/invoice.dart';

/// 100% offline A4 PDF invoice generator, printer, and file exporter.
///
/// Uses built-in PostScript Type1 Helvetica fonts bundled inside `package:pdf`
/// so zero network calls or external font downloads ever occur.
class PdfInvoiceService {
  const PdfInvoiceService();

  static final DateFormat _dateFmt = DateFormat('d MMM yyyy');
  static final NumberFormat _moneyFmt = NumberFormat('#,##0.00');
  static final NumberFormat _qtyFmt = NumberFormat('#,##0.##');

  /// Built-in PDF Helvetica supports Latin-1 / WinAnsi characters.
  /// Maps Unicode symbols outside WinAnsi (such as `₹`) to clean ASCII labels
  /// so offline PDFs never render missing-glyph boxes.
  String _pdfSafeMoney(double amount, String symbol) {
    final trimmed = symbol.trim();
    String safeSymbol;
    if (trimmed.isEmpty || trimmed == '₹') {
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

  /// Generates raw A4 PDF bytes completely offline.
  Future<Uint8List> generateInvoicePdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    final pdf = pw.Document(
      title: invoice.invoiceNumber,
      author: business.businessName,
      creator: business.businessName,
    );

    final inkColor = PdfColor.fromHex('#111827');
    final mutedColor = PdfColor.fromHex('#4B5563');
    final borderColor = PdfColor.fromHex('#D1D5DB');
    final subtleBg = PdfColor.fromHex('#F3F4F6');
    final accentColor = PdfColor.fromHex('#1D3B6B');

    final (statusBg, statusFg) = switch (invoice.status) {
      InvoiceStatus.paid => (
          PdfColor.fromHex('#E8F5EE'),
          PdfColor.fromHex('#135E38'),
        ),
      InvoiceStatus.overdue => (
          PdfColor.fromHex('#FDECEC'),
          PdfColor.fromHex('#9E1C1C'),
        ),
      InvoiceStatus.unpaid => (
          PdfColor.fromHex('#FEF4E5'),
          PdfColor.fromHex('#8A4B08'),
        ),
    };

    final clientDisplayName =
        client?.name ?? invoice.clientName ?? 'Client #${invoice.clientId}';
    final symbol = business.currencySymbol;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 38),
        build: (context) => [
          // Header: Business info + Invoice title & status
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
                      business.businessName.isEmpty
                          ? 'Business'
                          : business.businessName,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: inkColor,
                      ),
                    ),
                    if (business.address.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        business.address.trim(),
                        style: pw.TextStyle(fontSize: 9.5, color: mutedColor),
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
                        style: pw.TextStyle(fontSize: 9.5, color: mutedColor),
                      ),
                    ],
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Invoice',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    invoice.invoiceNumber,
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                      color: inkColor,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: pw.BoxDecoration(
                      color: statusBg,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      invoice.status.label,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: statusFg,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 22),
          pw.Divider(color: borderColor, thickness: 0.8),
          pw.SizedBox(height: 18),

          // Bill To & Dates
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
                    pw.SizedBox(height: 4),
                    pw.Text(
                      clientDisplayName,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: inkColor,
                      ),
                    ),
                    if (client?.address != null &&
                        client!.address!.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        client.address!.trim(),
                        style: pw.TextStyle(fontSize: 9.5, color: mutedColor),
                      ),
                    ],
                    if (client?.phone != null &&
                        client!.phone!.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        client.phone!.trim(),
                        style: pw.TextStyle(fontSize: 9.5, color: mutedColor),
                      ),
                    ],
                    if (client?.email != null &&
                        client!.email!.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        client.email!.trim(),
                        style: pw.TextStyle(fontSize: 9.5, color: mutedColor),
                      ),
                    ],
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  _metaPair(
                    'Issue date',
                    _dateFmt.format(invoice.issueDate),
                    mutedColor,
                    inkColor,
                  ),
                  pw.SizedBox(height: 6),
                  _metaPair(
                    'Due date',
                    _dateFmt.format(invoice.dueDate),
                    mutedColor,
                    inkColor,
                  ),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 24),

          // Itemized Table
          pw.Table(
            border: pw.TableBorder(
              horizontalInside: pw.BorderSide(color: borderColor, width: 0.5),
              bottom: pw.BorderSide(color: borderColor, width: 0.8),
            ),
            columnWidths: const {
              0: pw.FixedColumnWidth(28),
              1: pw.FlexColumnWidth(4),
              2: pw.FixedColumnWidth(58),
              3: pw.FixedColumnWidth(88),
              4: pw.FixedColumnWidth(96),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: subtleBg),
                children: [
                  _tableHeader('#', inkColor),
                  _tableHeader('Description', inkColor),
                  _tableHeader('Qty', inkColor, alignRight: true),
                  _tableHeader('Unit price', inkColor, alignRight: true),
                  _tableHeader('Line total', inkColor, alignRight: true),
                ],
              ),
              for (int i = 0; i < invoice.items.length; i++)
                pw.TableRow(
                  children: [
                    _tableCell('${i + 1}', mutedColor),
                    _tableCell(invoice.items[i].description, inkColor),
                    _tableCell(
                      _qtyFmt.format(invoice.items[i].quantity),
                      inkColor,
                      alignRight: true,
                    ),
                    _tableCell(
                      _pdfSafeMoney(invoice.items[i].unitPrice, symbol),
                      inkColor,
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

          pw.SizedBox(height: 18),

          // Totals Summary
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 230,
              child: pw.Column(
                children: [
                  _totalRow(
                    'Subtotal',
                    _pdfSafeMoney(invoice.subtotal, symbol),
                    mutedColor,
                    inkColor,
                  ),
                  if (invoice.discount > 0) ...[
                    pw.SizedBox(height: 5),
                    _totalRow(
                      'Discount',
                      '-${_pdfSafeMoney(invoice.discount, symbol)}',
                      mutedColor,
                      inkColor,
                    ),
                  ],
                  if (invoice.taxRate > 0 || invoice.taxAmount > 0) ...[
                    pw.SizedBox(height: 5),
                    _totalRow(
                      'Tax (${_qtyFmt.format(invoice.taxRate)}%)',
                      _pdfSafeMoney(invoice.taxAmount, symbol),
                      mutedColor,
                      inkColor,
                    ),
                  ],
                  pw.SizedBox(height: 8),
                  pw.Divider(color: inkColor, thickness: 1),
                  pw.SizedBox(height: 6),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Grand total',
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          color: inkColor,
                        ),
                      ),
                      pw.Text(
                        _pdfSafeMoney(invoice.grandTotal, symbol),
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Notes
          if (invoice.notes != null && invoice.notes!.trim().isNotEmpty) ...[
            pw.SizedBox(height: 28),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: subtleBg,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Notes',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: mutedColor,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    invoice.notes!.trim(),
                    style: pw.TextStyle(fontSize: 9.5, color: inkColor),
                  ),
                ],
              ),
            ),
          ],
        ],
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            '${invoice.invoiceNumber}  •  Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 8.5, color: mutedColor),
          ),
        ),
      ),
    );

    return pdf.save();
  }

  /// Saves the generated A4 PDF directly to local device storage (`invoices/`).
  Future<File> savePdfToDevice({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    final bytes = await generateInvoicePdf(
      invoice: invoice,
      business: business,
      client: client,
    );

    Directory? baseDir;
    if (Platform.isAndroid) {
      baseDir = await getExternalStorageDirectory();
    }
    baseDir ??= await getApplicationDocumentsDirectory();

    final invoicesDir = Directory(p.join(baseDir.path, 'invoices'));
    if (!await invoicesDir.exists()) {
      await invoicesDir.create(recursive: true);
    }

    final safeName =
        invoice.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(p.join(invoicesDir.path, '$safeName.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Opens the offline system print dialog (Wi-Fi / Bluetooth / Save as PDF).
  Future<void> printInvoice({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    await Printing.layoutPdf(
      name: invoice.invoiceNumber,
      format: PdfPageFormat.a4,
      onLayout: (_) => generateInvoicePdf(
        invoice: invoice,
        business: business,
        client: client,
      ),
    );
  }

  /// Shares or saves the PDF offline using the native platform share sheet.
  Future<void> shareInvoicePdf({
    required Invoice invoice,
    required BusinessProfile business,
    Client? client,
  }) async {
    final bytes = await generateInvoicePdf(
      invoice: invoice,
      business: business,
      client: client,
    );
    final safeName =
        invoice.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    await Printing.sharePdf(bytes: bytes, filename: '$safeName.pdf');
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
          style: pw.TextStyle(fontSize: 9.5, color: mutedColor),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 9.5,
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
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9,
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
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9.5,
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
        pw.Text(label, style: pw.TextStyle(fontSize: 9.5, color: labelColor)),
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
