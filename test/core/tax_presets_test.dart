import 'package:arish_craft_invoice/core/constants/tax_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaxPresets', () {
    test('includes zero-tax and 13% VAT sorted in ascending order', () {
      expect(TaxPresets.common.first.rate, 0.0);
      expect(TaxPresets.common.any((p) => p.rate == 13.0), isTrue);
      for (var i = 1; i < TaxPresets.common.length; i++) {
        expect(TaxPresets.common[i].rate, greaterThan(TaxPresets.common[i - 1].rate));
      }
    });
  });
}