import 'package:arish_craft_invoice/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFormatters', () {
    test('formats currency with symbol spacing rules', () {
      expect(AppFormatters.currency(1250.5, symbol: '₹'), '₹1,250.50');
      expect(AppFormatters.currency(1250.5, symbol: 'Rs.'), 'Rs. 1,250.50');
      expect(AppFormatters.currency(-50, symbol: '₹'), '-₹50.00');
    });

    test('formats whole and fractional quantities cleanly', () {
      expect(AppFormatters.quantity(10.0), '10');
      expect(AppFormatters.quantity(2.5), '2.5');
      expect(AppFormatters.percent(13.0), '13%');
    });

    test('formats ISO dates deterministically', () {
      expect(AppFormatters.isoDate(DateTime(2026, 12, 5)), '2026-12-05');
    });
  });
}
