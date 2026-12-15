class CurrencyPreset {
  const CurrencyPreset({
    required this.code,
    required this.symbol,
    required this.label,
  });

  final String code;
  final String symbol;
  final String label;
}

class CurrencyPresets {
  const CurrencyPresets._();

  static const List<CurrencyPreset> supported = [
    CurrencyPreset(code: 'NPR', symbol: 'Rs.', label: 'Nepalese Rupee (Rs.)'),
    CurrencyPreset(code: 'INR', symbol: 'â‚¹', label: 'Indian Rupee (â‚¹)'),
    CurrencyPreset(code: 'USD', symbol: r'$', label: 'US Dollar ($)'),
    CurrencyPreset(code: 'EUR', symbol: 'â‚¬', label: 'Euro (â‚¬)'),
    CurrencyPreset(code: 'GBP', symbol: 'Â£', label: 'British Pound (Â£)'),
  ];

  static CurrencyPreset resolveBySymbol(String symbol) {
    final trimmed = symbol.trim();
    for (final preset in supported) {
      if (preset.symbol == trimmed || preset.code == trimmed.toUpperCase()) {
        return preset;
      }
    }
    return supported.first;
  }
}