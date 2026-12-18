import '../entities/invoice.dart';

class MonthlyRevenuePoint {
  const MonthlyRevenuePoint({
    required this.year,
    required this.month,
    required this.billedTotal,
    required this.collectedTotal,
    required this.invoiceCount,
  });

  final int year;
  final int month;
  final double billedTotal;
  final double collectedTotal;
  final int invoiceCount;

  String get yearMonthKey => '$year-${month.toString().padLeft(2, '0')}';
}

class MonthlyRevenueTrend {
  const MonthlyRevenueTrend._();

  static List<MonthlyRevenuePoint> build(Iterable<Invoice> invoices) {
    final buckets = <String, List<Invoice>>{};
    for (final inv in invoices) {
      final key = '${inv.issueDate.year}-${inv.issueDate.month.toString().padLeft(2, '0')}';
      buckets.putIfAbsent(key, () => []).add(inv);
    }

    final sortedKeys = buckets.keys.toList()..sort();
    return sortedKeys.map((key) {
      final group = buckets[key]!;
      final first = group.first.issueDate;
      var billed = 0.0;
      var collected = 0.0;
      for (final inv in group) {
        billed += inv.grandTotal;
        if (inv.status == InvoiceStatus.paid) {
          collected += inv.grandTotal;
        }
      }
      return MonthlyRevenuePoint(
        year: first.year,
        month: first.month,
        billedTotal: billed,
        collectedTotal: collected,
        invoiceCount: group.length,
      );
    }).toList();
  }
}