# Design System & Accessibility

Built around quiet, task-first financial precision (`lib/core/theme/app_theme.dart`).

## Core Principles
- **Restrained Surfaces & Single Elevation:** Crisp `#FFFFFF` cards over `#F6F7F9` ground (light) and `#161920` over `#0E1014` (dark) with `1px` structural borders and `elevation: 0` (no stacked border + drop-shadow ghost cards).
- **Tabular Numerals:** `FontFeature.tabularFigures()` applied across all quantities, unit prices, discounts, tax rates, dates, and totals for vertical alignment.
- **Purposeful Monospace:** Monospace reserved strictly for technical identifiers (`INV-0001` invoice numbers and SQLite file paths).
- **Accessible Status Pills (`InvoiceStatusBadge`):** Every status (`Paid`, `Unpaid`, `Overdue`) pairs an explicit icon with a sentence-case label and `>= 6:1` contrast foreground/background tokens via `StatusColors` `ThemeExtension`.
- **Size-Class Navigation (`AdaptiveHomeShell`):** Automatically switches between a bottom `NavigationBar` (`< 720dp`) and a leading `NavigationRail` (`>= 720dp`).
