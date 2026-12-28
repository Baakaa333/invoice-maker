import '../../domain/entities/invoice_item.dart';

class InvoiceItemModel {
  const InvoiceItemModel({
    this.id,
    this.invoiceId,
    this.productId,
    required this.description,
    this.unit = 'pcs',
    required this.quantity,
    required this.unitPrice,
    this.itemDiscount = 0.0,
    required this.lineTotal,
    this.imageUrl,
  });

  final int? id;
  final int? invoiceId;
  final int? productId;
  final String description;
  final String unit;
  final double quantity;
  final double unitPrice;
  final double itemDiscount;
  final double lineTotal;
  final String? imageUrl;

  factory InvoiceItemModel.fromEntity(
    InvoiceItem entity, {
    int? overrideInvoiceId,
  }) {
    final cleanUrl = entity.imageUrl?.trim();
    return InvoiceItemModel(
      id: entity.id,
      invoiceId: overrideInvoiceId ?? entity.invoiceId,
      productId: entity.productId,
      description: entity.description.trim(),
      unit: entity.unit.trim().isEmpty ? 'pcs' : entity.unit.trim(),
      quantity: entity.quantity,
      unitPrice: entity.unitPrice,
      itemDiscount: entity.itemDiscount,
      lineTotal: entity.lineTotal,
      imageUrl: (cleanUrl == null || cleanUrl.isEmpty) ? null : cleanUrl,
    );
  }

  factory InvoiceItemModel.fromMap(Map<String, Object?> map) {
    final rawUrl = (map['image_url'] as String?)?.trim();
    return InvoiceItemModel(
      id: map['id'] as int?,
      invoiceId: map['invoice_id'] as int?,
      productId: map['product_id'] as int?,
      description: map['description']! as String,
      unit: (map['unit'] as String?) ?? 'pcs',
      quantity: (map['quantity']! as num).toDouble(),
      unitPrice: (map['unit_price']! as num).toDouble(),
      itemDiscount: (map['item_discount'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (map['line_total']! as num).toDouble(),
      imageUrl: (rawUrl == null || rawUrl.isEmpty) ? null : rawUrl,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    final targetInvoiceId = invoiceId;
    if (targetInvoiceId == null) {
      throw StateError(
        'invoice_id is required when persisting InvoiceItemModel.',
      );
    }
    return {
      if (includeId && id != null) 'id': id,
      'invoice_id': targetInvoiceId,
      'product_id': productId,
      'description': description,
      'unit': unit,
      'quantity': quantity,
      'unit_price': unitPrice,
      'item_discount': itemDiscount,
      'line_total': lineTotal,
      'image_url': imageUrl,
    };
  }

  InvoiceItem toEntity() {
    return InvoiceItem(
      id: id,
      invoiceId: invoiceId,
      productId: productId,
      description: description,
      unit: unit,
      quantity: quantity,
      unitPrice: unitPrice,
      itemDiscount: itemDiscount,
      lineTotal: lineTotal,
      imageUrl: imageUrl,
    );
  }
}
