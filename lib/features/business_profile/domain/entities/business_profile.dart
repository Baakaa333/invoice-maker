class BusinessProfile {
  const BusinessProfile({
    required this.businessName,
    this.email = '',
    this.phone = '',
    this.address = '',
    this.panNumber = '',
    this.currencySymbol = 'Rs.',
    this.vatEnabledByDefault = false,
    this.defaultTaxRate = 13.0,
    this.invoicePrefix = 'INV',
    this.defaultNotes = 'Thank you for your business.',
    this.paymentQrData = '',
    this.logoBase64 = '',
    this.signatureBase64 = '',
    this.defaultTemplate = 'MODERN',
    this.openingCashBalance = 0.0,
  });

  final String businessName;
  final String email;
  final String phone;
  final String address;
  final String panNumber;
  final String currencySymbol;
  final bool vatEnabledByDefault;
  final double defaultTaxRate;
  final String invoicePrefix;
  final String defaultNotes;
  final String paymentQrData;
  final String logoBase64;
  final String signatureBase64;
  final String defaultTemplate;
  final double openingCashBalance;

  factory BusinessProfile.defaults() {
    return const BusinessProfile(
      businessName: 'Arish Craft Studio',
      email: '',
      phone: '',
      address: 'Kathmandu, Nepal',
      panNumber: '',
      currencySymbol: 'Rs.',
      vatEnabledByDefault: false,
      defaultTaxRate: 13.0,
      invoicePrefix: 'INV',
      defaultNotes: 'Thank you for your business.',
      paymentQrData: '',
      logoBase64: '',
      signatureBase64: '',
      defaultTemplate: 'MODERN',
      openingCashBalance: 0.0,
    );
  }

  BusinessProfile copyWith({
    String? businessName,
    String? email,
    String? phone,
    String? address,
    String? panNumber,
    String? currencySymbol,
    bool? vatEnabledByDefault,
    double? defaultTaxRate,
    String? invoicePrefix,
    String? defaultNotes,
    String? paymentQrData,
    String? logoBase64,
    String? signatureBase64,
    String? defaultTemplate,
    double? openingCashBalance,
  }) {
    return BusinessProfile(
      businessName: businessName ?? this.businessName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      panNumber: panNumber ?? this.panNumber,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      vatEnabledByDefault: vatEnabledByDefault ?? this.vatEnabledByDefault,
      defaultTaxRate: defaultTaxRate ?? this.defaultTaxRate,
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      defaultNotes: defaultNotes ?? this.defaultNotes,
      paymentQrData: paymentQrData ?? this.paymentQrData,
      logoBase64: logoBase64 ?? this.logoBase64,
      signatureBase64: signatureBase64 ?? this.signatureBase64,
      defaultTemplate: defaultTemplate ?? this.defaultTemplate,
      openingCashBalance: openingCashBalance ?? this.openingCashBalance,
    );
  }
}
