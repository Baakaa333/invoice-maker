import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import 'app_database.dart';

class DatabaseBackupResult {
  const DatabaseBackupResult({
    required this.savedFilePath,
    required this.byteLength,
  });

  final String savedFilePath;
  final int byteLength;
}

/// Handles offline raw `.db` SQLite backup and export to device storage.
class DatabaseBackupService {
  const DatabaseBackupService(this._appDatabase);

  final AppDatabase _appDatabase;

  /// Resolves a user-accessible offline backup directory on the device.
  ///
  /// On Android, prefers external app storage (`/Android/data/<pkg>/files/backups`)
  /// which is visible in device file managers without special runtime permissions;
  /// falls back to application documents directory on iOS/desktop.
  Future<Directory> _resolveBackupDirectory() async {
    Directory? baseDir;
    if (Platform.isAndroid) {
      baseDir = await getExternalStorageDirectory();
    }
    baseDir ??= await getApplicationDocumentsDirectory();

    final backupDir = Directory(p.join(baseDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Flushes any pending SQLite pages and copies the raw `.db` file into
  /// local device storage with a timestamped filename.
  Future<DatabaseBackupResult> exportDatabaseToDeviceStorage() async {
    // Ensure database exists and flush WAL/journal pages cleanly if enabled.
    final db = await _appDatabase.database;
    try {
      await db.rawQuery('PRAGMA wal_checkpoint(FULL);');
    } catch (_) {
      // Safe no-op when database runs in default rollback-journal mode.
    }

    final sourcePath = await _appDatabase.getDatabaseFilePath();
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Local SQLite database file not found.');
    }

    final backupDir = await _resolveBackupDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${_pad(now.month)}${_pad(now.day)}_${_pad(now.hour)}${_pad(now.minute)}${_pad(now.second)}';
    final fileName = 'arish_invoice_backup_$stamp.db';
    final destinationPath = p.join(backupDir.path, fileName);

    final copied = await sourceFile.copy(destinationPath);
    final size = await copied.length();

    return DatabaseBackupResult(
      savedFilePath: copied.path,
      byteLength: size,
    );
  }

  /// Opens the native offline OS share/save sheet with the raw `.db` bytes so
  /// the user can save directly to Downloads, Files app, USB drive, or SD card.
  Future<void> shareRawDatabaseFile() async {
    final result = await exportDatabaseToDeviceStorage();
    final bytes = await File(result.savedFilePath).readAsBytes();
    await Printing.sharePdf(
      bytes: Uint8List.fromList(bytes),
      filename: p.basename(result.savedFilePath),
    );
  }

  /// Returns current on-device `.db` path and size in bytes for diagnostics.
  Future<({String path, int bytes})> getDatabaseStats() async {
    await _appDatabase.database;
    final path = await _appDatabase.getDatabaseFilePath();
    final file = File(path);
    final bytes = await file.exists() ? await file.length() : 0;
    return (path: path, bytes: bytes);
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');
}
