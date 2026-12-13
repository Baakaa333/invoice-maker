import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Singleton SQLite database manager for offline invoicing data.
///
/// Enforces foreign key constraints on every connection and manages schema
/// creation, migrations, and raw database file path access for local backups.
class AppDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  static const String databaseName = 'arish_invoice_offline.db';
  static const int databaseVersion = 1;

  // Table names
  static const String tableClients = 'clients';
  static const String tableInvoices = 'invoices';
  static const String tableInvoiceItems = 'invoice_items';

  Database? _database;

  /// Returns the singleton [Database] instance, opening it if needed.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _initDatabase();
    return _database!;
  }

  /// Resolves the on-device SQLite file path (used for opening and raw `.db` backup).
  Future<String> getDatabaseFilePath() async {
    final dbDir = await getDatabasesPath();
    return p.join(dbDir, databaseName);
  }

  Future<Database> _initDatabase() async {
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
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableInvoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL UNIQUE,
        client_id INTEGER NOT NULL,
        issue_date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        subtotal REAL NOT NULL,
        tax_rate REAL NOT NULL DEFAULT 0.0,
        tax_amount REAL NOT NULL DEFAULT 0.0,
        discount REAL NOT NULL DEFAULT 0.0,
        grand_total REAL NOT NULL,
        status TEXT NOT NULL DEFAULT 'UNPAID',
        notes TEXT,
        FOREIGN KEY (client_id) REFERENCES $tableClients (id) ON DELETE RESTRICT
      );
    ''');

    await db.execute('''
      CREATE TABLE $tableInvoiceItems (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL,
        description TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_price REAL NOT NULL,
        line_total REAL NOT NULL,
        FOREIGN KEY (invoice_id) REFERENCES $tableInvoices (id) ON DELETE CASCADE
      );
    ''');

    await db.execute(
      'CREATE INDEX idx_invoices_client_id ON $tableInvoices (client_id);',
    );
    await db.execute(
      'CREATE INDEX idx_invoices_status ON $tableInvoices (status);',
    );
    await db.execute(
      'CREATE INDEX idx_invoice_items_invoice_id ON $tableInvoiceItems (invoice_id);',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future schema migrations go here keyed by oldVersion < targetVersion.
  }

  /// Closes the active database connection and clears the cached reference.
  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
