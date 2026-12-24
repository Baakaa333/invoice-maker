/// Clamps a tax rate percentage into the valid range [0.0, 100.0].
double normalizeTaxRate(num rawPercent) {
  if (!rawPercent.isFinite) return 0.0;
  final value = rawPercent.toDouble();
  if (value < 0.0) return 0.0;
  if (value > 100.0) return 100.0;
  return double.parse(value.toStringAsFixed(2));
}