import '../../../invoices/domain/entities/invoice.dart';

class ClientBillingStats {
  const ClientBillingStats({
    required this.clientId,
    required this.invoiceCount,
    required this.lifetimeBilled,
    required this.outstandingBalance,
  });

  final int clientId;
  final int invoiceCount;
  final double lifetimeBilled;
  final double outstandingBalance;

  bool get hasUnpaidBalance => outstandingBalance > 0;

  factory ClientBillingStats.forClient(
    int clientId,
    Iterable<Invoice> allInvoices,
  ) {
    var count = 0;
    var billed = 0.0;
    var unpaid = 0.0;

    for (final inv in allInvoices) {
      if (inv.clientId != clientId) continue;
      count++;
      billed += inv.grandTotal;
      if (inv.status != InvoiceStatus.paid) {
        unpaid += inv.grandTotal;
      }
    }

    return ClientBillingStats(
      clientId: clientId,
      invoiceCount: count,
      lifetimeBilled: billed,
      outstandingBalance: unpaid,
    );
  }
}