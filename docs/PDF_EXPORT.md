# Offline A4 PDF Export & Printing

`PdfInvoiceService` (`lib/features/invoices/services/pdf_invoice_service.dart`) generates printable A4 PDFs with zero internet access.

## Design Decisions
- **Zero-Network Typography:** Uses PostScript Type1 Helvetica bundled inside `package:pdf` so PDF generation never downloads Google Fonts or remote assets.
- **WinAnsi Currency Safety:** Standard PostScript Type1 Helvetica covers Latin-1 / WinAnsi code points (`<= 255`). Non-Latin-1 symbols such as `₹` (`U+20B9`) are normalized to `Rs. ` inside PDF output so exported files never display missing-glyph boxes, while the Flutter UI renders `₹` natively.
- **Multi-Page Support:** Uses `pw.MultiPage` (`PdfPageFormat.a4`) with automatic pagination and `Page X of Y` footers for long itemized invoices.
- **Device Storage & Sharing:**
  - `savePdfToDevice` writes `<invoice_number>.pdf` to local app/external storage under `invoices/`.
  - `printInvoice` invokes `Printing.layoutPdf` for offline Wi-Fi, Bluetooth, or system print spools.
  - `shareInvoicePdf` invokes `Printing.sharePdf` for offline saving to Downloads/Files or local device sharing.
