import '../../domain/entities/client.dart';

class ClientModel {
  const ClientModel({
    this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.partyType = 'CUSTOMER',
    this.panNumber,
    this.openingBalance = 0.0,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String partyType;
  final String? panNumber;
  final double openingBalance;
  final String createdAt;

  factory ClientModel.fromEntity(Client entity) {
    return ClientModel(
      id: entity.id,
      name: entity.name.trim(),
      phone: _nullIfEmpty(entity.phone),
      email: _nullIfEmpty(entity.email),
      address: _nullIfEmpty(entity.address),
      partyType: entity.partyType.dbValue,
      panNumber: _nullIfEmpty(entity.panNumber),
      openingBalance: entity.openingBalance,
      createdAt: entity.createdAt.toIso8601String(),
    );
  }

  factory ClientModel.fromMap(Map<String, Object?> map) {
    return ClientModel(
      id: map['id'] as int?,
      name: map['name']! as String,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      address: map['address'] as String?,
      partyType: (map['party_type'] as String?) ?? 'CUSTOMER',
      panNumber: map['pan_number'] as String?,
      openingBalance: (map['opening_balance'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['created_at']! as String,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'party_type': partyType,
      'pan_number': panNumber,
      'opening_balance': openingBalance,
      'created_at': createdAt,
    };
  }

  Client toEntity() {
    return Client(
      id: id,
      name: name,
      phone: phone,
      email: email,
      address: address,
      partyType: PartyType.fromDb(partyType),
      panNumber: panNumber,
      openingBalance: openingBalance,
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
    );
  }

  static String? _nullIfEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
