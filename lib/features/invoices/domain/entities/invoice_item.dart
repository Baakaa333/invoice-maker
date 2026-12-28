class InvoiceItem {
  const InvoiceItem({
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

  /// Creates an [InvoiceItem] with [lineTotal] automatically calculated
  /// (`(quantity * unitPrice) - itemDiscount`, clamped at 0, rounded to 2 decimals).
  factory InvoiceItem.calculated({
    int? id,
    int? invoiceId,
    int? productId,
    required String description,
    String unit = 'pcs',
    required double quantity,
    required double unitPrice,
    double itemDiscount = 0.0,
    String? imageUrl,
  }) {
    final safeQty = quantity < 0 ? 0.0 : quantity;
    final safePrice = unitPrice < 0 ? 0.0 : unitPrice;
    final safeDisc = itemDiscount < 0 ? 0.0 : itemDiscount;
    final gross = safeQty * safePrice;
    final net = (gross - safeDisc) < 0 ? 0.0 : (gross - safeDisc);
    final roundedTotal = (net * 100).roundToDouble() / 100;
    final cleanUrl = imageUrl?.trim();
    return InvoiceItem(
      id: id,
      invoiceId: invoiceId,
      productId: productId,
      description: description,
      unit: unit,
      quantity: safeQty,
      unitPrice: safePrice,
      itemDiscount: safeDisc,
      lineTotal: roundedTotal,
      imageUrl: (cleanUrl == null || cleanUrl.isEmpty) ? null : cleanUrl,
    );
  }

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

  InvoiceItem copyWith({
    int? id,
    int? invoiceId,
    int? productId,
    String? description,
    String? unit,
    double? quantity,
    double? unitPrice,
    double? itemDiscount,
    double? lineTotal,
    String? imageUrl,
  }) {
    final nextQty = quantity ?? this.quantity;
    final nextPrice = unitPrice ?? this.unitPrice;
    final nextDisc = itemDiscount ?? this.itemDiscount;
    final rawNet = (nextQty * nextPrice) - nextDisc;
    final nextTotal = lineTotal ??
        (((rawNet < 0 ? 0.0 : rawNet) * 100).roundToDouble() / 100);
    return InvoiceItem(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      productId: productId ?? this.productId,
      description: description ?? this.description,
      unit: unit ?? this.unit,
      quantity: nextQty,
      unitPrice: nextPrice,
      itemDiscount: nextDisc,
      lineTotal: nextTotal,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is InvoiceItem &&
        other.id == id &&
        other.invoiceId == invoiceId &&
        other.productId == productId &&
        other.description == description &&
        other.unit == unit &&
        other.quantity == quantity &&
        other.unitPrice == unitPrice &&
        other.itemDiscount == itemDiscount &&
        other.lineTotal == lineTotal &&
        other.imageUrl == imageUrl;
  }

  @override
  int get hashCode => Object.hash(
        id,
        invoiceId,
        productId,
        description,
        unit,
        quantity,
        unitPrice,
        itemDiscount,
        lineTotal,
        imageUrl,
      );
}
