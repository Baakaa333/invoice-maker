import 'package:arish_craft_invoice/core/utils/khata_balance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('KhataBalance classifies receivable, payable, and settled standings', () {
    final rec = KhataBalance.compute(receivable: 1500, payable: 400);
    expect(rec.standing, KhataStanding.receivable);
    expect(rec.netAmount, 1100);

    final pay = KhataBalance.compute(receivable: 200, payable: 550);
    expect(pay.standing, KhataStanding.payable);
    expect(pay.netAmount, 350);

    expect(KhataBalance.compute(receivable: 100, payable: 100).standing, KhataStanding.settled);
  });
}