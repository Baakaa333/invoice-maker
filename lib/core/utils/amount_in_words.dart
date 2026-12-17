class AmountInWords {
  const AmountInWords._();

  static const List<String> _units = [
    'Zero',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];

  static const List<String> _tens = [
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  static String convertWholeNumber(int value) {
    if (value < 0) return 'Minus ${convertWholeNumber(-value)}';
    if (value < 20) return _units[value];
    if (value < 100) {
      final rem = value % 10;
      return rem == 0 ? _tens[value ~/ 10] : '${_tens[value ~/ 10]} ${_units[rem]}';
    }
    if (value < 1000) {
      final rem = value % 100;
      return rem == 0
          ? '${_units[value ~/ 100]} Hundred'
          : '${_units[value ~/ 100]} Hundred ${convertWholeNumber(rem)}';
    }
    if (value < 100000) {
      final rem = value % 1000;
      return rem == 0
          ? '${convertWholeNumber(value ~/ 1000)} Thousand'
          : '${convertWholeNumber(value ~/ 1000)} Thousand ${convertWholeNumber(rem)}';
    }
    final rem = value % 100000;
    return rem == 0
        ? '${convertWholeNumber(value ~/ 100000)} Lakh'
        : '${convertWholeNumber(value ~/ 100000)} Lakh ${convertWholeNumber(rem)}';
  }

  static String formatCurrencyWords(double amount, {String currencyName = 'Rupees'}) {
    final whole = amount.abs().floor();
    return '${convertWholeNumber(whole)} $currencyName Only';
  }
}