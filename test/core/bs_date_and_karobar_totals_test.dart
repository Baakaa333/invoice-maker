import 'package:arish_craft_invoice/core/localization/bs_date_converter.dart';
import 'package:arish_craft_invoice/features/invoices/data/models/invoice_item_model.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice_item.dart';
import 'package:arish_craft_invoice/features/reminders/data/reminder_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BsDateConverter & Karobar InvoiceTotals', () {
    test('converts known AD anchor and 2026 dates to Bikram Sambat accurately', () {
      final anchorBs = BsDateConverter.adToBs(DateTime(2013, 4, 14));
      expect(anchorBs.year, 2070);
      expect(anchorBs.month, 1);
      expect(anchorBs.day, 1);

      final bs2083 = BsDateConverter.adToBs(DateTime(2026, 4, 14));
      expect(bs2083.year, 2083);
      expect(bs2083.month, 1);
    });

    test('computes item discounts, overall discount, 13% VAT, and shipping', () {
      final items = [
        InvoiceItem.calculated(
          description: 'A4 Paper Box',
          unit: 'box',
          quantity: 2,
          unitPrice: 1000,
          itemDiscount: 100, // net 1900
        ),
      ];
      final totals = InvoiceTotals.calculate(
        items: items,
        discount: 400, // taxable base 1500
        taxRate: 13, // VAT 195
        shippingCharge: 55, // grand total 1750
      );

      expect(totals.subtotal, 1900.0);
      expect(totals.taxAmount, 195.0);
      expect(totals.shippingCharge, 55.0);
      expect(totals.grandTotal, 1750.0);
    });

    test('round-trips line item imageUrl and normalizes blank URLs to null', () {
      const url = 'https://example.com/item.png';
      final item = InvoiceItem.calculated(
        invoiceId: 1,
        description: 'Print Job',
        quantity: 1,
        unitPrice: 250,
        imageUrl: '  $url  ',
      );
      final map = InvoiceItemModel.fromEntity(item).toMap();
      expect(map['image_url'], url);
      expect(InvoiceItemModel.fromMap(map).toEntity().imageUrl, url);

      final blank = InvoiceItem.calculated(
        invoiceId: 1,
        description: 'No image',
        quantity: 1,
        unitPrice: 100,
        imageUrl: '   ',
      );
      expect(blank.imageUrl, isNull);
    });

    test('round-trips AppReminder map and flags overdue reminders', () {
      final past = DateTime.now().subtract(const Duration(hours: 2));
      final reminder = AppReminder(
        id: 7,
        title: 'Follow up INV-0007',
        category: ReminderCategory.invoice,
        linkedId: 7,
        dueAt: past,
        notes: 'Due Rs. 1500',
        createdAt: past,
      );
      final map = reminder.toMap(includeId: true);
      final restored = AppReminder.fromMap(map);
      expect(restored.id, 7);
      expect(restored.title, 'Follow up INV-0007');
      expect(restored.category, ReminderCategory.invoice);
      expect(restored.isOverdue, isTrue);
      expect(restored.isDone, isFalse);
    });
  });
}
