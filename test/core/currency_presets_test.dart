import 'package:arish_craft_invoice/core/constants/currency_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyPresets', () {
    test('resolves known currency symbols and ISO codes', () {
      expect(CurrencyPresets.resolveBySymbol('â‚¹').code, 'INR');
      expect(CurrencyPresets.resolveBySymbol('Rs.').code, 'NPR');
      expect(CurrencyPresets.resolveBySymbol('usd').symbol, r'$');
    });

    test('falls back to default preset when symbol is unknown', () {
      expect(CurrencyPresets.resolveBySymbol('').code, 'NPR');
      expect(CurrencyPresets.resolveBySymbol('XYZ').code, 'NPR');
    });
  });
}