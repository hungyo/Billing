class Customer {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String state; // place of supply; empty = same as store
  final String gstin; // optional, for B2B
  final DateTime createdAt;

  const Customer({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.state = '',
    this.gstin = '',
    required this.createdAt,
  });

  Customer copyWith({
    String? name,
    String? phone,
    String? email,
    String? address,
    String? state,
    String? gstin,
  }) =>
      Customer(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        address: address ?? this.address,
        state: state ?? this.state,
        gstin: gstin ?? this.gstin,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'state': state,
        'gstin': gstin,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        phone: m['phone'] as String? ?? '',
        email: m['email'] as String? ?? '',
        address: m['address'] as String? ?? '',
        state: m['state'] as String? ?? '',
        gstin: m['gstin'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (m['createdAt'] as num?)?.toInt() ?? 0),
      );
}
