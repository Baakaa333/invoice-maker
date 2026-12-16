import 'package:arish_craft_invoice/core/utils/pdf_filename_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PdfFilenameBuilder', () {
    test('strips unsafe filesystem characters from invoice and client names', () {
      expect(
        PdfFilenameBuilder.build(
          invoiceNumber: 'INV/2026/009',
          clientName: ' Everest & Co. ',
        ),
        'INV_2026_009_Everest_Co.pdf',
      );
    });

    test('omits client suffix when clientName is blank', () {
      expect(
        PdfFilenameBuilder.build(invoiceNumber: 'INV-0001', clientName: '   '),
        'INV-0001.pdf',
      );
    });
  });
}