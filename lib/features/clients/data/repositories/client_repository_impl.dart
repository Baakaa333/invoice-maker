import 'package:sqflite/sqflite.dart';

import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import '../datasources/client_local_datasource.dart';
import '../models/client_model.dart';

class ClientRepositoryImpl implements ClientRepository {
  const ClientRepositoryImpl(this._localDataSource);

  final ClientLocalDataSource _localDataSource;

  @override
  Future<List<Client>> getAllClients({String? searchQuery}) async {
    final models = await _localDataSource.getAllClients(
      searchQuery: searchQuery,
    );
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Client?> getClientById(int id) async {
    final model = await _localDataSource.getClientById(id);
    return model?.toEntity();
  }

  @override
  Future<int> createClient(Client client) {
    final model = ClientModel.fromEntity(client);
    return _localDataSource.insertClient(model);
  }

  @override
  Future<void> updateClient(Client client) async {
    final model = ClientModel.fromEntity(client);
    await _localDataSource.updateClient(model);
  }

  @override
  Future<void> deleteClient(int id) async {
    try {
      await _localDataSource.deleteClient(id);
    } on DatabaseException catch (e) {
      final message = e.toString().toUpperCase();
      if (message.contains('FOREIGN KEY') || message.contains('CONSTRAINT')) {
        throw const ClientHasInvoicesException();
      }
      rethrow;
    }
  }
}
