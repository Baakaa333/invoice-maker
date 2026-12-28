import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Singleton SQLite database manager for unified Invoice Maker + Karobar Khata.
///
/// Enforces foreign key constraints on every connection and manages v1 -> v2
/// migrations for Parties, Invoices/Estimates, Inventory Products, and Ledger Entries.
class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  static const String databaseName = 'arish_invoice_offline.db';
  static const int databaseVersion = 4;

  // Table names
  static const String tableClients = 'clients';
  static const String tableInvoices = 'invoices';
  static const String tableInvoiceItems = 'invoice_items';
  static const String tableProducts = 'products';
  static const String tableLedgerEntries = 'ledger_entries';
  static const String tableReminders = 'reminders';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<String> getDatabaseFilePath() async {
    if (kIsWeb) {
      return databaseName;
    }
    final dbDir = await getDatabasesPath();
    return p.join(dbDir, databaseName);
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    }
    final dbPath = await getDatabaseFilePath();
    return openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON;');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableClients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        address TEXT,
        party_type TEXT NOT NULL DEFAULT 'CUSTOMER',
        pan_number TEXT,
        opening_balance REAL NOT NULL DEFAULT 0.0,
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableProducts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sku TEXT,
        unit TEXT NOT NULL DEFAULT 'pcs',
        purchase_price REAL NOT NULL DEFAULT 0.0,
        selling_price REAL NOT NULL DEFAULT 0.0,
        stock_qty REAL NOT NULL DEFAULT 0.0,
        low_stock_threshold REAL NOT NULL DEFAULT 5.0,
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableInvoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        doc_type TEXT NOT NULL DEFAULT 'INVOICE',
        client_id INTEGER NOT NULL,
        issue_date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        subtotal REAL NOT NULL,
        tax_rate REAL NOT NULL DEFAULT 0.0,
        tax_amount REAL NOT NULL DEFAULT 0.0,
        discount REAL NOT NULL DEFAULT 0.0,
        shipping_charge REAL NOT NULL DEFAULT 0.0,
        grand_total REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0.0,
        vat_enabled INTEGER NOT NULL DEFAULT 0,
        template_key TEXT NOT NULL DEFAULT 'MODERN',
        status TEXT NOT NULL DEFAULT 'SENT',
        notes TEXT,
        FOREIGN KEY (client_id) REFERENCES $tableClients (id) ON DELETE RESTRICT
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableInvoiceItems (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        product_id INTEGER,
        description TEXT NOT NULL,
        unit TEXT NOT NULL DEFAULT 'pcs',
        quantity REAL NOT NULL,
        unit_price REAL NOT NULL,
        item_discount REAL NOT NULL DEFAULT 0.0,
        line_total REAL NOT NULL,
        image_url TEXT,
        FOREIGN KEY (invoice_id) REFERENCES $tableInvoices (id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableLedgerEntries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entry_type TEXT NOT NULL,
        party_id INTEGER,
        invoice_id INTEGER,
        amount REAL NOT NULL,
        payment_mode TEXT NOT NULL DEFAULT 'CASH',
        category TEXT,
        entry_date TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (party_id) REFERENCES $tableClients (id) ON DELETE SET NULL,
        FOREIGN KEY (invoice_id) REFERENCES $tableInvoices (id) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableReminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'GENERAL',
        linked_id INTEGER,
        due_at TEXT NOT NULL,
        notes TEXT,
        is_done INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      );
    ''');

    await _createIndexes(db);
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_invoices_client_id ON $tableInvoices (client_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_invoices_status ON $tableInvoices (status);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_invoice_items_invoice_id ON $tableInvoiceItems (invoice_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ledger_party_id ON $tableLedgerEntries (party_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ledger_entry_date ON $tableLedgerEntries (entry_date);',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _tryAddColumn(
        db,
        tableClients,
        "party_type TEXT NOT NULL DEFAULT 'CUSTOMER'",
      );
      await _tryAddColumn(db, tableClients, 'pan_number TEXT');
      await _tryAddColumn(
        db,
        tableClients,
        'opening_balance REAL NOT NULL DEFAULT 0.0',
      );

      await _tryAddColumn(
        db,
        tableInvoices,
        "doc_type TEXT NOT NULL DEFAULT 'INVOICE'",
      );
      await _tryAddColumn(
        db,
        tableInvoices,
        'shipping_charge REAL NOT NULL DEFAULT 0.0',
      );
      await _tryAddColumn(
        db,
        tableInvoices,
        'paid_amount REAL NOT NULL DEFAULT 0.0',
      );
      await _tryAddColumn(
        db,
        tableInvoices,
        'vat_enabled INTEGER NOT NULL DEFAULT 0',
      );
      await _tryAddColumn(
        db,
        tableInvoices,
        "template_key TEXT NOT NULL DEFAULT 'MODERN'",
      );

      // Sync paid_amount on historical PAID invoices.
      await db.execute(
        "UPDATE $tableInvoices SET paid_amount = grand_total WHERE status = 'PAID' AND paid_amount = 0;",
      );

      await _tryAddColumn(db, tableInvoiceItems, 'product_id INTEGER');
      await _tryAddColumn(
        db,
        tableInvoiceItems,
        "unit TEXT NOT NULL DEFAULT 'pcs'",
      );
      await _tryAddColumn(
        db,
        tableInvoiceItems,
        'item_discount REAL NOT NULL DEFAULT 0.0',
      );

      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableProducts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          sku TEXT,
          unit TEXT NOT NULL DEFAULT 'pcs',
          purchase_price REAL NOT NULL DEFAULT 0.0,
          selling_price REAL NOT NULL DEFAULT 0.0,
          stock_qty REAL NOT NULL DEFAULT 0.0,
          low_stock_threshold REAL NOT NULL DEFAULT 5.0,
          created_at TEXT NOT NULL
        );
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableLedgerEntries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          entry_type TEXT NOT NULL,
          party_id INTEGER,
          invoice_id INTEGER,
          amount REAL NOT NULL,
          payment_mode TEXT NOT NULL DEFAULT 'CASH',
          category TEXT,
          entry_date TEXT NOT NULL,
          notes TEXT,
          created_at TEXT NOT NULL,
          FOREIGN KEY (party_id) REFERENCES $tableClients (id) ON DELETE SET NULL,
          FOREIGN KEY (invoice_id) REFERENCES $tableInvoices (id) ON DELETE SET NULL
        );
      ''');

      await _createIndexes(db);
    }

    if (oldVersion < 3) {
      await _tryAddColumn(db, tableInvoiceItems, 'image_url TEXT');
    }

    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS $tableReminders (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          category TEXT NOT NULL DEFAULT 'GENERAL',
          linked_id INTEGER,
          due_at TEXT NOT NULL,
          notes TEXT,
          is_done INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL
        );
      ''');
    }
  }

  Future<void> _tryAddColumn(Database db, String table, String colDef) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $colDef;');
    } catch (_) {
      // Column already exists.
    }
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
