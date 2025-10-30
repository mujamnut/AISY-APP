import 'package:equatable/equatable.dart';

/// Activity entity for recent activity feed
/// Represents various types of activities in the system
class ActivityEntity extends Equatable {
  final String id;
  final String type; // task_update, user_created, land_added, task_created, task_completed
  final String title;
  final String description;
  final String? userId;
  final String? userName;
  final String? relatedId; // task_id, land_id, etc.
  final String? relatedName;
  final DateTime createdAt;
  final String? iconType; // for different activity icons

  const ActivityEntity({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    this.userId,
    this.userName,
    this.relatedId,
    this.relatedName,
    required this.createdAt,
    this.iconType,
  });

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
        type,
        title,
        description,
        userId,
        userName,
        relatedId,
        relatedName,
        createdAt,
        iconType,
      ];

  /// Copy with method
  ActivityEntity copyWith({
    String? id,
    String? type,
    String? title,
    String? description,
    String? userId,
    String? userName,
    String? relatedId,
    String? relatedName,
    DateTime? createdAt,
    String? iconType,
  }) {
    return ActivityEntity(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      relatedId: relatedId ?? this.relatedId,
      relatedName: relatedName ?? this.relatedName,
      createdAt: createdAt ?? this.createdAt,
      iconType: iconType ?? this.iconType,
    );
  }
}
