import '../../domain/entities/user_entity.dart';

/// User model (data layer)
/// Handles database serialization/deserialization
class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    required super.role,
    super.phone,
    super.createdAt,
    super.userId,
  });

  /// Create model from entity
  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      id: entity.id,
      name: entity.name,
      email: entity.email,
      role: entity.role,
      phone: entity.phone,
      createdAt: entity.createdAt,
      userId: entity.userId,
    );
  }

  /// Create model from database map
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as String,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      role: (map['role'] ?? 'client') as String,
      phone: map['phone'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
      userId: map['user_id'] as String?,
    );
  }

  /// Convert model to database map
  Map<String, dynamic> toMap({bool isInsert = false}) {
    final map = {
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'user_id': userId,
    };

    // Don't include id for inserts (database generates UUID)
    if (!isInsert && id.isNotEmpty) {
      map['id'] = id;
    }

    // Include created_at for updates only
    if (!isInsert && createdAt != null) {
      map['created_at'] = createdAt!.toIso8601String();
    }

    return map;
  }

  /// Convert to entity
  UserEntity toEntity() {
    return UserEntity(
      id: id,
      name: name,
      email: email,
      role: role,
      phone: phone,
      createdAt: createdAt,
      userId: userId,
    );
  }
}
