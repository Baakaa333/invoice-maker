class PaymentProgress {
  const PaymentProgress._();

  static double ratio({required double total, required double paid}) {
    if (total <= 0) return paid > 0 ? 1.0 : 0.0;
    final raw = paid / total;
    if (raw < 0) return 0.0;
    if (raw > 1) return 1.0;
    return (raw * 1000).roundToDouble() / 1000;
  }

  static double remainingDue({required double total, required double paid}) {
    final diff = total - (paid < 0 ? 0 : paid);
    return diff <= 0 ? 0.0 : ((diff * 100).roundToDouble() / 100);
  }
}