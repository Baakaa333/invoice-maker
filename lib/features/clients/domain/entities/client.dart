enum PartyType {
  customer('CUSTOMER', 'Customer'),
  supplier('SUPPLIER', 'Supplier');

  const PartyType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static PartyType fromDb(String? raw) {
    if (raw != null && raw.trim().toUpperCase() == 'SUPPLIER') {
      return PartyType.supplier;
    }
    return PartyType.customer;
  }
}

class Client {
  const Client({
    this.id,
    required this.name,
    this.phone,
    this.email,
    this.address,
    this.partyType = PartyType.customer,
    this.panNumber,
    this.openingBalance = 0.0,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final PartyType partyType;
  final String? panNumber;

  /// Positive = To Receive (Receivable), Negative = To Pay (Payable).
  final double openingBalance;
  final DateTime createdAt;

  bool get isSupplier => partyType == PartyType.supplier;
  bool get isCustomer => partyType == PartyType.customer;

  Client copyWith({
    int? id,
    String? name,
    String? phone,
    String? email,
    String? address,
    PartyType? partyType,
    String? panNumber,
    double? openingBalance,
    DateTime? createdAt,
  }) {
    return Client(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      partyType: partyType ?? this.partyType,
      panNumber: panNumber ?? this.panNumber,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Client &&
        other.id == id &&
        other.name == name &&
        other.phone == phone &&
        other.email == email &&
        other.address == address &&
        other.partyType == partyType &&
        other.panNumber == panNumber &&
        other.openingBalance == openingBalance &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        phone,
        email,
        address,
        partyType,
        panNumber,
        openingBalance,
        createdAt,
      );
}
