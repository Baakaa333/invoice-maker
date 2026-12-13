import 'package:intl/intl.dart';

/// Offline currency, number, and date formatting helpers powered by `intl`.
class AppFormatters {
  const AppFormatters._();

  static final DateFormat _mediumDate = DateFormat('d MMM yyyy');
  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');
  static final NumberFormat _decimal2 = NumberFormat('#,##0.00');
  static final NumberFormat _qtyFormat = NumberFormat('#,##0.##');

  /// Formats a monetary amount using the configured currency symbol.
  static String currency(double amount, {String symbol = '₹'}) {
    final negative = amount < 0;
    final formattedNumber = _decimal2.format(amount.abs());
    final cleanSymbol = symbol.trim().isEmpty ? '₹' : symbol.trim();
    // Add a thin space when the symbol is alphabetic (e.g. "Rs.", "INR").
    final needsSpace = RegExp(r'[A-Za-z.]$').hasMatch(cleanSymbol);
    final spacer = needsSpace ? ' ' : '';
    return '${negative ? '-' : ''}$cleanSymbol$spacer$formattedNumber';
  }

  /// Formats a [DateTime] into a readable date string (e.g. `12 Dec 2026`).
  static String date(DateTime date) => _mediumDate.format(date);

  /// Formats a [DateTime] into `YYYY-MM-DD`.
  static String isoDate(DateTime date) => _isoDate.format(date);

  /// Formats a quantity without trailing `.00` when whole (e.g. `5` or `2.5`).
  static String quantity(double value) => _qtyFormat.format(value);

  /// Formats a percentage without unnecessary trailing zeros (e.g. `13%`).
  static String percent(double rate) => '${_qtyFormat.format(rate)}%';
}
