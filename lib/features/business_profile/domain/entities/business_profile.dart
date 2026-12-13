class BusinessProfile {
  const BusinessProfile({
    required this.businessName,
    this.email = '',
    this.phone = '',
    this.address = '',
    this.currencySymbol = '₹',
    this.defaultTaxRate = 0.0,
    this.invoicePrefix = 'INV',
    this.defaultNotes = 'Thank you for your business.',
  });

  final String businessName;
  final String email;
  final String phone;
  final String address;
  final String currencySymbol;
  final double defaultTaxRate;
  final String invoicePrefix;
  final String defaultNotes;

  factory BusinessProfile.defaults() {
    return const BusinessProfile(
      businessName: 'Arish Craft Studio',
      email: '',
      phone: '',
      address: '',
      currencySymbol: '₹',
      defaultTaxRate: 0.0,
      invoicePrefix: 'INV',
      defaultNotes: 'Thank you for your business.',
    );
  }

  BusinessProfile copyWith({
    String? businessName,
    String? email,
    String? phone,
    String? address,
    String? currencySymbol,
    double? defaultTaxRate,
    String? invoicePrefix,
    String? defaultNotes,
  }) {
    return BusinessProfile(
      businessName: businessName ?? this.businessName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      defaultNotes: defaultNotes ?? this.defaultNotes,
    );
  }
}
