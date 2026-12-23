import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_maker/core/utils/string_truncate.dart';

void main() {
  test('truncateText keeps short strings unchanged and shortens long strings', () {
    expect(truncateText('Invoice', 10), 'Invoice');
    expect(truncateText('Acme Corporation Ltd', 12), 'Acme Corp...');
    expect(truncateText('Hello', 0), '');
  });
}