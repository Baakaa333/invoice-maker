class PaymentTermPreset {
  const PaymentTermPreset({
    required this.key,
    required this.label,
    required this.days,
  });

  final String key;
  final String label;
  final int days;

  DateTime computeDueDate(DateTime issueDate) {
    final normalized = DateTime(issueDate.year, issueDate.month, issueDate.day);
    return normalized.add(Duration(days: days < 0 ? 0 : days));
  }
}

class PaymentTerms {
  const PaymentTerms._();

  static const dueOnReceipt = PaymentTermPreset(
    key: 'due_on_receipt',
    label: 'Due on Receipt',
    days: 0,
  );
  static const net7 = PaymentTermPreset(
    key: 'net_7',
    label: 'Net 7 Days',
    days: 7,
  );
  static const net15 = PaymentTermPreset(
    key: 'net_15',
    label: 'Net 15 Days',
    days: 15,
  );
  static const net30 = PaymentTermPreset(
    key: 'net_30',
    label: 'Net 30 Days',
    days: 30,
  );

  static const List<PaymentTermPreset> presets = [
    dueOnReceipt,
    net7,
    net15,
    net30,
  ];
}