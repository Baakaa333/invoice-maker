enum StatusTone { neutral, info, success, warning, danger }

class StatusBadgeMeta {
  const StatusBadgeMeta({required this.label, required this.tone});

  final String label;
  final StatusTone tone;
}

/// Resolves human-readable badge copy and semantic tone for invoice statuses.
StatusBadgeMeta resolveInvoiceStatusBadge(String rawStatus) {
  switch (rawStatus.trim().toLowerCase()) {
    case 'paid':
      return const StatusBadgeMeta(label: 'Paid', tone: StatusTone.success);
    case 'sent':
      return const StatusBadgeMeta(label: 'Sent', tone: StatusTone.info);
    case 'overdue':
      return const StatusBadgeMeta(label: 'Overdue', tone: StatusTone.danger);
    case 'partial':
    case 'partially_paid':
      return const StatusBadgeMeta(label: 'Partial', tone: StatusTone.warning);
    default:
      return const StatusBadgeMeta(label: 'Draft', tone: StatusTone.neutral);
  }
}