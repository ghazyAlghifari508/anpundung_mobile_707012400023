/// Model akun pengguna Anpundung yang disimpan bersama token autentikasi di SQLite.
class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String token;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.token = '',
  });

  factory UserModel.fromJson(
    Map<String, dynamic> json, {
    String? fallbackToken,
  }) {
    final nestedUser = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;

    return UserModel(
      id: _parseInt(nestedUser['id']),
      name: (nestedUser['nama'] ?? nestedUser['name'] ?? 'Warga Bandung')
          .toString(),
      email: (nestedUser['email'] ?? '').toString(),
      role: (nestedUser['role'] ?? 'user').toString(),
      token: (json['token'] ?? nestedUser['api_token'] ?? fallbackToken ?? '')
          .toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': id,
      'name': name,
      'email': email,
      'role': role,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['user_id'] as int,
      name: map['name'] as String,
      email: map['email'] as String,
      role: map['role'] as String,
      token: (map['token'] as String?) ?? '',
    );
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    String? role,
    String? token,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      token: token ?? this.token,
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
