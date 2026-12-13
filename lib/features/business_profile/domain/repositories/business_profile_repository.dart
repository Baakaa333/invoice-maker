import '../entities/business_profile.dart';

abstract class BusinessProfileRepository {
  Future<BusinessProfile> getProfile();
  Future<void> saveProfile(BusinessProfile profile);
}
