import 'package:arish_craft_invoice/core/constants/payment_terms.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PaymentTerms', () {
    test('computes normalized due dates from issue date', () {
      final issue = DateTime(2026, 12, 15, 14, 30);
      expect(PaymentTerms.dueOnReceipt.computeDueDate(issue), DateTime(2026, 12, 15));
      expect(PaymentTerms.net7.computeDueDate(issue), DateTime(2026, 12, 22));
      expect(PaymentTerms.net30.computeDueDate(issue), DateTime(2027, 1, 14));
    });
  });
}