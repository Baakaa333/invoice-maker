# SQLite Database Schema

Managed by `AppDatabase.instance` (`lib/core/database/app_database.dart`) in `arish_invoice_offline.db`.
Every connection runs `PRAGMA foreign_keys = ON;` in `_onConfigure`.

## Tables

### 1. `clients`
| Column | Type | Constraints |
|---|---|---|
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` |
| `name` | `TEXT` | `NOT NULL` |
| `phone` | `TEXT` | nullable |
| `email` | `TEXT` | nullable |
| `address` | `TEXT` | nullable |
| `created_at` | `TEXT` | `NOT NULL` (ISO-8601 timestamp) |

### 2. `invoices`
| Column | Type | Constraints |
|---|---|---|
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` |
| `invoice_number` | `TEXT` | `NOT NULL UNIQUE` (`INV-0001`, `INV-0002`, ...) |
| `client_id` | `INTEGER` | `NOT NULL`, `FOREIGN KEY REFERENCES clients(id) ON DELETE RESTRICT` |
| `issue_date` | `TEXT` | `NOT NULL` (`YYYY-MM-DD`) |
| `due_date` | `TEXT` | `NOT NULL` (`YYYY-MM-DD`) |
| `subtotal` | `REAL` | `NOT NULL` |
| `tax_rate` | `REAL` | `NOT NULL DEFAULT 0.0` |
| `tax_amount` | `REAL` | `NOT NULL DEFAULT 0.0` |
| `discount` | `REAL` | `NOT NULL DEFAULT 0.0` |
| `grand_total` | `REAL` | `NOT NULL` |
| `status` | `TEXT` | `NOT NULL DEFAULT 'UNPAID'` (`UNPAID`, `PAID`, `OVERDUE`) |
| `notes` | `TEXT` | nullable |

### 3. `invoice_items`
| Column | Type | Constraints |
|---|---|---|
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` |
| `invoice_id` | `INTEGER` | `NOT NULL`, `FOREIGN KEY REFERENCES invoices(id) ON DELETE CASCADE` |
| `description` | `TEXT` | `NOT NULL` |
| `quantity` | `REAL` | `NOT NULL` |
| `unit_price` | `REAL` | `NOT NULL` |
| `line_total` | `REAL` | `NOT NULL` |

## Indexes & Backup
- `idx_invoices_client_id` on `invoices(client_id)`
- `idx_invoices_status` on `invoices(status)`
- `idx_invoice_items_invoice_id` on `invoice_items(invoice_id)`
- `DatabaseBackupService` executes `PRAGMA wal_checkpoint(FULL);` before copying the raw `.db` file to device storage.
