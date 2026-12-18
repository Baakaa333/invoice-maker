import '../entities/invoice.dart';

class DueStatusLabel {
  const DueStatusLabel._();

  static String format(Invoice invoice, {required DateTime referenceDate}) {
    if (invoice.status == InvoiceStatus.paid) {
      return 'Paid';
    }
    final refDay = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final dueDay = DateTime(
      invoice.dueDate.year,
      invoice.dueDate.month,
      invoice.dueDate.day,
    );
    final diff = dueDay.difference(refDay).inDays;

    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    if (diff > 1) return 'Due in $diff days';
    if (diff == -1) return 'Overdue by 1 day';
    return 'Overdue by ${diff.abs()} days';
  }
}