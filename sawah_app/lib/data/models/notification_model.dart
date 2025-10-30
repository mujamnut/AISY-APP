import '../../domain/entities/notification_entity.dart';

/// Notification model (data layer)
/// Handles database serialization/deserialization
class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    super.senderId,
    required super.receiverId,
    required super.title,
    required super.message,
    required super.isRead,
    required super.createdAt,
    super.type,
    super.relatedId,
  });

  /// Create model from entity
  factory NotificationModel.fromEntity(NotificationEntity entity) {
    return NotificationModel(
      id: entity.id,
      senderId: entity.senderId,
      receiverId: entity.receiverId,
      title: entity.title,
      message: entity.message,
      isRead: entity.isRead,
      createdAt: entity.createdAt,
      type: entity.type,
      relatedId: entity.relatedId,
    );
  }

  /// Create model from database map
  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['notification_id'] as String? ?? map['id'] as String,
      senderId: map['sender_id'] as String?,
      receiverId: map['receiver_id'] as String,
      title: map['title'] as String,
      message: map['message'] as String,
      isRead: map['is_read'] as bool? ?? false,
      createdAt: DateTime.parse(map['created_at'].toString()),
      type: map['type'] as String?,
      relatedId: map['related_id'] as String?,
    );
  }

  /// Convert model to database map
  Map<String, dynamic> toMap() {
    return {
      'notification_id': id,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'title': title,
      'message': message,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
      'type': type,
      'related_id': relatedId,
    };
  }

  /// Convert to entity
  NotificationEntity toEntity() {
    return NotificationEntity(
      id: id,
      senderId: senderId,
      receiverId: receiverId,
      title: title,
      message: message,
      isRead: isRead,
      createdAt: createdAt,
      type: type,
      relatedId: relatedId,
    );
  }
}
