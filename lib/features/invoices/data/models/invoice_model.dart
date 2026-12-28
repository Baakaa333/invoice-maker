import '../../domain/entities/invoice.dart';
import 'invoice_item_model.dart';

class InvoiceModel {
  const InvoiceModel({
    this.id,
    required this.invoiceNumber,
    this.docType = 'INVOICE',
    required this.clientId,
    this.clientName,
    required this.issueDate,
    required this.dueDate,
    required this.subtotal,
    required this.taxRate,
    required this.taxAmount,
    required this.discount,
    this.shippingCharge = 0.0,
    required this.grandTotal,
    this.paidAmount = 0.0,
    this.vatEnabled = 0,
    this.templateKey = 'MODERN',
    required this.status,
    this.notes,
    this.items = const [],
  });

  final int? id;
  final String invoiceNumber;
  final String docType;
  final int clientId;
  final String? clientName;
  final String issueDate;
  final String dueDate;
  final double subtotal;
  final double taxRate;
  final double taxAmount;
  final double discount;
  final double shippingCharge;
  final double grandTotal;
  final double paidAmount;
  final int vatEnabled;
  final String templateKey;
  final String status;
  final String? notes;
  final List<InvoiceItemModel> items;

  factory InvoiceModel.fromEntity(Invoice entity) {
    return InvoiceModel(
      id: entity.id,
      invoiceNumber: entity.invoiceNumber.trim(),
      docType: entity.docType.dbValue,
      clientId: entity.clientId,
      clientName: entity.clientName,
      issueDate: _toIsoDate(entity.issueDate),
      dueDate: _toIsoDate(entity.dueDate),
      subtotal: entity.subtotal,
      taxRate: entity.taxRate,
      taxAmount: entity.taxAmount,
      discount: entity.discount,
      shippingCharge: entity.shippingCharge,
      grandTotal: entity.grandTotal,
      paidAmount: entity.status == InvoiceStatus.paid
          ? entity.grandTotal
          : entity.paidAmount,
      vatEnabled: entity.vatEnabled ? 1 : 0,
      templateKey: entity.template.dbValue,
      status: entity.status.dbValue,
      notes: _nullIfEmpty(entity.notes),
      items: entity.items
          .map(
            (item) => InvoiceItemModel.fromEntity(
              item,
              overrideInvoiceId: entity.id,
            ),
          )
          .toList(),
    );
  }

  factory InvoiceModel.fromMap(
    Map<String, Object?> map, {
    List<InvoiceItemModel> items = const [],
  }) {
    return InvoiceModel(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number']! as String,
      docType: (map['doc_type'] as String?) ?? 'INVOICE',
      clientId: map['client_id']! as int,
      clientName: map['client_name'] as String?,
      issueDate: map['issue_date']! as String,
      dueDate: map['due_date']! as String,
      subtotal: (map['subtotal']! as num).toDouble(),
      taxRate: (map['tax_rate'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (map['tax_amount'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      shippingCharge: (map['shipping_charge'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (map['grand_total']! as num).toDouble(),
      paidAmount: (map['paid_amount'] as num?)?.toDouble() ?? 0.0,
      vatEnabled: (map['vat_enabled'] as num?)?.toInt() ?? 0,
      templateKey: (map['template_key'] as String?) ?? 'MODERN',
      status: (map['status'] as String?) ?? 'SENT',
      notes: map['notes'] as String?,
      items: items,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'invoice_number': invoiceNumber,
      'doc_type': docType,
      'client_id': clientId,
      'issue_date': issueDate,
      'due_date': dueDate,
      'subtotal': subtotal,
      'tax_rate': taxRate,
      'tax_amount': taxAmount,
      'discount': discount,
      'shipping_charge': shippingCharge,
      'grand_total': grandTotal,
      'paid_amount': paidAmount,
      'vat_enabled': vatEnabled,
      'template_key': templateKey,
      'status': status,
      'notes': notes,
    };
  }

  Invoice toEntity() {
    return Invoice(
      id: id,
      invoiceNumber: invoiceNumber,
      docType: InvoiceDocType.fromDb(docType),
      clientId: clientId,
      clientName: clientName,
      issueDate: DateTime.tryParse(issueDate) ?? DateTime.now(),
      dueDate: DateTime.tryParse(dueDate) ?? DateTime.now(),
      subtotal: subtotal,
      taxRate: taxRate,
      taxAmount: taxAmount,
      discount: discount,
      shippingCharge: shippingCharge,
      grandTotal: grandTotal,
      paidAmount: paidAmount,
      vatEnabled: vatEnabled == 1,
      template: InvoiceTemplate.fromDb(templateKey),
      status: InvoiceStatus.fromDb(status),
      notes: notes,
      items: items.map((m) => m.toEntity()).toList(),
    );
  }

  static String _toIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String? _nullIfEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
