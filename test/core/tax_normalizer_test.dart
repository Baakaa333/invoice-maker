import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_maker/core/utils/tax_normalizer.dart';

void main() {
  test('normalizeTaxRate clamps out-of-range values and rounds to two decimals', () {
    expect(normalizeTaxRate(-5), 0.0);
    expect(normalizeTaxRate(125), 100.0);
    expect(normalizeTaxRate(13.456), 13.46);
  });
}