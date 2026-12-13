import '../../domain/entities/invoice.dart';
import 'invoice_item_model.dart';

class InvoiceModel {
  const InvoiceModel({
    this.id,
    required this.invoiceNumber,
    required this.clientId,
    this.clientName,
    required this.issueDate,
    required this.dueDate,
    required this.subtotal,
    required this.taxRate,
    required this.taxAmount,
    required this.discount,
    required this.grandTotal,
    required this.status,
    this.notes,
    this.items = const [],
  });

  final int? id;
  final String invoiceNumber;
  final int clientId;
  final String? clientName;
  final String issueDate;
  final String dueDate;
  final double subtotal;
  final double taxRate;
  final double taxAmount;
  final double discount;
  final double grandTotal;
  final String status;
  final String? notes;
  final List<InvoiceItemModel> items;

  factory InvoiceModel.fromEntity(Invoice entity) {
    return InvoiceModel(
      id: entity.id,
      invoiceNumber: entity.invoiceNumber.trim(),
      clientId: entity.clientId,
      clientName: entity.clientName,
      issueDate: _toIsoDate(entity.issueDate),
      dueDate: _toIsoDate(entity.dueDate),
      subtotal: entity.subtotal,
      taxRate: entity.taxRate,
      taxAmount: entity.taxAmount,
      discount: entity.discount,
      grandTotal: entity.grandTotal,
      status: entity.status.dbValue,
      notes: _nullIfEmpty(entity.notes),
      items: entity.items
          .map((item) => InvoiceItemModel.fromEntity(
                item,
                overrideInvoiceId: entity.id,
              ))
          .toList(),
    );
  }

  factory InvoiceModel.fromMap(
    Map<String, Object?> map, {
    List<InvoiceItemModel> items = const [],
  }) {
    return InvoiceModel(
      id: map['id'] as int?,
      invoiceNumber: map['invoice_number']! as String,
      clientId: map['client_id']! as int,
      clientName: map['client_name'] as String?,
      issueDate: map['issue_date']! as String,
      dueDate: map['due_date']! as String,
      subtotal: (map['subtotal']! as num).toDouble(),
      taxRate: (map['tax_rate'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (map['tax_amount'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (map['grand_total']! as num).toDouble(),
      status: (map['status'] as String?) ?? 'UNPAID',
      notes: map['notes'] as String?,
      items: items,
    );
  }

  /// Converts to a map matching the exact `invoices` SQLite table columns.
  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'invoice_number': invoiceNumber,
      'client_id': clientId,
      'issue_date': issueDate,
      'due_date': dueDate,
      'subtotal': subtotal,
      'tax_rate': taxRate,
      'tax_amount': taxAmount,
      'discount': discount,
      'grand_total': grandTotal,
      'status': status,
      'notes': notes,
    };
  }

  Invoice toEntity() {
    return Invoice(
      id: id,
      invoiceNumber: invoiceNumber,
      clientId: clientId,
      clientName: clientName,
      issueDate: DateTime.tryParse(issueDate) ?? DateTime.now(),
      dueDate: DateTime.tryParse(dueDate) ?? DateTime.now(),
      subtotal: subtotal,
      taxRate: taxRate,
      taxAmount: taxAmount,
      discount: discount,
      grandTotal: grandTotal,
      status: InvoiceStatus.fromDb(status),
      notes: notes,
      items: items.map((m) => m.toEntity()).toList(),
    );
  }

  /// Formats DateTime as `YYYY-MM-DD` so lexicographical SQLite date
  /// comparisons (`due_date < ?`) work deterministically offline.
  static String _toIsoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String? _nullIfEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
