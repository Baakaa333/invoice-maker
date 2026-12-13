import '../../domain/entities/client.dart';

class ClientModel {
  const ClientModel({
    this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String createdAt;

  factory ClientModel.fromEntity(Client entity) {
    return ClientModel(
      id: entity.id,
      name: entity.name.trim(),
      phone: _nullIfEmpty(entity.phone),
      email: _nullIfEmpty(entity.email),
      address: _nullIfEmpty(entity.address),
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
      createdAt: DateTime.tryParse(createdAt) ?? DateTime.now(),
    );
  }

  static String? _nullIfEmpty(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
