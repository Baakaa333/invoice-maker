enum InvoiceDiscountType { flat, percentage }

class InvoiceDiscountCalculator {
  const InvoiceDiscountCalculator._();

  static double resolveAmount({
    required double subtotal,
    required InvoiceDiscountType type,
    required double value,
  }) {
    final safeSubtotal = subtotal < 0 ? 0.0 : subtotal;
    final safeValue = value < 0 ? 0.0 : value;

    if (type == InvoiceDiscountType.percentage) {
      final pct = safeValue > 100.0 ? 100.0 : safeValue;
      return ((safeSubtotal * (pct / 100.0)) * 100).roundToDouble() / 100;
    }

    final clamped = safeValue > safeSubtotal ? safeSubtotal : safeValue;
    return (clamped * 100).roundToDouble() / 100;
  }
}