/// Model pengguna untuk autentikasi bersama antara App 1 (Web) dan App 2 (Flutter).
class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? noHp;
  final String? jenisKelamin;
  final String? tanggalLahir;
  final String? kotaAsal;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.noHp,
    this.jenisKelamin,
    this.tanggalLahir,
    this.kotaAsal,
  });

  bool get isAdmin => role.trim().toLowerCase() == 'admin';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _toInt(json['id']),
      name: (json['name'] ?? json['nama'] ?? 'Pengguna').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'user').toString(),
      noHp: json['no_hp']?.toString(),
      jenisKelamin: json['jenis_kelamin']?.toString(),
      tanggalLahir: json['tanggal_lahir']?.toString(),
      kotaAsal: json['kota_asal']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      if (noHp != null) 'no_hp': noHp,
      if (jenisKelamin != null) 'jenis_kelamin': jenisKelamin,
      if (tanggalLahir != null) 'tanggal_lahir': tanggalLahir,
      if (kotaAsal != null) 'kota_asal': kotaAsal,
    };
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
