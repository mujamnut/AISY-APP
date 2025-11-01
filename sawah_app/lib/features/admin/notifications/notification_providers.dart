import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sawah_app/domain/entities/notification_entity.dart';
import 'package:sawah_app/data/repositories/notification_repository_impl.dart';

/// Notification Repository Provider
final notificationRepositoryProvider = Provider<NotificationRepositoryImpl>((ref) {
  return NotificationRepositoryImpl();
});

/// All Notifications Provider
/// Fetches all notifications for current user
final allNotificationsProvider = FutureProvider<List<NotificationEntity>>((ref) async {
  final repository = ref.read(notificationRepositoryProvider);
  final result = await repository.getAllNotifications();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (notifications) => notifications,
  );
});

/// Unread Notifications Provider
/// Filters only unread notifications
final unreadNotificationsProvider = Provider<AsyncValue<List<NotificationEntity>>>((ref) {
  final notificationsAsync = ref.watch(allNotificationsProvider);

  return notificationsAsync.whenData((notifications) {
    return notifications.where((n) => !n.isRead).toList();
  });
});

/// Unread Count Provider
/// Counts unread notifications for badge
final unreadCountProvider = Provider<int>((ref) {
  final unreadAsync = ref.watch(unreadNotificationsProvider);

  return unreadAsync.maybeWhen(
    data: (notifications) => notifications.length,
    orElse: () => 0,
  );
});
