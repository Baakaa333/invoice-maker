import '../../domain/entities/invoice_item.dart';

class InvoiceItemModel {
  const InvoiceItemModel({
    this.id,
    this.invoiceId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  final int? id;
  final int? invoiceId;
  final String description;
  final double quantity;
  final double unitPrice;
  final double lineTotal;

  factory InvoiceItemModel.fromEntity(
    InvoiceItem entity, {
    int? overrideInvoiceId,
  }) {
    return InvoiceItemModel(
      id: entity.id,
      invoiceId: overrideInvoiceId ?? entity.invoiceId,
      description: entity.description.trim(),
      quantity: entity.quantity,
      unitPrice: entity.unitPrice,
      lineTotal: entity.lineTotal,
    );
  }

  factory InvoiceItemModel.fromMap(Map<String, Object?> map) {
    return InvoiceItemModel(
      id: map['id'] as int?,
      invoiceId: map['invoice_id'] as int?,
      description: map['description']! as String,
      quantity: (map['quantity']! as num).toDouble(),
      unitPrice: (map['unit_price']! as num).toDouble(),
      lineTotal: (map['line_total']! as num).toDouble(),
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    final targetInvoiceId = invoiceId;
    if (targetInvoiceId == null) {
      throw StateError('invoice_id is required when persisting InvoiceItemModel.');
    }
    return {
      if (includeId && id != null) 'id': id,
      'invoice_id': targetInvoiceId,
      'description': description,
      'quantity': quantity,
      'unit_price': unitPrice,
      'line_total': lineTotal,
    };
  }

  InvoiceItem toEntity() {
    return InvoiceItem(
      id: id,
      invoiceId: invoiceId,
      description: description,
      quantity: quantity,
      unitPrice: unitPrice,
      lineTotal: lineTotal,
    );
  }
}
