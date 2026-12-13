import 'package:arish_craft_invoice/features/business_profile/data/models/business_profile_model.dart';
import 'package:arish_craft_invoice/features/business_profile/domain/entities/business_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BusinessProfileModel', () {
    test('falls back to Arish Craft Studio defaults when map values are null', () {
      final model = BusinessProfileModel.fromMap({});
      final entity = model.toEntity();

      expect(entity.businessName, 'Arish Craft Studio');
      expect(entity.currencySymbol, '₹');
      expect(entity.invoicePrefix, 'INV');
    });

    test('round-trips custom profile fields cleanly', () {
      const custom = BusinessProfile(
        businessName: 'Custom Press',
        currencySymbol: 'Rs.',
        defaultTaxRate: 13.0,
        invoicePrefix: 'BILL',
      );

      final restored =
          BusinessProfileModel.fromMap(BusinessProfileModel.fromEntity(custom).toMap())
              .toEntity();

      expect(restored.businessName, 'Custom Press');
      expect(restored.currencySymbol, 'Rs.');
      expect(restored.defaultTaxRate, 13.0);
      expect(restored.invoicePrefix, 'BILL');
    });
  });
}
