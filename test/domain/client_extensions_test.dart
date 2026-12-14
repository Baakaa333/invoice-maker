import 'package:arish_craft_invoice/features/clients/domain/entities/client.dart';
import 'package:arish_craft_invoice/features/clients/domain/entities/client_extensions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientDomainExtensions', () {
    test('extracts single or two-letter uppercase initials', () {
      final singleWord = Client(
        name: 'Northstar',
        createdAt: DateTime(2026, 12, 14),
      );
      final multiWord = Client(
        name: 'Apex Creative Agency',
        phone: '9800000001',
        address: 'Kathmandu',
        createdAt: DateTime(2026, 12, 14),
      );

      expect(singleWord.initials, 'N');
      expect(singleWord.hasContactInfo, isFalse);
      expect(multiWord.initials, 'AC');
      expect(multiWord.hasContactInfo, isTrue);
      expect(multiWord.summaryLine, '9800000001  •  Kathmandu');
    });
  });
}
