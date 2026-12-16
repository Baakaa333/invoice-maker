import 'package:arish_craft_invoice/core/widgets/empty_state_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('EmptyStatePlaceholder triggers action callback on button tap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStatePlaceholder(
            icon: Icons.receipt_long_outlined,
            title: 'No invoices yet',
            message: 'Create your first offline invoice to get started.',
            actionLabel: 'New Invoice',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('No invoices yet'), findsOneWidget);
    await tester.tap(find.text('New Invoice'));
    expect(tapped, isTrue);
  });
}