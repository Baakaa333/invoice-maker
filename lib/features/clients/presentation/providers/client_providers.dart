import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../business_profile/presentation/providers/business_profile_providers.dart';
import '../../data/datasources/client_local_datasource.dart';
import '../../data/repositories/client_repository_impl.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';

final clientRepositoryProvider = Provider<ClientRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ClientRepositoryImpl(ClientLocalDataSource(db));
});

final clientSearchQueryProvider = StateProvider<String>((ref) => '');

/// Unfiltered client list used by invoice pickers.
final allClientsProvider = FutureProvider<List<Client>>((ref) {
  return ref.watch(clientRepositoryProvider).getAllClients();
});

/// Single client lookup by ID (used on Invoice Detail & PDF export).
final clientByIdProvider = FutureProvider.family<Client?, int>((ref, id) {
  return ref.watch(clientRepositoryProvider).getClientById(id);
});

class ClientsNotifier extends AsyncNotifier<List<Client>> {
  @override
  Future<List<Client>> build() {
    final query = ref.watch(clientSearchQueryProvider);
    return ref.watch(clientRepositoryProvider).getAllClients(
          searchQuery: query,
        );
  }

  Future<int> addClient(Client client) async {
    final repo = ref.read(clientRepositoryProvider);
    final newId = await repo.createClient(client);
    _invalidateRelated();
    return newId;
  }

  Future<void> editClient(Client client) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.updateClient(client);
    if (client.id != null) {
      ref.invalidate(clientByIdProvider(client.id!));
    }
    _invalidateRelated();
  }

  Future<void> removeClient(int id) async {
    final repo = ref.read(clientRepositoryProvider);
    await repo.deleteClient(id);
    ref.invalidate(clientByIdProvider(id));
    _invalidateRelated();
  }

  void _invalidateRelated() {
    ref.invalidateSelf();
    ref.invalidate(allClientsProvider);
    ref.invalidate(databaseStatsProvider);
  }
}

final clientsProvider = AsyncNotifierProvider<ClientsNotifier, List<Client>>(
  ClientsNotifier.new,
);
