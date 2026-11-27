/// Model pengguna untuk autentikasi bersama antara App 1 (Web) dan App 2 (Flutter).
class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _toInt(json['id']),
      name: (json['name'] ?? json['nama'] ?? 'Pengguna').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'operator').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
    };
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
