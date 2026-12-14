# Local SQLite Backup & Export Guide

`DatabaseBackupService` (`lib/core/database/database_backup_service.dart`) ensures offline financial records can be backed up without any cloud account.

## Backup Integrity
1. Before copying `arish_invoice_offline.db`, the service executes `PRAGMA wal_checkpoint(FULL);` so any pending Write-Ahead Log pages are flushed into the main SQLite database file.
2. Backups are saved with a deterministic timestamp (`arish_invoice_backup_YYYYMMDD_HHMMSS.db`) inside:
   - **Android:** External app files directory (`/Android/data/<package>/files/backups/`)
   - **iOS / Desktop:** Application documents directory (`<Documents>/backups/`)
3. Using **Save / share `.db` file** invokes the native OS share/save sheet completely offline so copies can be saved to Downloads, USB OTG drives, or SD cards.
