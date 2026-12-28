import '../../domain/entities/business_profile.dart';

class BusinessProfileModel {
  const BusinessProfileModel({
    required this.businessName,
    required this.email,
    required this.phone,
    required this.address,
    required this.panNumber,
    required this.currencySymbol,
    required this.vatEnabledByDefault,
    required this.defaultTaxRate,
    required this.invoicePrefix,
    required this.defaultNotes,
    required this.paymentQrData,
    required this.logoBase64,
    required this.signatureBase64,
    required this.defaultTemplate,
    required this.openingCashBalance,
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

  factory BusinessProfileModel.fromEntity(BusinessProfile entity) {
    return BusinessProfileModel(
      businessName: entity.businessName,
      email: entity.email,
      phone: entity.phone,
      address: entity.address,
      panNumber: entity.panNumber,
      currencySymbol: entity.currencySymbol,
      vatEnabledByDefault: entity.vatEnabledByDefault,
      defaultTaxRate: entity.defaultTaxRate,
      invoicePrefix: entity.invoicePrefix,
      defaultNotes: entity.defaultNotes,
      paymentQrData: entity.paymentQrData,
      logoBase64: entity.logoBase64,
      signatureBase64: entity.signatureBase64,
      defaultTemplate: entity.defaultTemplate,
      openingCashBalance: entity.openingCashBalance,
    );
  }

  factory BusinessProfileModel.fromMap(Map<String, Object?> map) {
    final fallback = BusinessProfile.defaults();
    final rawSym = map['currency_symbol'] as String?;
    // Normalize legacy rupee symbol to NPR Rs. default if unset.
    final resolvedSym =
        (rawSym == null || rawSym.trim().isEmpty) ? fallback.currencySymbol : rawSym;
    return BusinessProfileModel(
      businessName: (map['business_name'] as String?) ?? fallback.businessName,
      email: (map['email'] as String?) ?? fallback.email,
      phone: (map['phone'] as String?) ?? fallback.phone,
      address: (map['address'] as String?) ?? fallback.address,
      panNumber: (map['pan_number'] as String?) ?? fallback.panNumber,
      currencySymbol: resolvedSym,
      vatEnabledByDefault:
          (map['vat_enabled_by_default'] as bool?) ?? fallback.vatEnabledByDefault,
      defaultTaxRate:
          (map['default_tax_rate'] as num?)?.toDouble() ?? fallback.defaultTaxRate,
      invoicePrefix:
          (map['invoice_prefix'] as String?) ?? fallback.invoicePrefix,
      defaultNotes: (map['default_notes'] as String?) ?? fallback.defaultNotes,
      paymentQrData:
          (map['payment_qr_data'] as String?) ?? fallback.paymentQrData,
      logoBase64: (map['logo_base64'] as String?) ?? fallback.logoBase64,
      signatureBase64:
          (map['signature_base64'] as String?) ?? fallback.signatureBase64,
      defaultTemplate:
          (map['default_template'] as String?) ?? fallback.defaultTemplate,
      openingCashBalance: (map['opening_cash_balance'] as num?)?.toDouble() ??
          fallback.openingCashBalance,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'business_name': businessName,
      'email': email,
      'phone': phone,
      'address': address,
      'pan_number': panNumber,
      'currency_symbol': currencySymbol,
      'vat_enabled_by_default': vatEnabledByDefault,
      'default_tax_rate': defaultTaxRate,
      'invoice_prefix': invoicePrefix,
      'default_notes': defaultNotes,
      'payment_qr_data': paymentQrData,
      'logo_base64': logoBase64,
      'signature_base64': signatureBase64,
      'default_template': defaultTemplate,
      'opening_cash_balance': openingCashBalance,
    };
  }

  BusinessProfile toEntity() {
    return BusinessProfile(
      businessName: businessName,
      email: email,
      phone: phone,
      address: address,
      panNumber: panNumber,
      currencySymbol: currencySymbol,
      vatEnabledByDefault: vatEnabledByDefault,
      defaultTaxRate: defaultTaxRate,
      invoicePrefix: invoicePrefix,
      defaultNotes: defaultNotes,
      paymentQrData: paymentQrData,
      logoBase64: logoBase64,
      signatureBase64: signatureBase64,
      defaultTemplate: defaultTemplate,
      openingCashBalance: openingCashBalance,
    );
  }
}
