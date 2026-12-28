import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import '../utils/local_file_io.dart';
import 'app_database.dart';

class DatabaseBackupResult {
  const DatabaseBackupResult({
    required this.savedFilePath,
    required this.byteLength,
  });

  final String savedFilePath;
  final int byteLength;
}

/// Handles offline SQLite backup and export across mobile, desktop, and web.
class DatabaseBackupService {
  const DatabaseBackupService(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<Uint8List> _buildWebJsonSnapshotBytes() async {
    final db = await _appDatabase.database;
    final clients = await db.query(AppDatabase.tableClients);
    final products = await db.query(AppDatabase.tableProducts);
    final invoices = await db.query(AppDatabase.tableInvoices);
    final items = await db.query(AppDatabase.tableInvoiceItems);
    final ledger = await db.query(AppDatabase.tableLedgerEntries);
    final payload = const JsonEncoder.withIndent('  ').convert({
      'database': AppDatabase.databaseName,
      'version': AppDatabase.databaseVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'clients': clients,
      'products': products,
      'invoices': invoices,
      'invoice_items': items,
      'ledger_entries': ledger,
    });
    return Uint8List.fromList(utf8.encode(payload));
  }

  /// Flushes pending SQLite pages and exports a backup file to device storage
  /// (or triggers a browser download on Flutter Web).
  Future<DatabaseBackupResult> exportDatabaseToDeviceStorage() async {
    final db = await _appDatabase.database;
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';

    if (kIsWeb) {
      final bytes = await _buildWebJsonSnapshotBytes();
      final fileName = 'arish_invoice_backup_$stamp.json';
      final savedPath = await saveBytesToDeviceSubdir(
        bytes: bytes,
        subdir: 'backups',
        fileName: fileName,
      );
      return DatabaseBackupResult(
        savedFilePath: savedPath,
        byteLength: bytes.length,
      );
    }

    try {
      await db.rawQuery('PRAGMA wal_checkpoint(FULL);');
    } catch (_) {
      // Safe no-op when database runs in default rollback-journal mode.
    }

    final sourcePath = await _appDatabase.getDatabaseFilePath();
    final fileName = 'arish_invoice_backup_$stamp.db';
    final copied = await copyDatabaseFileToBackups(
      sourcePath: sourcePath,
      backupFileName: fileName,
    );

    return DatabaseBackupResult(
      savedFilePath: copied.savedPath,
      byteLength: copied.byteLength,
    );
  }

  /// Opens the native offline OS share/save sheet (or browser download on Web).
  Future<void> shareRawDatabaseFile() async {
    if (kIsWeb) {
      await exportDatabaseToDeviceStorage();
      return;
    }
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final sourcePath = await _appDatabase.getDatabaseFilePath();
    final copied = await copyDatabaseFileToBackups(
      sourcePath: sourcePath,
      backupFileName: 'arish_invoice_backup_$stamp.db',
    );
    await Printing.sharePdf(
      bytes: copied.bytes,
      filename: p.basename(copied.savedPath),
    );
  }

  /// Returns current on-device `.db` path and size in bytes for diagnostics.
  Future<({String path, int bytes})> getDatabaseStats() async {
    await _appDatabase.database;
    if (kIsWeb) {
      final snapshot = await _buildWebJsonSnapshotBytes();
      return (
        path: 'IndexedDB://${AppDatabase.databaseName}',
        bytes: snapshot.length,
      );
    }
    final path = await _appDatabase.getDatabaseFilePath();
    final bytes = await getLocalFileLength(path);
    return (path: path, bytes: bytes);
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');
}
