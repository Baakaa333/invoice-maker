import 'package:arish_craft_invoice/core/utils/fiscal_year_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FiscalYearLabel resolves pre-July and post-July dates accurately', () {
    expect(FiscalYearLabel.forDate(DateTime(2027, 1, 2)), 'FY 2026/27');
    expect(FiscalYearLabel.forDate(DateTime(2027, 8, 1)), 'FY 2027/28');
  });
}