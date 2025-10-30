/// Core User Model for Clean Architecture
///
/// Simplified user model for workflow management
class User {
  final String id;
  final String name;
  final String email;
  final UserRole role;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isStaff => role == UserRole.staff;
  bool get isClient => role == UserRole.client;

  @override
  String toString() {
    return 'User(id: $id, name: $name, role: $role)';
  }
}

enum UserRole {
  admin('Admin'),
  staff('Staff'),
  client('Client');

  const UserRole(this.displayName);
  final String displayName;
}