import 'package:equatable/equatable.dart';

/// Notification entity (domain layer)
/// Business logic representation of a notification
class NotificationEntity extends Equatable {
  final String id;
  final String? senderId;
  final String receiverId;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String? type; // info, warning, error, success
  final String? relatedId; // ID of related entity (task, land, etc.)

  const NotificationEntity({
    required this.id,
    this.senderId,
    required this.receiverId,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.type,
    this.relatedId,
  });

  /// Check if notification is from system
  bool get isSystemNotification => senderId == null;

  /// Get notification icon based on type
  String get icon {
    switch (type?.toLowerCase()) {
      case 'warning':
        return 'warning';
      case 'error':
        return 'error';
      case 'success':
        return 'check_circle';
      case 'info':
      default:
        return 'info';
    }
  }

  /// Get notification color based on type
  String get color {
    switch (type?.toLowerCase()) {
      case 'warning':
        return 'orange';
      case 'error':
        return 'red';
      case 'success':
        return 'green';
      case 'info':
      default:
        return 'blue';
    }
  }

  /// Get time ago string
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 365) {
      return '${difference.inDays ~/ 365} tahun yang lalu';
    } else if (difference.inDays > 30) {
      return '${difference.inDays ~/ 30} bulan yang lalu';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} hari yang lalu';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} jam yang lalu';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minit yang lalu';
    } else {
      return 'Baru sahaja';
    }
  }

  @override
  List<Object?> get props => [
        id,
        senderId,
        receiverId,
        title,
        message,
        isRead,
        createdAt,
        type,
        relatedId,
      ];

  /// Copy with method
  NotificationEntity copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    String? title,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    String? type,
    String? relatedId,
  }) {
    return NotificationEntity(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      title: title ?? this.title,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
      relatedId: relatedId ?? this.relatedId,
    );
  }
}
