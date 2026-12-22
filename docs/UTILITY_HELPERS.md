# Core Utility Helpers

Additional pure helpers under `lib/core/utils/`:

- `filename_sanitizer.dart` — Replaces reserved path characters and collapses whitespace for PDF/CSV exports.
- `status_badge_meta.dart` — Maps invoice states (`paid`, `sent`, `partial`, `overdue`, `draft`) to badge labels and semantic tones.
- `ratio_helper.dart` — Computes safe `0.0..1.0` ratios for progress bars and analytics widgets.
- `grace_period.dart` — Evaluates whether an unpaid invoice remains within its reminder grace window.

Unit tests live alongside existing core tests in `test/core/`.