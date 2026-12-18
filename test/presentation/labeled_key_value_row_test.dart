import 'package:arish_craft_invoice/core/widgets/labeled_key_value_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LabeledKeyValueRow displays aligned label and formatted amount', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LabeledKeyValueRow(
            label: 'Grand Total',
            value: 'Rs. 4,520.00',
            isEmphasized: true,
          ),
        ),
      ),
    );

    expect(find.text('Grand Total'), findsOneWidget);
    expect(find.text('Rs. 4,520.00'), findsOneWidget);
  });
}