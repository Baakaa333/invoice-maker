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

## Key Features
- **100% Offline:** Zero network calls, zero Firebase/cloud dependencies, and built-in offline PostScript PDF fonts.
- **Sequential Auto-Numbering:** Queries SQLite (`MAX(id)` and `sqlite_sequence`) to generate `INV-0001`, `INV-0002`, etc.
- **Real-Time Calculations:** Live calculation of per-item `line_total`, `subtotal`, `discount`, `tax_amount`, and `grand_total` as you type.
- **Offline A4 PDF Export:** Preview A4 PDFs inside the app, save to local device storage, print over Wi-Fi/Bluetooth, or share offline.
- **Raw SQLite `.db` Backup:** Export or share the raw `.db` file directly from **Settings** so on-device data is never lost.

## Getting Started
If platform folders (`android/`, `ios/`) are not yet generated on your machine:
```bash
flutter create .
flutter pub get
flutter run
```
