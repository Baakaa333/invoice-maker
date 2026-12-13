import 'package:arish_craft_invoice/features/clients/data/models/client_model.dart';
import 'package:arish_craft_invoice/features/clients/domain/entities/client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientModel', () {
    test('normalizes blank optional fields to null on fromEntity', () {
      final entity = Client(
        id: 7,
        name: '  Apex Studio  ',
        phone: '   ',
        email: '',
        address: 'Kathmandu',
        createdAt: DateTime.utc(2026, 12, 13),
      );

      final model = ClientModel.fromEntity(entity);
      final map = model.toMap(includeId: true);

      expect(map['id'], 7);
      expect(map['name'], 'Apex Studio');
      expect(map['phone'], isNull);
      expect(map['email'], isNull);
      expect(map['address'], 'Kathmandu');
    });

    test('round-trips through fromMap and toEntity', () {
      final model = ClientModel.fromMap({
        'id': 3,
        'name': 'Northstar',
        'phone': '9800000000',
        'email': 'billing@northstar.local',
        'address': 'Lalitpur',
        'created_at': '2026-12-13T00:00:00.000Z',
      });

      final entity = model.toEntity();
      expect(entity.id, 3);
      expect(entity.name, 'Northstar');
      expect(entity.phone, '9800000000');
    });
  });
}
