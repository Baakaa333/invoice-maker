# Testing Strategy

Arish Craft Invoice maintains a fast, 100% offline test suite covering pure domain logic, SQLite serialization models, and accessible Material 3 widgets.

## Layers Covered

1. **Core Utilities (`test/core/`)**: Validates currency presets, payment term date math, sequential invoice numbering, formatters, and form validators.
2. **Domain Services & Extensions (`test/domain/`)**: Verifies live tax/discount totals, revenue summaries, overdue resolution, and search filters without database dependencies.
3. **Data Models (`test/data/`)**: Exercises round-trip `toMap()` and `fromMap()` conversions and foreign-key guards for SQLite persistence.
4. **Presentation Widgets (`test/presentation/`)**: Asserts semantic labels, icons, and contrast-friendly status badges.

## Running Tests

```bash
flutter test --coverage
```