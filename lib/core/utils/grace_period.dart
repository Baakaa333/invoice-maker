/// Returns true when an unpaid invoice is still within its due-date grace period.
bool isWithinGracePeriod({
  required DateTime dueDate,
  required DateTime now,
  int graceDays = 3,
}) {
  if (now.isBefore(dueDate) || now.isAtSameMomentAs(dueDate)) {
    return true;
  }
  final deadline = dueDate.add(Duration(days: graceDays < 0 ? 0 : graceDays));
  return !now.isAfter(deadline);
}