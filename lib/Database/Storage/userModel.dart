/// The logged-in user. The keys are the same in the API and the database.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.address = '',
    this.emailVerifiedAt = '',
    this.isActive = false,
    this.createdAt = '',
    this.updatedAt = '',
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String emailVerifiedAt;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  /// Reads both the API reply and a database row.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    String text(String key) => map[key]?.toString() ?? '';

    return UserModel(
      id: int.parse(text('id')),
      name: text('name'),
      email: text('email'),
      phone: text('phone'),
      address: text('address'),
      emailVerifiedAt: text('email_verified_at'),
      isActive: map['is_active'] == 1 || map['is_active'] == true,
      createdAt: text('created_at'),
      updatedAt: text('updated_at'),
    );
  }

  /// Used to save the user in the database. SQLite has no bool, so 1 or 0.
  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'email_verified_at': emailVerifiedAt,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}