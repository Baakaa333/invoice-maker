import 'package:arish_craft_invoice/core/utils/amount_in_words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AmountInWords', () {
    test('converts whole numbers across hundreds, thousands, and lakhs', () {
      expect(AmountInWords.convertWholeNumber(0), 'Zero');
      expect(AmountInWords.convertWholeNumber(45), 'Forty Five');
      expect(AmountInWords.convertWholeNumber(1250), 'One Thousand Two Hundred Fifty');
      expect(AmountInWords.convertWholeNumber(205000), 'Two Lakh Five Thousand');
    });

    test('formats full currency phrase with currency label', () {
      expect(
        AmountInWords.formatCurrencyWords(1500.75, currencyName: 'Nepalese Rupees'),
        'One Thousand Five Hundred Nepalese Rupees Only',
      );
    });
  });
}