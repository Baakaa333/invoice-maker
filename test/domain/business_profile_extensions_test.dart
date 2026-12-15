import 'package:arish_craft_invoice/features/business_profile/domain/entities/business_profile.dart';
import 'package:arish_craft_invoice/features/business_profile/domain/entities/business_profile_extensions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BusinessProfileDomainExtensions', () {
    test('evaluates PDF header completeness and normalized prefix', () {
      final defaults = BusinessProfile.defaults();
      expect(defaults.isCompleteForPdfHeader, isFalse);
      expect(defaults.normalizedPrefix, 'INV');

      final complete = defaults.copyWith(
        email: 'billing@arishcraft.com',
        address: 'Kathmandu, Nepal',
        invoicePrefix: ' ac ',
      );
      expect(complete.isCompleteForPdfHeader, isTrue);
      expect(complete.normalizedPrefix, 'AC');
    });
  });
}