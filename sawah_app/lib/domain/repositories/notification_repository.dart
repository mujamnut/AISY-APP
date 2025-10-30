import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/notification_entity.dart';

/// Notification repository interface (domain layer)
/// Defines contract for notification data operations
abstract class NotificationRepository {
  /// Get all notifications for current user
  Future<Either<Failure, List<NotificationEntity>>> getAllNotifications();

  /// Get unread notifications
  Future<Either<Failure, List<NotificationEntity>>> getUnreadNotifications();

  /// Mark notification as read
  Future<Either<Failure, void>> markAsRead(String notificationId);

  /// Mark all notifications as read
  Future<Either<Failure, void>> markAllAsRead();

  /// Delete notification
  Future<Either<Failure, void>> deleteNotification(String notificationId);

  /// Create notification (for system/admin notifications)
  Future<Either<Failure, NotificationEntity>> createNotification(
    NotificationEntity notification,
  );
}
