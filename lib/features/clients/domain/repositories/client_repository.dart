import '../entities/client.dart';

/// Thrown when attempting to delete a client referenced by existing invoices
/// (`FOREIGN KEY (client_id) REFERENCES clients (id) ON DELETE RESTRICT`).
class ClientHasInvoicesException implements Exception {
  const ClientHasInvoicesException([
    this.message =
        'Cannot delete this client because one or more invoices belong to them.',
  ]);

  final String message;

  @override
  String toString() => message;
}

abstract class ClientRepository {
  Future<List<Client>> getAllClients({String? searchQuery});
  Future<Client?> getClientById(int id);
  Future<int> createClient(Client client);
  Future<void> updateClient(Client client);
  Future<void> deleteClient(int id);
}
