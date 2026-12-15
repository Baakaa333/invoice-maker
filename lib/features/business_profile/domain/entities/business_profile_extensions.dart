import 'business_profile.dart';

extension BusinessProfileDomainExtensions on BusinessProfile {
  bool get hasContactEmail => email.trim().isNotEmpty;

  bool get hasContactPhone => phone.trim().isNotEmpty;

  bool get hasPostalAddress => address.trim().isNotEmpty;

  bool get isCompleteForPdfHeader =>
      businessName.trim().isNotEmpty &&
      (hasContactEmail || hasContactPhone) &&
      hasPostalAddress;

  String get normalizedPrefix {
    final cleaned = invoicePrefix.trim().toUpperCase();
    return cleaned.isEmpty ? 'INV' : cleaned;
  }
}