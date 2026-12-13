# Changelog

## [1.0.0] - 2026-12-13
### Added
- Singleton SQLite engine (`AppDatabase`) with `PRAGMA foreign_keys = ON` and indexed `clients`, `invoices`, and `invoice_items` tables.
- Feature-First Clean Architecture modules for `business_profile`, `clients`, and `invoices`.
- Sequential invoice auto-numbering (`INV-0001`, `INV-0002`, ...) backed by `MAX(id)` and `sqlite_sequence`.
- Live real-time `InvoiceTotals.calculate` engine for line items, discount, tax rate, and grand total.
- Size-class adaptive Material 3 light/dark UI with tabular numerals and accessible `InvoiceStatusBadge` pills.
- 100% offline A4 PDF preview, save-to-device, Wi-Fi/Bluetooth printing, and offline share (`PdfInvoiceService`).
- Local raw SQLite `.db` backup and export service (`DatabaseBackupService`).
- Unit tests for domain calculations, status parsing, data models, and formatters.
