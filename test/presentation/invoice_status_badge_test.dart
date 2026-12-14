import 'package:arish_craft_invoice/core/theme/app_theme.dart';
import 'package:arish_craft_invoice/features/invoices/domain/entities/invoice.dart';
import 'package:arish_craft_invoice/features/invoices/presentation/widgets/invoice_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('InvoiceStatusBadge displays sentence-case label and icon for each status', (tester) async {
    for (final status in InvoiceStatus.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: InvoiceStatusBadge(status: status),
          ),
        ),
      );

      expect(find.text(status.label), findsOneWidget);
      expect(find.byType(Icon), findsOneWidget);
    }
  });
}
