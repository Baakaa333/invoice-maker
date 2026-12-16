import '../entities/invoice.dart';

class InvoiceAgingReport {
  const InvoiceAgingReport({
    required this.current,
    required this.days1To30,
    required this.days31To60,
    required this.days61To90,
    required this.daysOver90,
  });

  final double current;
  final double days1To30;
  final double days31To60;
  final double days61To90;
  final double daysOver90;

  double get totalOutstanding =>
      current + days1To30 + days31To60 + days61To90 + daysOver90;

  factory InvoiceAgingReport.generate(
    Iterable<Invoice> invoices, {
    required DateTime asOf,
  }) {
    final refDay = DateTime(asOf.year, asOf.month, asOf.day);
    var cur = 0.0;
    var b30 = 0.0;
    var b60 = 0.0;
    var b90 = 0.0;
    var over90 = 0.0;

    for (final inv in invoices) {
      if (inv.status == InvoiceStatus.paid) continue;
      final dueDay = DateTime(inv.dueDate.year, inv.dueDate.month, inv.dueDate.day);
      final daysPastDue = refDay.difference(dueDay).inDays;

      if (daysPastDue <= 0) {
        cur += inv.grandTotal;
      } else if (daysPastDue <= 30) {
        b30 += inv.grandTotal;
      } else if (daysPastDue <= 60) {
        b60 += inv.grandTotal;
      } else if (daysPastDue <= 90) {
        b90 += inv.grandTotal;
      } else {
        over90 += inv.grandTotal;
      }
    }

    return InvoiceAgingReport(
      current: cur,
      days1To30: b30,
      days31To60: b60,
      days61To90: b90,
      daysOver90: over90,
    );
  }
}