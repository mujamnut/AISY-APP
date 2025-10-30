import 'package:dartz/dartz.dart';
import '../../core/errors/exceptions.dart' as app_exceptions;
import '../../core/errors/failures.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/supabase_datasource.dart';
import '../models/notification_model.dart';

/// Notification repository implementation (data layer)
/// Implements NotificationRepository interface using Supabase
class NotificationRepositoryImpl implements NotificationRepository {
  @override
  Future<Either<Failure, List<NotificationEntity>>> getAllNotifications() async {
    try {
      Logger.info('Fetching all notifications');

      // Get current user ID
      final currentUser = SupabaseDatasource.currentUser;
      if (currentUser == null) {
        return Left(AuthFailure(message: 'User not authenticated'));
      }

      final response = await SupabaseDatasource.client
          .from('notifications')
          .select()
          .eq('receiver_id', currentUser.id)
          .order('created_at', ascending: false);

      final notifications = (response as List)
          .map((json) => NotificationModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      Logger.success('Fetched ${notifications.length} notifications');
      return Right(notifications);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error fetching notifications', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error fetching notifications', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<NotificationEntity>>> getUnreadNotifications() async {
    try {
      Logger.info('Fetching unread notifications');

      // Get current user ID
      final currentUser = SupabaseDatasource.currentUser;
      if (currentUser == null) {
        return Left(AuthFailure(message: 'User not authenticated'));
      }

      final response = await SupabaseDatasource.client
          .from('notifications')
          .select()
          .eq('receiver_id', currentUser.id)
          .eq('is_read', false)
          .order('created_at', ascending: false);

      final notifications = (response as List)
          .map((json) => NotificationModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      Logger.success('Fetched ${notifications.length} unread notifications');
      return Right(notifications);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error fetching unread notifications', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error fetching unread notifications', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAsRead(String notificationId) async {
    try {
      Logger.info('Marking notification as read: $notificationId');

      await SupabaseDatasource.client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId);

      Logger.success('Notification marked as read');
      return const Right(null);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error marking notification as read', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error marking notification as read', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAllAsRead() async {
    try {
      Logger.info('Marking all notifications as read');

      // Get current user ID
      final currentUser = SupabaseDatasource.currentUser;
      if (currentUser == null) {
        return Left(AuthFailure(message: 'User not authenticated'));
      }

      await SupabaseDatasource.client
          .from('notifications')
          .update({'is_read': true})
          .eq('receiver_id', currentUser.id)
          .eq('is_read', false);

      Logger.success('All notifications marked as read');
      return const Right(null);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error marking all notifications as read', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error marking all notifications as read', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteNotification(String notificationId) async {
    try {
      Logger.info('Deleting notification: $notificationId');

      await SupabaseDatasource.client
          .from('notifications')
          .delete()
          .eq('id', notificationId);

      Logger.success('Notification deleted');
      return const Right(null);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error deleting notification', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error deleting notification', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, NotificationEntity>> createNotification(
    NotificationEntity notification,
  ) async {
    try {
      Logger.info('Creating notification: ${notification.title}');

      final model = NotificationModel.fromEntity(notification);
      final response = await SupabaseDatasource.client
          .from('notifications')
          .insert(model.toMap())
          .select()
          .single();

      final createdNotification = NotificationModel.fromMap(response).toEntity();

      Logger.success('Notification created: ${createdNotification.id}');
      return Right(createdNotification);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error creating notification', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error creating notification', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }
}
