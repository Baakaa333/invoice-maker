import 'package:arish_craft_invoice/core/utils/payment_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PaymentProgress clamps paid ratio and computes remaining due safely', () {
    expect(PaymentProgress.ratio(total: 1000, paid: 250), 0.25);
    expect(PaymentProgress.ratio(total: 500, paid: 900), 1.0);
    expect(PaymentProgress.remainingDue(total: 1000, paid: 349.5), 650.5);
    expect(PaymentProgress.remainingDue(total: 500, paid: 600), 0.0);
  });
}