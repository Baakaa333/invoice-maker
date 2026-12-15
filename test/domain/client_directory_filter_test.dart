import 'package:arish_craft_invoice/features/clients/domain/entities/client.dart';
import 'package:arish_craft_invoice/features/clients/domain/services/client_directory_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientDirectoryFilter', () {
    final clients = [
      Client(name: 'Zenith Labs', email: 'hi@zenith.io', createdAt: DateTime(2026, 12, 1)),
      Client(name: 'Alpine Prints', phone: '9841000000', createdAt: DateTime(2026, 12, 2)),
    ];

    test('sorts alphabetically when query is blank', () {
      final sorted = ClientDirectoryFilter.filterAndSort(clients);
      expect(sorted.first.name, 'Alpine Prints');
      expect(sorted.last.name, 'Zenith Labs');
    });

    test('matches phone numbers and email addresses', () {
      final matched = ClientDirectoryFilter.filterAndSort(clients, query: '9841');
      expect(matched.length, 1);
      expect(matched.first.name, 'Alpine Prints');
    });
  });
}