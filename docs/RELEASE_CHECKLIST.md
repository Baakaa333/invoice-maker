# Release Verification Checklist

Before tagging a new mobile release of **Arish Craft Invoice**:

1. **Static Analysis**: Run `flutter analyze` and confirm zero lint warnings.
2. **Automated Tests**: Run `flutter test` across `core`, `domain`, `data`, and `presentation` suites.
3. **Airplane-Mode Smoke Test**:
   - Enable Airplane Mode on a physical device.
   - Configure Business Profile currency symbol, prefix, and default VAT/GST rate.
   - Create a client, issue a multi-item invoice with discount + tax, and export an A4 PDF.
   - Trigger an offline SQLite WAL-checkpointed backup and verify restore integrity.
4. **Version Bump**: Update `version` in `pubspec.yaml` and record changes in `CHANGELOG.md`.