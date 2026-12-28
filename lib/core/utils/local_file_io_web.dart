import 'dart:typed_data';

import 'package:printing/printing.dart';

Future<String> saveBytesToDeviceSubdir({
  required Uint8List bytes,
  required String subdir,
  required String fileName,
}) async {
  await Printing.sharePdf(bytes: bytes, filename: fileName);
  return 'Downloads/$fileName';
}

Future<({String savedPath, int byteLength, Uint8List bytes})>
    copyDatabaseFileToBackups({
  required String sourcePath,
  required String backupFileName,
}) {
  throw UnsupportedError(
    'Direct POSIX file copy is not used on Web; use JSON/SQLite snapshot export.',
  );
}

Future<int> getLocalFileLength(String path) async => 0;
