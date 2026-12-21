/// Safely computes a ratio clamped between 0.0 and 1.0.
/// Returns 0.0 when denominator is zero or non-finite.
double safeClampedRatio(num numerator, num denominator) {
  if (!numerator.isFinite || !denominator.isFinite || denominator <= 0) {
    return 0.0;
  }
  final ratio = numerator / denominator;
  if (ratio < 0.0) return 0.0;
  if (ratio > 1.0) return 1.0;
  return ratio;
}