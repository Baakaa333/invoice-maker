import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/invoice_item_model.dart';
import '../models/invoice_model.dart';

class InvoiceLocalDataSource {
  const InvoiceLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  /// Marks any `UNPAID` invoices whose `due_date` is strictly before today
  /// (`YYYY-MM-DD`) as `OVERDUE`.
  Future<void> markPastDueInvoicesOverdue() async {
    final db = await _appDatabase.database;
    final now = DateTime.now();
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    await db.update(
      AppDatabase.tableInvoices,
      {'status': 'OVERDUE'},
      where: "status = 'UNPAID' AND due_date < ?",
      whereArgs: [todayIso],
    );
  }

  Future<List<InvoiceModel>> getAllInvoices({
    String? statusFilter,
    String? searchQuery,
    int? clientId,
  }) async {
    await markPastDueInvoicesOverdue();
    final db = await _appDatabase.database;

    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (statusFilter != null && statusFilter.isNotEmpty) {
      whereClauses.add('i.status = ?');
      whereArgs.add(statusFilter);
    }

    if (clientId != null) {
      whereClauses.add('i.client_id = ?');
      whereArgs.add(clientId);
    }

    final trimmedQuery = searchQuery?.trim();
    if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
      final pattern = '%$trimmedQuery%';
      whereClauses.add('(i.invoice_number LIKE ? OR c.name LIKE ?)');
      whereArgs.addAll([pattern, pattern]);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT i.*, c.name AS client_name
      FROM ${AppDatabase.tableInvoices} i
      INNER JOIN ${AppDatabase.tableClients} c ON c.id = i.client_id
      $whereSql
      ORDER BY i.id DESC
    ''', whereArgs);

    if (rows.isEmpty) return const [];

    // Hydrate all line items in a single batch query (avoids N+1 queries).
    final invoiceIds = rows.map((r) => r['id']! as int).toList();
    final placeholders = List.filled(invoiceIds.length, '?').join(', ');
    final itemRows = await db.query(
      AppDatabase.tableInvoiceItems,
      where: 'invoice_id IN ($placeholders)',
      whereArgs: invoiceIds,
      orderBy: 'id ASC',
    );

    final itemsByInvoiceId = <int, List<InvoiceItemModel>>{};
    for (final itemRow in itemRows) {
      final itemModel = InvoiceItemModel.fromMap(itemRow);
      final invId = itemModel.invoiceId!;
      itemsByInvoiceId.putIfAbsent(invId, () => []).add(itemModel);
    }

    return rows.map((row) {
      final invId = row['id']! as int;
      return InvoiceModel.fromMap(
        row,
        items: itemsByInvoiceId[invId] ?? const [],
      );
    }).toList();
  }

  Future<InvoiceModel?> getInvoiceById(int id) async {
    await markPastDueInvoicesOverdue();
    final db = await _appDatabase.database;

    final rows = await db.rawQuery('''
      SELECT i.*, c.name AS client_name
      FROM ${AppDatabase.tableInvoices} i
      INNER JOIN ${AppDatabase.tableClients} c ON c.id = i.client_id
      WHERE i.id = ?
      LIMIT 1
    ''', [id]);

    if (rows.isEmpty) return null;

    final itemRows = await db.query(
      AppDatabase.tableInvoiceItems,
      where: 'invoice_id = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );

    final items = itemRows.map(InvoiceItemModel.fromMap).toList();
    return InvoiceModel.fromMap(rows.first, items: items);
  }

  /// Queries the last invoice ID (and `sqlite_sequence` fallback) to produce
  /// sequential numbers: `INV-0001`, `INV-0002`, etc.
  Future<String> generateNextInvoiceNumber({String prefix = 'INV'}) async {
    final db = await _appDatabase.database;
    final cleanPrefix = prefix.trim().isEmpty ? 'INV' : prefix.trim().toUpperCase();

    final maxIdRows = await db.rawQuery(
      'SELECT MAX(id) AS max_id FROM ${AppDatabase.tableInvoices}',
    );
    int lastId = (maxIdRows.first['max_id'] as int?) ?? 0;

    // Also inspect sqlite_sequence so deleting the latest invoice never reuses
    // a number if sequential monotonicity is desired, and verify uniqueness.
    try {
      final seqRows = await db.rawQuery(
        'SELECT seq FROM sqlite_sequence WHERE name = ? LIMIT 1',
        [AppDatabase.tableInvoices],
      );
      if (seqRows.isNotEmpty) {
        final seq = (seqRows.first['seq'] as num?)?.toInt() ?? 0;
        if (seq > lastId) {
          lastId = seq;
        }
      }
    } on DatabaseException {
      // sqlite_sequence is created lazily after the first AUTOINCREMENT insert.
    }

    int candidateNumber = lastId + 1;
    while (true) {
      final formatted =
          '$cleanPrefix-${candidateNumber.toString().padLeft(4, '0')}';
      final existing = await db.query(
        AppDatabase.tableInvoices,
        columns: ['id'],
        where: 'invoice_number = ?',
        whereArgs: [formatted],
        limit: 1,
      );
      if (existing.isEmpty) {
        return formatted;
      }
      candidateNumber++;
    }
  }

  Future<int> insertInvoice(InvoiceModel model) async {
    final db = await _appDatabase.database;
    return db.transaction<int>((txn) async {
      final invoiceId = await txn.insert(
        AppDatabase.tableInvoices,
        model.toMap(),
      );

      final batch = txn.batch();
      for (final item in model.items) {
        final itemWithFk = InvoiceItemModel(
          description: item.description,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          lineTotal: item.lineTotal,
          invoiceId: invoiceId,
        );
        batch.insert(AppDatabase.tableInvoiceItems, itemWithFk.toMap());
      }
      await batch.commit(noResult: true);

      return invoiceId;
    });
  }

  Future<void> updateInvoice(InvoiceModel model) async {
    final invoiceId = model.id;
    if (invoiceId == null) {
      throw ArgumentError('Cannot update an invoice without an id.');
    }

    final db = await _appDatabase.database;
    await db.transaction<void>((txn) async {
      await txn.update(
        AppDatabase.tableInvoices,
        model.toMap(),
        where: 'id = ?',
        whereArgs: [invoiceId],
      );

      await txn.delete(
        AppDatabase.tableInvoiceItems,
        where: 'invoice_id = ?',
        whereArgs: [invoiceId],
      );

      final batch = txn.batch();
      for (final item in model.items) {
        final itemWithFk = InvoiceItemModel(
          description: item.description,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          lineTotal: item.lineTotal,
          invoiceId: invoiceId,
        );
        batch.insert(AppDatabase.tableInvoiceItems, itemWithFk.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> updateInvoiceStatus(int id, String statusDbValue) async {
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.tableInvoices,
      {'status': statusDbValue},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteInvoice(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.tableInvoices,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
