import '../entities/invoice_item.dart';

class LineItemTemplate {
  const LineItemTemplate({
    required this.title,
    required this.defaultUnitPrice,
    this.defaultQuantity = 1.0,
  });

  final String title;
  final double defaultUnitPrice;
  final double defaultQuantity;

  InvoiceItem toInvoiceItem({double? quantity}) {
    return InvoiceItem.calculated(
      description: title,
      quantity: quantity ?? defaultQuantity,
      unitPrice: defaultUnitPrice,
    );
  }
}