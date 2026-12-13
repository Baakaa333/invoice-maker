class InvoiceItem {
  const InvoiceItem({
    this.id,
    this.invoiceId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  /// Creates an [InvoiceItem] with [lineTotal] automatically calculated
  /// and rounded to 2 decimal places (`quantity * unitPrice`).
  factory InvoiceItem.calculated({
    int? id,
    int? invoiceId,
    required String description,
    required double quantity,
    required double unitPrice,
  }) {
    final safeQty = quantity < 0 ? 0.0 : quantity;
    final safePrice = unitPrice < 0 ? 0.0 : unitPrice;
    final rawTotal = safeQty * safePrice;
    final roundedTotal = (rawTotal * 100).roundToDouble() / 100;
    return InvoiceItem(
      id: id,
      invoiceId: invoiceId,
      description: description,
      quantity: safeQty,
      unitPrice: safePrice,
      lineTotal: roundedTotal,
    );
  }

  final int? id;
  final int? invoiceId;
  final String description;
  final double quantity;
  final double unitPrice;
  final double lineTotal;

  InvoiceItem copyWith({
    int? id,
    int? invoiceId,
    String? description,
    double? quantity,
    double? unitPrice,
    double? lineTotal,
  }) {
    final nextQty = quantity ?? this.quantity;
    final nextPrice = unitPrice ?? this.unitPrice;
    final nextTotal =
        lineTotal ?? ((nextQty * nextPrice * 100).roundToDouble() / 100);
    return InvoiceItem(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      description: description ?? this.description,
      quantity: nextQty,
      unitPrice: nextPrice,
      lineTotal: nextTotal,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is InvoiceItem &&
        other.id == id &&
        other.invoiceId == invoiceId &&
        other.description == description &&
        other.quantity == quantity &&
        other.unitPrice == unitPrice &&
        other.lineTotal == lineTotal;
  }

  @override
  int get hashCode =>
      Object.hash(id, invoiceId, description, quantity, unitPrice, lineTotal);
}
