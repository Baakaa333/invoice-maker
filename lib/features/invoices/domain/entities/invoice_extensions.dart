import 'invoice.dart';

extension InvoiceDomainExtensions on Invoice {
  bool get hasDiscount => discount > 0.0;

  bool get hasTax => taxRate > 0.0 || taxAmount > 0.0;

  int get itemCount => items.length;

  double get totalQuantity =>
      items.fold<double>(0.0, (sum, item) => sum + item.quantity);

  /// Evaluates whether an unpaid invoice is past its due date relative to [referenceDate].
  bool isOverdueAt(DateTime referenceDate) {
    if (status == InvoiceStatus.paid) return false;
    final refDay = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return dueDay.isBefore(refDay);
  }
}
