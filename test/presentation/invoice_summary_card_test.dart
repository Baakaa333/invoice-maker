import 'package:arish_craft_invoice/features/invoices/presentation/widgets/invoice_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('InvoiceSummaryCard renders label, tabular amount, and subtitle', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: InvoiceSummaryCard(
            label: 'Total Collected',
            formattedAmount: 'Rs. 12,500.00',
            subtitle: '8 paid invoices',
            icon: Icons.check_circle_outline,
          ),
        ),
      ),
    );

    expect(find.text('Total Collected'), findsOneWidget);
    expect(find.text('Rs. 12,500.00'), findsOneWidget);
    expect(find.text('8 paid invoices'), findsOneWidget);
  });
}