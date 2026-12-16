# CSV Export & Receivable Aging Reports

## Offline CSV Ledger Export

`InvoiceCsvExporter` produces RFC-4180 compliant comma-separated summaries of invoices so studio owners can import offline records into desktop spreadsheets or year-end tax workbooks without cloud lock-in.

- Automatically quotes client names containing commas or line breaks.
- Formats monetary columns to two fixed decimal places and dates in `YYYY-MM-DD`.

## Accounts Receivable Aging

`InvoiceAgingReport` groups unpaid invoices relative to a reference date into standard accounting buckets:

| Bucket | Definition |
| --- | --- |
| Current | Not yet past `dueDate` (`<= 0` days past due) |
| 1-30 Days | `1` to `30` days past `dueDate` |
| 31-60 Days | `31` to `60` days past `dueDate` |
| 61-90 Days | `61` to `90` days past `dueDate` |
| 90+ Days | More than `90` days past `dueDate` |