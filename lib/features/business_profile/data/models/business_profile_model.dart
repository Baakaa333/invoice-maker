import '../../domain/entities/business_profile.dart';

class BusinessProfileModel {
  const BusinessProfileModel({
    required this.businessName,
    required this.email,
    required this.phone,
    required this.address,
    required this.currencySymbol,
    required this.defaultTaxRate,
    required this.invoicePrefix,
    required this.defaultNotes,
  });

  final String businessName;
  final String email;
  final String phone;
  final String address;
  final String currencySymbol;
  final double defaultTaxRate;
  final String invoicePrefix;
  final String defaultNotes;

  factory BusinessProfileModel.fromEntity(BusinessProfile entity) {
    return BusinessProfileModel(
      businessName: entity.businessName,
      email: entity.email,
      phone: entity.phone,
      address: entity.address,
      currencySymbol: entity.currencySymbol,
      defaultTaxRate: entity.defaultTaxRate,
      invoicePrefix: entity.invoicePrefix,
      defaultNotes: entity.defaultNotes,
    );
  }

  factory BusinessProfileModel.fromMap(Map<String, Object?> map) {
    final fallback = BusinessProfile.defaults();
    return BusinessProfileModel(
      businessName: (map['business_name'] as String?) ?? fallback.businessName,
      email: (map['email'] as String?) ?? fallback.email,
      phone: (map['phone'] as String?) ?? fallback.phone,
      address: (map['address'] as String?) ?? fallback.address,
      currencySymbol:
          (map['currency_symbol'] as String?) ?? fallback.currencySymbol,
      defaultTaxRate: (map['default_tax_rate'] as num?)?.toDouble() ??
          fallback.defaultTaxRate,
      invoicePrefix:
          (map['invoice_prefix'] as String?) ?? fallback.invoicePrefix,
      defaultNotes: (map['default_notes'] as String?) ?? fallback.defaultNotes,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'business_name': businessName,
      'email': email,
      'phone': phone,
      'address': address,
      'currency_symbol': currencySymbol,
      'default_tax_rate': defaultTaxRate,
      'invoice_prefix': invoicePrefix,
      'default_notes': defaultNotes,
    };
  }

  BusinessProfile toEntity() {
    return BusinessProfile(
      businessName: businessName,
      email: email,
      phone: phone,
      address: address,
      currencySymbol: currencySymbol,
      defaultTaxRate: defaultTaxRate,
      invoicePrefix: invoicePrefix,
      defaultNotes: defaultNotes,
    );
  }
}
