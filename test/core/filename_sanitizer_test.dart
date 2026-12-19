import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_maker/core/utils/filename_sanitizer.dart';

void main() {
  test('sanitizeExportFilename replaces reserved characters and collapses spaces', () {
    expect(
      sanitizeExportFilename('  INV/2026: Acme * Corp  '),
      'INV_2026_Acme_Corp',
    );
  });

  test('sanitizeExportFilename uses fallback when input becomes empty', () {
    expect(sanitizeExportFilename('///:::***'), 'invoice');
    expect(sanitizeExportFilename('', fallback: 'backup'), 'backup');
  });
}