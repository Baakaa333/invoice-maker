class TaxPreset {
  const TaxPreset({
    required this.label,
    required this.rate,
  });

  final String label;
  final double rate;
}

class TaxPresets {
  const TaxPresets._();

  static const List<TaxPreset> common = [
    TaxPreset(label: 'Tax Exempt (0%)', rate: 0.0),
    TaxPreset(label: 'GST Reduced (5%)', rate: 5.0),
    TaxPreset(label: 'GST Standard (12%)', rate: 12.0),
    TaxPreset(label: 'Nepal VAT (13%)', rate: 13.0),
    TaxPreset(label: 'GST Services (18%)', rate: 18.0),
  ];
}