import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_maker/core/utils/status_badge_meta.dart';

void main() {
  test('resolveInvoiceStatusBadge maps known invoice states', () {
    expect(resolveInvoiceStatusBadge('paid').tone, StatusTone.success);
    expect(resolveInvoiceStatusBadge('overdue').label, 'Overdue');
    expect(resolveInvoiceStatusBadge('partially_paid').tone, StatusTone.warning);
  });

  test('resolveInvoiceStatusBadge falls back to Draft for unknown values', () {
    final badge = resolveInvoiceStatusBadge('unknown');
    expect(badge.label, 'Draft');
    expect(badge.tone, StatusTone.neutral);
  });
}