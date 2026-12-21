import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_maker/core/utils/ratio_helper.dart';

void main() {
  test('safeClampedRatio guards zero denominators and clamps bounds', () {
    expect(safeClampedRatio(10, 0), 0.0);
    expect(safeClampedRatio(-5, 10), 0.0);
    expect(safeClampedRatio(15, 10), 1.0);
    expect(safeClampedRatio(3, 4), 0.75);
  });
}