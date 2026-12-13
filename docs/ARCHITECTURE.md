# Clean Architecture Guide

## Layer Responsibilities

1. **Domain Layer (`features/*/domain/`)**
   - Pure Dart immutable entities (`Client`, `Invoice`, `InvoiceItem`, `BusinessProfile`) and value objects (`InvoiceTotals`).
   - Abstract repository contracts (`ClientRepository`, `InvoiceRepository`, `BusinessProfileRepository`).
   - Zero imports from `flutter`, `sqflite`, `shared_preferences`, or `pdf`.

2. **Data Layer (`features/*/data/`)**
   - Data transfer models (`ClientModel`, `InvoiceModel`, `InvoiceItemModel`, `BusinessProfileModel`) implementing `fromMap`, `toMap`, `fromEntity`, and `toEntity`.
   - Local datasources (`ClientLocalDataSource`, `InvoiceLocalDataSource`, `BusinessProfileLocalDataSource`) encapsulating parameterized SQLite queries, transactions, and `SharedPreferences`.
   - Repository implementations translating database exceptions (such as SQLite `ON DELETE RESTRICT` foreign key violations) into typed domain exceptions (`ClientHasInvoicesException`).

3. **Presentation & Services Layer (`features/*/presentation/`, `features/invoices/services/`)**
   - Riverpod `AsyncNotifier` and derived `Provider` graphs.
   - Material 3 screens (`InvoicesDashboardScreen`, `CreateInvoiceScreen`, `InvoiceDetailScreen`, `ClientsListScreen`, `ClientFormScreen`, `BusinessSettingsScreen`).
   - `PdfInvoiceService` generating A4 documents completely offline.
