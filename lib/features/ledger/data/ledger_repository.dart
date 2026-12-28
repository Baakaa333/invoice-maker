import '../../../../core/database/app_database.dart';

enum LedgerEntryType {
  paymentIn('PAYMENT_IN', 'Payment In'),
  paymentOut('PAYMENT_OUT', 'Payment Out'),
  expense('EXPENSE', 'Expense'),
  purchase('PURCHASE', 'Purchase Bill'),
  saleReturn('SALE_RETURN', 'Sales Return');

  const LedgerEntryType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static LedgerEntryType fromDb(String raw) {
    for (final t in values) {
      if (t.dbValue == raw.trim().toUpperCase()) return t;
    }
    return LedgerEntryType.expense;
  }
}

enum PaymentMode {
  cash('CASH', 'Cash'),
  bank('BANK', 'Bank Transfer'),
  esewa('ESEWA', 'eSewa'),
  khalti('KHALTI', 'Khalti'),
  fonepay('FONEPAY', 'Fonepay QR');

  const PaymentMode(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PaymentMode fromDb(String? raw) {
    if (raw == null) return PaymentMode.cash;
    for (final m in values) {
      if (m.dbValue == raw.trim().toUpperCase()) return m;
    }
    return PaymentMode.cash;
  }
}

class LedgerEntry {
  const LedgerEntry({
    this.id,
    required this.entryType,
    this.partyId,
    this.partyName,
    this.invoiceId,
    required this.amount,
    this.paymentMode = PaymentMode.cash,
    this.category = '',
    required this.entryDate,
    this.notes = '',
    required this.createdAt,
  });

  final int? id;
  final LedgerEntryType entryType;
  final int? partyId;
  final String? partyName;
  final int? invoiceId;
  final double amount;
  final PaymentMode paymentMode;
  final String category;
  final DateTime entryDate;
  final String notes;
  final DateTime createdAt;

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'entry_type': entryType.dbValue,
      'party_id': partyId,
      'invoice_id': invoiceId,
      'amount': amount,
      'payment_mode': paymentMode.dbValue,
      'category': category.trim().isEmpty ? null : category.trim(),
      'entry_date': _isoDate(entryDate),
      'notes': notes.trim().isEmpty ? null : notes.trim(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory LedgerEntry.fromMap(Map<String, Object?> map) {
    return LedgerEntry(
      id: map['id'] as int?,
      entryType: LedgerEntryType.fromDb(map['entry_type']! as String),
      partyId: map['party_id'] as int?,
      partyName: map['party_name'] as String?,
      invoiceId: map['invoice_id'] as int?,
      amount: (map['amount']! as num).toDouble(),
      paymentMode: PaymentMode.fromDb(map['payment_mode'] as String?),
      category: (map['category'] as String?) ?? '',
      entryDate:
          DateTime.tryParse((map['entry_date'] as String?) ?? '') ??
              DateTime.now(),
      notes: (map['notes'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
              DateTime.now(),
    );
  }
}

class LedgerRepository {
  const LedgerRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<LedgerEntry>> getEntries({
    int? partyId,
    LedgerEntryType? type,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final db = await _appDatabase.database;
    final where = <String>[];
    final args = <Object?>[];

    if (partyId != null) {
      where.add('l.party_id = ?');
      args.add(partyId);
    }
    if (type != null) {
      where.add('l.entry_type = ?');
      args.add(type.dbValue);
    }
    if (fromDate != null) {
      where.add('l.entry_date >= ?');
      args.add(LedgerEntry._isoDate(fromDate));
    }
    if (toDate != null) {
      where.add('l.entry_date <= ?');
      args.add(LedgerEntry._isoDate(toDate));
    }

    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT l.*, c.name AS party_name
      FROM ${AppDatabase.tableLedgerEntries} l
      LEFT JOIN ${AppDatabase.tableClients} c ON c.id = l.party_id
      $whereSql
      ORDER BY l.entry_date DESC, l.id DESC
    ''', args);

    return rows.map(LedgerEntry.fromMap).toList();
  }

  /// Inserts a ledger entry and, if linked to an `invoiceId` with `paymentIn`,
  /// atomically updates that invoice's `paid_amount` and `status`.
  Future<int> createEntry(LedgerEntry entry) async {
    final db = await _appDatabase.database;
    return db.transaction<int>((txn) async {
      final id = await txn.insert(AppDatabase.tableLedgerEntries, entry.toMap());

      if (entry.invoiceId != null &&
          entry.entryType == LedgerEntryType.paymentIn &&
          entry.amount > 0) {
        final invRows = await txn.query(
          AppDatabase.tableInvoices,
          where: 'id = ?',
          whereArgs: [entry.invoiceId],
          limit: 1,
        );
        if (invRows.isNotEmpty) {
          final inv = invRows.first;
          final grandTotal = (inv['grand_total'] as num?)?.toDouble() ?? 0.0;
          final prevPaid = (inv['paid_amount'] as num?)?.toDouble() ?? 0.0;
          final nextPaid = prevPaid + entry.amount;
          final nextStatus =
              nextPaid >= (grandTotal - 0.01) ? 'PAID' : 'PARTIAL';
          await txn.update(
            AppDatabase.tableInvoices,
            {
              'paid_amount': nextPaid > grandTotal ? grandTotal : nextPaid,
              'status': nextStatus,
            },
            where: 'id = ?',
            whereArgs: [entry.invoiceId],
          );
        }
      }
      return id;
    });
  }

  Future<void> deleteEntry(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.tableLedgerEntries,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
