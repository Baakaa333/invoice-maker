import '../../../../core/database/app_database.dart';
import '../models/client_model.dart';

class ClientLocalDataSource {
  const ClientLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<ClientModel>> getAllClients({String? searchQuery}) async {
    final db = await _appDatabase.database;
    final trimmed = searchQuery?.trim();

    if (trimmed != null && trimmed.isNotEmpty) {
      final pattern = '%$trimmed%';
      final rows = await db.query(
        AppDatabase.tableClients,
        where: 'name LIKE ? OR phone LIKE ? OR email LIKE ?',
        whereArgs: [pattern, pattern, pattern],
        orderBy: 'name COLLATE NOCASE ASC',
      );
      return rows.map(ClientModel.fromMap).toList();
    }

    final rows = await db.query(
      AppDatabase.tableClients,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(ClientModel.fromMap).toList();
  }

  Future<ClientModel?> getClientById(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      AppDatabase.tableClients,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ClientModel.fromMap(rows.first);
  }

  Future<int> insertClient(ClientModel model) async {
    final db = await _appDatabase.database;
    return db.insert(AppDatabase.tableClients, model.toMap());
  }

  Future<int> updateClient(ClientModel model) async {
    final id = model.id;
    if (id == null) {
      throw ArgumentError('Cannot update a client without an id.');
    }
    final db = await _appDatabase.database;
    return db.update(
      AppDatabase.tableClients,
      model.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteClient(int id) async {
    final db = await _appDatabase.database;
    return db.delete(
      AppDatabase.tableClients,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
