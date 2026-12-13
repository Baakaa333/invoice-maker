import '../../domain/entities/business_profile.dart';
import '../../domain/repositories/business_profile_repository.dart';
import '../datasources/business_profile_local_datasource.dart';
import '../models/business_profile_model.dart';

class BusinessProfileRepositoryImpl implements BusinessProfileRepository {
  const BusinessProfileRepositoryImpl(this._localDataSource);

  final BusinessProfileLocalDataSource _localDataSource;

  @override
  Future<BusinessProfile> getProfile() async {
    final model = await _localDataSource.getProfile();
    return model.toEntity();
  }

  @override
  Future<void> saveProfile(BusinessProfile profile) async {
    final model = BusinessProfileModel.fromEntity(profile);
    await _localDataSource.saveProfile(model);
  }
}
