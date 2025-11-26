class User {
  final int id;
  final String? email;
  final String? phone;
  final String role;

  User({
    required this.id,
    this.email,
    this.phone,
    this.role = 'user',
  });

  bool get isAdmin => role == 'admin';

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      role: json['role'] as String? ?? 'user',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'phone': phone,
      'role': role,
    };
  }
}
