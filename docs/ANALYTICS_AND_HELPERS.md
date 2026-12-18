# Offline Analytics & Billing Helpers

## Monthly Revenue Trend (`MonthlyRevenueTrend`)

Aggregates offline invoices into chronological `YYYY-MM` points tracking both `billedTotal` and `collectedTotal` without external charting APIs.

## Client Balance Insights (`ClientBillingStats`)

Computes per-client `invoiceCount`, `lifetimeBilled`, and `outstandingBalance` directly from loaded domain entities.

## Amount in Words (`AmountInWords`)

Formats whole invoice amounts into South Asian `Thousand` and `Lakh` phrasing (e.g., `Two Lakh Five Thousand Rupees Only`) suitable for formal A4 tax invoice footers.