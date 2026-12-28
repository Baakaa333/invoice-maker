import 'invoice_item.dart';

enum InvoiceDocType {
  invoice('INVOICE', 'Invoice'),
  estimate('ESTIMATE', 'Estimate / Quotation');

  const InvoiceDocType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static InvoiceDocType fromDb(String? raw) {
    if (raw != null && raw.trim().toUpperCase() == 'ESTIMATE') {
      return InvoiceDocType.estimate;
    }
    return InvoiceDocType.invoice;
  }
}

enum InvoiceTemplate {
  modern('MODERN', 'Modern Minimal'),
  classic('CLASSIC', 'Classic Ledger'),
  thermal80('THERMAL80', 'Compact Thermal (80mm)');

  const InvoiceTemplate(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static InvoiceTemplate fromDb(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'CLASSIC':
        return InvoiceTemplate.classic;
      case 'THERMAL80':
        return InvoiceTemplate.thermal80;
      case 'MODERN':
      default:
        return InvoiceTemplate.modern;
    }
  }
}

enum InvoiceStatus {
  draft('DRAFT', 'Draft'),
  sent('SENT', 'Sent'),
  unpaid('UNPAID', 'Sent'),
  partial('PARTIAL', 'Partial'),
  paid('PAID', 'Paid'),
  overdue('OVERDUE', 'Overdue');

  const InvoiceStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  /// Primary filterable statuses shown in the upgraded fintech UI.
  static const List<InvoiceStatus> displayStatuses = [
    InvoiceStatus.draft,
    InvoiceStatus.sent,
    InvoiceStatus.partial,
    InvoiceStatus.paid,
    InvoiceStatus.overdue,
  ];

  static InvoiceStatus fromDb(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'DRAFT':
        return InvoiceStatus.draft;
      case 'SENT':
        return InvoiceStatus.sent;
      case 'PARTIAL':
        return InvoiceStatus.partial;
      case 'PAID':
        return InvoiceStatus.paid;
      case 'OVERDUE':
        return InvoiceStatus.overdue;
      case 'UNPAID':
      default:
        return InvoiceStatus.unpaid;
    }
  }
}

/// Pure domain value object holding live invoice totals.
class InvoiceTotals {
  const InvoiceTotals({
    required this.subtotal,
    required this.discount,
    required this.taxRate,
    required this.taxAmount,
    this.shippingCharge = 0.0,
    required this.grandTotal,
  });

  final double subtotal;
  final double discount;
  final double taxRate;
  final double taxAmount;
  final double shippingCharge;
  final double grandTotal;

  static double _round2(double value) =>
      (value * 100).roundToDouble() / 100;

  /// Calculates [subtotal] (after item-level discounts), overall [discount],
  /// [taxAmount] (13% VAT or custom %), [shippingCharge], and [grandTotal].
  factory InvoiceTotals.calculate({
    required List<InvoiceItem> items,
    double taxRate = 0.0,
    double discount = 0.0,
    double shippingCharge = 0.0,
  }) {
    final rawSubtotal = items.fold<double>(
      0.0,
      (sum, item) => sum + item.lineTotal,
    );
    final subtotal = _round2(rawSubtotal < 0 ? 0.0 : rawSubtotal);
    final safeDiscount = _round2(discount < 0 ? 0.0 : discount);
    final safeTaxRate = taxRate < 0 ? 0.0 : taxRate;
    final safeShipping = _round2(shippingCharge < 0 ? 0.0 : shippingCharge);

    final taxableBase =
        (subtotal - safeDiscount) < 0 ? 0.0 : (subtotal - safeDiscount);
    final taxAmount = _round2(taxableBase * (safeTaxRate / 100.0));
    final grandTotal = _round2(taxableBase + taxAmount + safeShipping);

    return InvoiceTotals(
      subtotal: subtotal,
      discount: safeDiscount,
      taxRate: safeTaxRate,
      taxAmount: taxAmount,
      shippingCharge: safeShipping,
      grandTotal: grandTotal,
    );
  }
}

class Invoice {
  const Invoice({
    this.id,
    required this.invoiceNumber,
    this.docType = InvoiceDocType.invoice,
    required this.clientId,
    this.clientName,
    required this.issueDate,
    required this.dueDate,
    required this.subtotal,
    this.taxRate = 0.0,
    this.taxAmount = 0.0,
    this.discount = 0.0,
    this.shippingCharge = 0.0,
    required this.grandTotal,
    this.paidAmount = 0.0,
    this.vatEnabled = false,
    this.template = InvoiceTemplate.modern,
    this.status = InvoiceStatus.sent,
    this.notes,
    this.items = const [],
  });

  final int? id;
  final String invoiceNumber;
  final InvoiceDocType docType;
  final int clientId;
  final String? clientName;
  final DateTime issueDate;
  final DateTime dueDate;
  final double subtotal;
  final double taxRate;
  final double taxAmount;
  final double discount;
  final double shippingCharge;
  final double grandTotal;
  final double paidAmount;
  final bool vatEnabled;
  final InvoiceTemplate template;
  final InvoiceStatus status;
  final String? notes;
  final List<InvoiceItem> items;

  bool get isEstimate => docType == InvoiceDocType.estimate;

  double get effectivePaid =>
      status == InvoiceStatus.paid ? grandTotal : paidAmount;

  double get balanceDue {
    if (status == InvoiceStatus.paid || status == InvoiceStatus.draft) {
      return status == InvoiceStatus.paid ? 0.0 : grandTotal;
    }
    final rem = grandTotal - paidAmount;
    return rem < 0 ? 0.0 : rem;
  }

  Invoice copyWith({
    int? id,
    String? invoiceNumber,
    InvoiceDocType? docType,
    int? clientId,
    String? clientName,
    DateTime? issueDate,
    DateTime? dueDate,
    double? subtotal,
    double? taxRate,
    double? taxAmount,
    double? discount,
    double? shippingCharge,
    double? grandTotal,
    double? paidAmount,
    bool? vatEnabled,
    InvoiceTemplate? template,
    InvoiceStatus? status,
    String? notes,
    List<InvoiceItem>? items,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      docType: docType ?? this.docType,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      issueDate: issueDate ?? this.issueDate,
      dueDate: dueDate ?? this.dueDate,
      subtotal: subtotal ?? this.subtotal,
      taxRate: taxRate ?? this.taxRate,
      taxAmount: taxAmount ?? this.taxAmount,
      discount: discount ?? this.discount,
      shippingCharge: shippingCharge ?? this.shippingCharge,
      grandTotal: grandTotal ?? this.grandTotal,
      paidAmount: paidAmount ?? this.paidAmount,
      vatEnabled: vatEnabled ?? this.vatEnabled,
      template: template ?? this.template,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      items: items ?? this.items,
    );
  }
}
