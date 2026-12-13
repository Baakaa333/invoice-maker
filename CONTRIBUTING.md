# Contributing

## Architecture Rules
1. Keep SQLite queries and `SharedPreferences` calls strictly inside `features/*/data/datasources/`.
2. Keep domain entities (`features/*/domain/entities/`) immutable and free of Flutter UI or persistence imports.
3. Apply `AppTheme.tabularNums` to all monetary and numeric text styles in presentation widgets.
4. Pair every semantic color indicator with an explicit text label and icon.

## Running Verification Locally
```bash
flutter pub get
flutter analyze
flutter test
```
