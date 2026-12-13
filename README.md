# Invoice Maker — 100% Offline Flutter Invoicing App

A 100% offline mobile invoicing application built in **Flutter** using **Feature-First Clean Architecture**, **Riverpod**, **SQLite (`sqflite`)**, **`shared_preferences`**, and **offline A4 PDF generation (`pdf` + `printing`)**.

## Tech Stack
- **State Management:** `flutter_riverpod`
- **Local Database:** `sqflite` + `path` (`PRAGMA foreign_keys = ON`)
- **Business Settings:** `shared_preferences`
- **Offline A4 PDF & Printing:** `pdf` + `printing` + `path_provider`
- **Formatting:** `intl`

## Architecture (`lib/`)
```text
lib/
├── core/
│   ├── database/
│   │   ├── app_database.dart             # Singleton SQLite setup, schema & migrations
│   │   └── database_backup_service.dart  # Offline raw .db backup & share export
│   ├── theme/
│   │   └── app_theme.dart                # High-contrast Material 3 light/dark theme + tabular numerals
│   └── utils/
│       └── formatters.dart               # Currency, quantity, percent & date formatters
├── features/
│   ├── business_profile/
│   │   ├── data/                         # SharedPreferences datasource, model & repository impl
│   │   ├── domain/                       # BusinessProfile entity & repository interface
│   │   └── presentation/                 # Riverpod providers & Settings/Backup screen
│   ├── clients/
│   │   ├── data/                         # ClientModel, SQLite datasource & repository impl
│   │   ├── domain/                       # Client entity & repository interface
│   │   └── presentation/                 # Client directory & Add/Edit Client form
│   └── invoices/
│       ├── data/                         # InvoiceModel, InvoiceItemModel, SQLite datasource & repo impl
│       ├── domain/                       # Invoice, InvoiceItem, InvoiceTotals & repo interface
│       ├── services/
│       │   └── pdf_invoice_service.dart  # 100% offline A4 PDF generator, saver & printer
│       └── presentation/                 # Dashboard, Create/Edit Invoice & Invoice Detail screens
└── main.dart
```

## Documentation
- [Clean Architecture Guide](docs/ARCHITECTURE.md)
- [SQLite Database Schema](docs/DATABASE_SCHEMA.md)
- [Offline A4 PDF Export](docs/PDF_EXPORT.md)
- [Design System & Accessibility](docs/DESIGN_SYSTEM.md)
- [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [License](LICENSE)

## Getting Started
```bash
flutter create .
flutter pub get
flutter test
flutter run
```
