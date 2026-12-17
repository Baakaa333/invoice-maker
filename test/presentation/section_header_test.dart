import 'package:arish_craft_invoice/core/widgets/section_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SectionHeader renders title and invokes trailing button', (tester) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SectionHeader(
            title: 'Recent Invoices',
            trailingLabel: 'View All',
            onTrailingTap: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.text('Recent Invoices'), findsOneWidget);
    await tester.tap(find.text('View All'));
    expect(pressed, isTrue);
  });
}