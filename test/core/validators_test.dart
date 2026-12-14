import 'package:arish_craft_invoice/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppValidators', () {
    test('requiredText rejects null or blank strings', () {
      expect(AppValidators.requiredText(null), isNotNull);
      expect(AppValidators.requiredText('   '), isNotNull);
      expect(AppValidators.requiredText('Arish Craft'), isNull);
    });

    test('optionalEmail allows empty input and validates non-empty emails', () {
      expect(AppValidators.optionalEmail(''), isNull);
      expect(AppValidators.optionalEmail('billing@studio.com'), isNull);
      expect(AppValidators.optionalEmail('invalid-email'), isNotNull);
    });

    test('positiveNumber and nonNegativeNumber enforce numeric bounds', () {
      expect(AppValidators.positiveNumber('0'), isNotNull);
      expect(AppValidators.positiveNumber('2.5'), isNull);
      expect(AppValidators.nonNegativeNumber('0'), isNull);
      expect(AppValidators.nonNegativeNumber('-1'), isNotNull);
    });
  });
}
