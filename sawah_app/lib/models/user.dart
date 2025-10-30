import 'package:flutter/foundation.dart';

class AppUser {
  final String id;           // public.users.id (for reference only)
  final String name;
  final String email;
  final String? password;
  final String role;
  final String? phone;
  final DateTime? createdAt;
  final String? userId;       // auth.users.id (PRIMARY for foreign keys)

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.password,
    this.phone,
    this.createdAt,
    this.userId,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    // Debug mapping
    debugPrint('=== USER MAP DEBUG ===');
    debugPrint('Raw map keys: ${map.keys.toList()}');
    debugPrint('ID (public): ${map['id']}');
    debugPrint('User ID (auth): ${map['user_id']}');
    debugPrint('Name: ${map['name']}');
    debugPrint('Email: ${map['email']}');
    debugPrint('======================');

    return AppUser(
      id: map['id'] as String,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      role: (map['role'] ?? '') as String,
      password: map['password'] as String?,
      phone: map['phone'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      userId: map['user_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      'phone': phone,
      'created_at': createdAt?.toIso8601String(),
      'user_id': userId,
    };
  }

  // Getter untuk mudah akses ke auth user ID (primary untuk foreign keys)
  String get authUserId => userId ?? id;

  // Helper untuk semak sama ada auth user ID ada
  bool get hasAuthUserId => userId != null && userId!.isNotEmpty;

  @override
  String toString() => 'AppUser(id: $id, userId: $userId, name: $name, email: $email, role: $role)';
}
