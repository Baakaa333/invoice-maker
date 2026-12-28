import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<Directory> _resolveBaseDir() async {
  Directory? baseDir;
  if (Platform.isAndroid) {
    baseDir = await getExternalStorageDirectory();
  }
  return baseDir ?? await getApplicationDocumentsDirectory();
}

Future<String> saveBytesToDeviceSubdir({
  required Uint8List bytes,
  required String subdir,
  required String fileName,
}) async {
  final baseDir = await _resolveBaseDir();
  final targetDir = Directory(p.join(baseDir.path, subdir));
  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }
  final file = File(p.join(targetDir.path, fileName));
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

Future<({String savedPath, int byteLength, Uint8List bytes})>
    copyDatabaseFileToBackups({
  required String sourcePath,
  required String backupFileName,
}) async {
  final sourceFile = File(sourcePath);
  if (!await sourceFile.exists()) {
    throw const FileSystemException('Local SQLite database file not found.');
  }
  final baseDir = await _resolveBaseDir();
  final backupDir = Directory(p.join(baseDir.path, 'backups'));
  if (!await backupDir.exists()) {
    await backupDir.create(recursive: true);
  }
  final copied = await sourceFile.copy(p.join(backupDir.path, backupFileName));
  final bytes = await copied.readAsBytes();
  return (
    savedPath: copied.path,
    byteLength: bytes.length,
    bytes: bytes,
  );
}

Future<int> getLocalFileLength(String path) async {
  final file = File(path);
  return await file.exists() ? await file.length() : 0;
}
