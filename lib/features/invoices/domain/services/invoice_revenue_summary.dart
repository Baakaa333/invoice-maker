import '../entities/invoice.dart';
import '../entities/invoice_extensions.dart';

class InvoiceRevenueSummary {
  const InvoiceRevenueSummary({
    required this.totalBilled,
    required this.totalCollected,
    required this.totalPending,
    required this.totalOverdue,
    required this.paidCount,
    required this.unpaidCount,
    required this.overdueCount,
  });

  final double totalBilled;
  final double totalCollected;
  final double totalPending;
  final double totalOverdue;
  final int paidCount;
  final int unpaidCount;
  final int overdueCount;

  int get totalCount => paidCount + unpaidCount + overdueCount;

  double get collectionRate =>
      totalBilled <= 0 ? 0.0 : (totalCollected / totalBilled) * 100.0;

  factory InvoiceRevenueSummary.fromInvoices(
    Iterable<Invoice> invoices, {
    DateTime? referenceDate,
  }) {
    final ref = referenceDate ?? DateTime.now();
    var billed = 0.0;
    var collected = 0.0;
    var pending = 0.0;
    var overdue = 0.0;
    var paidCnt = 0;
    var unpaidCnt = 0;
    var overdueCnt = 0;

    for (final inv in invoices) {
      billed += inv.grandTotal;
      if (inv.status == InvoiceStatus.paid) {
        collected += inv.grandTotal;
        paidCnt++;
      } else if (inv.status == InvoiceStatus.overdue || inv.isOverdueAt(ref)) {
        overdue += inv.grandTotal;
        overdueCnt++;
      } else {
        pending += inv.grandTotal;
        unpaidCnt++;
      }
    }

    return InvoiceRevenueSummary(
      totalBilled: billed,
      totalCollected: collected,
      totalPending: pending,
      totalOverdue: overdue,
      paidCount: paidCnt,
      unpaidCount: unpaidCnt,
      overdueCount: overdueCnt,
    );
  }
}