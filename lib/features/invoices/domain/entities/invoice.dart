import 'invoice_item.dart';

enum InvoiceStatus {
  unpaid('UNPAID', 'Unpaid'),
  paid('PAID', 'Paid'),
  overdue('OVERDUE', 'Overdue');

  const InvoiceStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static InvoiceStatus fromDb(String raw) {
    switch (raw.trim().toUpperCase()) {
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
    required this.grandTotal,
  });

  final double subtotal;
  final double discount;
  final double taxRate;
  final double taxAmount;
  final double grandTotal;

  static double _round2(double value) =>
      (value * 100).roundToDouble() / 100;

  /// Calculates [subtotal], [taxAmount], and [grandTotal] in real time.
  ///
  /// Tax is applied after subtracting [discount] from [subtotal], clamped at 0.
  factory InvoiceTotals.calculate({
    required List<InvoiceItem> items,
    double taxRate = 0.0,
    double discount = 0.0,
  }) {
    final rawSubtotal = items.fold<double>(
      0.0,
      (sum, item) => sum + (item.quantity * item.unitPrice),
    );
    final subtotal = _round2(rawSubtotal < 0 ? 0.0 : rawSubtotal);
    final safeDiscount = _round2(discount < 0 ? 0.0 : discount);
    final safeTaxRate = taxRate < 0 ? 0.0 : taxRate;

    final taxableBase =
        (subtotal - safeDiscount) < 0 ? 0.0 : (subtotal - safeDiscount);
    final taxAmount = _round2(taxableBase * (safeTaxRate / 100.0));
    final grandTotal = _round2(taxableBase + taxAmount);

    return InvoiceTotals(
      subtotal: subtotal,
      discount: safeDiscount,
      taxRate: safeTaxRate,
      taxAmount: taxAmount,
      grandTotal: grandTotal,
    );
  }
}

class Invoice {
  const Invoice({
    this.id,
    required this.invoiceNumber,
    required this.clientId,
    this.clientName,
    required this.issueDate,
    required this.dueDate,
    required this.subtotal,
    this.taxRate = 0.0,
    this.taxAmount = 0.0,
    this.discount = 0.0,
    required this.grandTotal,
    this.status = InvoiceStatus.unpaid,
    this.notes,
    this.items = const [],
  });

  final int? id;
  final String invoiceNumber;
  final int clientId;

  /// Optional denormalized display name populated via SQLite `JOIN clients`.
  final String? clientName;

  final DateTime issueDate;
  final DateTime dueDate;
  final double subtotal;
  final double taxRate;
  final double taxAmount;
  final double discount;
  final double grandTotal;
  final InvoiceStatus status;
  final String? notes;
  final List<InvoiceItem> items;

  Invoice copyWith({
    int? id,
    String? invoiceNumber,
    int? clientId,
    String? clientName,
    DateTime? issueDate,
    DateTime? dueDate,
    double? subtotal,
    double? taxRate,
    double? taxAmount,
    double? discount,
    double? grandTotal,
    InvoiceStatus? status,
    String? notes,
    List<InvoiceItem>? items,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      issueDate: issueDate ?? this.issueDate,
      dueDate: dueDate ?? this.dueDate,
      subtotal: subtotal ?? this.subtotal,
      taxRate: taxRate ?? this.taxRate,
      taxAmount: taxAmount ?? this.taxAmount,
      discount: discount ?? this.discount,
      grandTotal: grandTotal ?? this.grandTotal,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      items: items ?? this.items,
    );
  }
}
