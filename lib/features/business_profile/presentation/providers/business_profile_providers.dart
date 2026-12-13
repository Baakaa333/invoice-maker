import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_backup_service.dart';
import '../../data/datasources/business_profile_local_datasource.dart';
import '../../data/repositories/business_profile_repository_impl.dart';
import '../../domain/entities/business_profile.dart';
import '../../domain/repositories/business_profile_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase.instance;
});

final databaseBackupServiceProvider = Provider<DatabaseBackupService>((ref) {
  return DatabaseBackupService(ref.watch(appDatabaseProvider));
});

final databaseStatsProvider =
    FutureProvider.autoDispose<({String path, int bytes})>((ref) {
  return ref.watch(databaseBackupServiceProvider).getDatabaseStats();
});

final businessProfileRepositoryProvider =
    Provider<BusinessProfileRepository>((ref) {
  return const BusinessProfileRepositoryImpl(BusinessProfileLocalDataSource());
});

class BusinessProfileNotifier extends AsyncNotifier<BusinessProfile> {
  @override
  Future<BusinessProfile> build() {
    return ref.watch(businessProfileRepositoryProvider).getProfile();
  }

  Future<void> save(BusinessProfile updated) async {
    final repo = ref.read(businessProfileRepositoryProvider);
    await repo.saveProfile(updated);
    state = AsyncData(updated);
  }
}

final businessProfileProvider =
    AsyncNotifierProvider<BusinessProfileNotifier, BusinessProfile>(
  BusinessProfileNotifier.new,
);
