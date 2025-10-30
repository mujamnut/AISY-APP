import 'package:equatable/equatable.dart';

/// User entity (domain layer)
/// Business logic representation of a user
class UserEntity extends Equatable {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final DateTime? createdAt;
  final String? userId; // Auth user ID

  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.createdAt,
    this.userId,
  });

  /// Check if user is admin
  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Check if user is staff
  bool get isStaff => role.toLowerCase() == 'staff';

  /// Check if user is client
  bool get isClient => role.toLowerCase() == 'client';

  /// Get user display name
  String get displayName => name.isNotEmpty ? name : email;

  /// Get initials for avatar
  String get initials {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return email[0].toUpperCase();
  }

  @override
  List<Object?> get props => [id, name, email, role, phone, createdAt, userId];

  /// Copy with method
  UserEntity copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? phone,
    DateTime? createdAt,
    String? userId,
  }) {
    return UserEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
    );
  }
}
