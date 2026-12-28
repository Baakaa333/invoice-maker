import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/invoice_item_model.dart';
import '../models/invoice_model.dart';

class InvoiceLocalDataSource {
  const InvoiceLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<void> markPastDueInvoicesOverdue() async {
    final db = await _appDatabase.database;
    final now = DateTime.now();
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    await db.update(
      AppDatabase.tableInvoices,
      {'status': 'OVERDUE'},
      where:
          "doc_type = 'INVOICE' AND status IN ('UNPAID', 'SENT', 'PARTIAL') AND due_date < ?",
      whereArgs: [todayIso],
    );
  }

  Future<List<InvoiceModel>> getAllInvoices({
    String? statusFilter,
    String? docTypeFilter,
    String? searchQuery,
    int? clientId,
  }) async {
    await markPastDueInvoicesOverdue();
    final db = await _appDatabase.database;

    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (docTypeFilter != null && docTypeFilter.isNotEmpty) {
      whereClauses.add('i.doc_type = ?');
      whereArgs.add(docTypeFilter);
    }

    if (statusFilter != null && statusFilter.isNotEmpty) {
      if (statusFilter == 'SENT' || statusFilter == 'UNPAID') {
        whereClauses.add("i.status IN ('SENT', 'UNPAID')");
      } else {
        whereClauses.add('i.status = ?');
        whereArgs.add(statusFilter);
      }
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

  Future<String> generateNextInvoiceNumber({String prefix = 'INV'}) async {
    final db = await _appDatabase.database;
    final cleanPrefix =
        prefix.trim().isEmpty ? 'INV' : prefix.trim().toUpperCase();

    final maxIdRows = await db.rawQuery(
      'SELECT MAX(id) AS max_id FROM ${AppDatabase.tableInvoices}',
    );
    int lastId = (maxIdRows.first['max_id'] as int?) ?? 0;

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
      // sqlite_sequence created after first insert.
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

      final isRealInvoice =
          model.docType == 'INVOICE' && model.status != 'DRAFT';

      for (final item in model.items) {
        final itemWithFk = InvoiceItemModel(
          productId: item.productId,
          description: item.description,
          unit: item.unit,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          itemDiscount: item.itemDiscount,
          lineTotal: item.lineTotal,
          imageUrl: item.imageUrl,
          invoiceId: invoiceId,
        );
        await txn.insert(AppDatabase.tableInvoiceItems, itemWithFk.toMap());

        // Auto-deduct stock when an active invoice is created with linked products.
        if (isRealInvoice && item.productId != null && item.quantity > 0) {
          await txn.rawUpdate(
            'UPDATE ${AppDatabase.tableProducts} SET stock_qty = stock_qty - ? WHERE id = ?',
            [item.quantity, item.productId],
          );
        }
      }

      // Log initial payment in ledger_entries if paidAmount > 0 on invoice creation.
      if (model.docType == 'INVOICE' && model.paidAmount > 0) {
        await txn.insert(AppDatabase.tableLedgerEntries, {
          'entry_type': 'PAYMENT_IN',
          'party_id': model.clientId,
          'invoice_id': invoiceId,
          'amount': model.paidAmount,
          'payment_mode': 'CASH',
          'category': 'Invoice Payment',
          'entry_date': model.issueDate,
          'notes': 'Payment on ${model.invoiceNumber}',
          'created_at': DateTime.now().toIso8601String(),
        });
      }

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
          productId: item.productId,
          description: item.description,
          unit: item.unit,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          itemDiscount: item.itemDiscount,
          lineTotal: item.lineTotal,
          imageUrl: item.imageUrl,
          invoiceId: invoiceId,
        );
        batch.insert(AppDatabase.tableInvoiceItems, itemWithFk.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> updateInvoiceStatus(int id, String statusDbValue) async {
    final db = await _appDatabase.database;
    if (statusDbValue == 'PAID') {
      final rows = await db.query(
        AppDatabase.tableInvoices,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final inv = rows.first;
        final grand = (inv['grand_total'] as num?)?.toDouble() ?? 0.0;
        final paid = (inv['paid_amount'] as num?)?.toDouble() ?? 0.0;
        final diff = grand - paid;
        await db.transaction((txn) async {
          await txn.update(
            AppDatabase.tableInvoices,
            {'status': 'PAID', 'paid_amount': grand},
            where: 'id = ?',
            whereArgs: [id],
          );
          if (diff > 0.01 && (inv['doc_type'] as String?) != 'ESTIMATE') {
            final now = DateTime.now();
            final today =
                '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
            await txn.insert(AppDatabase.tableLedgerEntries, {
              'entry_type': 'PAYMENT_IN',
              'party_id': inv['client_id'],
              'invoice_id': id,
              'amount': diff,
              'payment_mode': 'CASH',
              'category': 'Invoice Settlement',
              'entry_date': today,
              'notes': 'Settled ${inv['invoice_number']}',
              'created_at': now.toIso8601String(),
            });
          }
        });
        return;
      }
    }

    await db.update(
      AppDatabase.tableInvoices,
      {
        'status': statusDbValue,
        if (statusDbValue == 'SENT' || statusDbValue == 'UNPAID')
          'paid_amount': 0.0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<InvoiceModel> convertEstimateToInvoice(
    int estimateId, {
    String prefix = 'INV',
  }) async {
    final existing = await getInvoiceById(estimateId);
    if (existing == null) {
      throw StateError('Estimate #$estimateId not found.');
    }
    final nextNum = await generateNextInvoiceNumber(prefix: prefix);
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.update(
        AppDatabase.tableInvoices,
        {
          'doc_type': 'INVOICE',
          'invoice_number': nextNum,
          'status': 'SENT',
        },
        where: 'id = ?',
        whereArgs: [estimateId],
      );

      for (final item in existing.items) {
        if (item.productId != null && item.quantity > 0) {
          await txn.rawUpdate(
            'UPDATE ${AppDatabase.tableProducts} SET stock_qty = stock_qty - ? WHERE id = ?',
            [item.quantity, item.productId],
          );
        }
      }
    });

    final converted = await getInvoiceById(estimateId);
    return converted!;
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
