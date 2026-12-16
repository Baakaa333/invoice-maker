# Security & Privacy Policy

## Offline-First Data Guarantee

Arish Craft Invoice operates 100% offline. No invoice data, client contact records, or business profile settings are transmitted over the network or synced to external telemetry services.

## Local Storage Safeguards

- **SQLite Sandbox**: The application database resides inside the platform-private application documents directory.
- **Parameterized Queries**: All `sqflite` reads and writes use bound parameters to prevent SQL injection.
- **User-Initiated Exports**: PDF and backup files are written or shared strictly through explicit OS share/file-picker intents triggered by the user.

## Reporting a Vulnerability

If you discover a security or data-integrity issue, please open a private security advisory on GitHub or contact the maintainer directly before public disclosure.