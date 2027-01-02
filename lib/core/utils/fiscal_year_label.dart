class FiscalYearLabel {
  const FiscalYearLabel._();

  /// Formats a July-start fiscal year label (e.g. `FY 2026/27`).
  static String forDate(DateTime date, {int startMonth = 7}) {
    final startYear = date.month >= startMonth ? date.year : date.year - 1;
    final endShort = ((startYear + 1) % 100).toString().padLeft(2, '0');
    return 'FY $startYear/$endShort';
  }
}