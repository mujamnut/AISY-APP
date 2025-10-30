import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../theme/app_theme.dart';
import '../../domain/entities/enhanced_field_task_entity.dart';
import '../../domain/entities/field_growth_stage_entity.dart';
import 'dart:developer' as developer;


/// Service untuk menguruskan real-time notifications
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  BuildContext? get context => _navigatorKey.currentContext;

  void setNavigatorKey(GlobalKey<NavigatorState> navigatorKey) {
    // This can be called from the main app to set the navigator key
  }

  /// Show task completion notification
  void showTaskCompletionNotification(EnhancedFieldTaskEntity task) {
    _showSnackBar(
      '✅ Task "${task.taskName}" telah diselesaikan!',
      AppTheme.successColor,
      icon: HugeIcons.strokeRoundedCheckmarkCircle02,
      duration: const Duration(seconds: 3),
    );

    _showInAppNotification(
      title: 'Task Selesai',
      body: '${task.taskName} telah diselesaikan oleh ${task.assignedTo ?? "staff"}',
      type: NotificationType.success,
      onTap: () => _navigateToTaskDetails(task),
    );
  }

  /// Show task started notification
  void showTaskStartedNotification(EnhancedFieldTaskEntity task) {
    _showSnackBar(
      '🚀 Task "${task.taskName}" telah dimulakan!',
      AppTheme.accentColor,
      icon: HugeIcons.strokeRoundedPlay,
      duration: const Duration(seconds: 2),
    );

    _showInAppNotification(
      title: 'Task Dimulakan',
      body: '${task.taskName} sedang dijalankan oleh ${task.assignedTo ?? "staff"}',
      type: NotificationType.info,
      onTap: () => _navigateToTaskDetails(task),
    );
  }

  /// Show overdue task notification
  void showOverdueTaskNotification(EnhancedFieldTaskEntity task) {
    _showSnackBar(
      '⚠️ Task "${task.taskName}" sudah lewat tarikh akhir!',
      AppTheme.errorColor,
      icon: HugeIcons.strokeRoundedAlertCircle,
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: 'Lihat',
        textColor: Colors.white,
        onPressed: () => _navigateToTaskDetails(task),
      ),
    );

    _showInAppNotification(
      title: 'Task Lewat',
      body: '${task.taskName} telah lewat tarikh akhir (${task.dueStatusText})',
      type: NotificationType.warning,
      onTap: () => _navigateToTaskDetails(task),
    );
  }

  /// Show growth stage update notification
  void showGrowthStageUpdateNotification(FieldGrowthStageEntity stage) {
    _showSnackBar(
      '🌱 Sawah berada di tahap ${stage.stageDisplayName}',
      AppTheme.infoColor,
      icon: HugeIcons.strokeRoundedPlant,
      duration: const Duration(seconds: 3),
    );

    _showInAppNotification(
      title: 'Pertumbuhan Sawah',
      body: 'Sawah telah berpindah ke tahap ${stage.stageDisplayName}',
      type: NotificationType.info,
      onTap: () => _navigateToFieldDetails(stage.landId),
    );
  }

  /// Show harvest approaching notification
  void showHarvestApproachingNotification(FieldGrowthStageEntity stage) {
    _showSnackBar(
      '🌾 Tuai semakin hampir! (${stage.harvestStatus})',
      AppTheme.warningColor,
      icon: HugeIcons.strokeRoundedCalendar03,
      duration: const Duration(seconds: 4),
    );

    _showInAppNotification(
      title: 'Tuai Semakin Dekat',
      body: stage.harvestStatus,
      type: NotificationType.warning,
      onTap: () => _navigateToFieldDetails(stage.landId),
    );
  }

  /// Show task assignment notification
  void showTaskAssignmentNotification(EnhancedFieldTaskEntity task, String staffName) {
    _showSnackBar(
      '📋 Task "${task.taskName}" telah ditetapkan kepada $staffName',
      AppTheme.infoColor,
      icon: HugeIcons.strokeRoundedUserAdd01,
      duration: const Duration(seconds: 3),
    );

    _showInAppNotification(
      title: 'Task Ditetapkan',
      body: '${task.taskName} telah ditetapkan kepada $staffName',
      type: NotificationType.info,
      onTap: () => _navigateToTaskDetails(task),
    );
  }

  /// Show dependency completed notification
  void showDependencyCompletedNotification(EnhancedFieldTaskEntity completedTask, String dependentTaskName) {
    _showSnackBar(
      '🔗 Task "$dependentTaskName" kini tersedia',
      AppTheme.successColor,
      icon: HugeIcons.strokeRoundedLink02,
      duration: const Duration(seconds: 3),
    );

    _showInAppNotification(
      title: 'Task Tersedia',
      body: '$dependentTaskName kini boleh dimulakan kerana ${completedTask.taskName} telah selesai',
      type: NotificationType.success,
    );
  }

  /// Show bulk tasks generated notification
  void showBulkTasksGeneratedNotification(String landName, int taskCount) {
    _showSnackBar(
      '✨ $taskCount task telah dijana untuk sawah $landName',
      AppTheme.successColor,
      icon: HugeIcons.strokeRoundedMagicWand01,
      duration: const Duration(seconds: 4),
    );

    _showInAppNotification(
      title: 'Task Auto-Dijana',
      body: '$taskCount task telah dijana untuk sawah $landName',
      type: NotificationType.success,
    );
  }

  /// Show error notification
  void showErrorNotification(String message, {String? details}) {
    _showSnackBar(
      '❌ $message',
      AppTheme.errorColor,
      icon: HugeIcons.strokeRoundedAlertCircle,
      duration: const Duration(seconds: 5),
    );

    _showInAppNotification(
      title: 'Ralat',
      body: details ?? message,
      type: NotificationType.error,
    );
  }

  /// Show success notification
  void showSuccessNotification(String message) {
    _showSnackBar(
      '✅ $message',
      AppTheme.successColor,
      icon: HugeIcons.strokeRoundedCheckmarkCircle02,
      duration: const Duration(seconds: 3),
    );
  }

  /// Show warning notification
  void showWarningNotification(String message) {
    _showSnackBar(
      '⚠️ $message',
      AppTheme.warningColor,
      icon: HugeIcons.strokeRoundedAlertCircle,
      duration: const Duration(seconds: 4),
    );
  }

  /// Show info notification
  void showInfoNotification(String message) {
    _showSnackBar(
      'ℹ️ $message',
      AppTheme.infoColor,
      icon: HugeIcons.strokeRoundedInformationCircle,
      duration: const Duration(seconds: 3),
    );
  }

  /// Show custom notification with actions
  void showCustomNotification({
    required String title,
    required String body,
    required NotificationType type,
    List<NotificationAction>? actions,
    VoidCallback? onTap,
    Duration? duration,
  }) {
    _showSnackBar(
      title,
      _getNotificationColor(type),
      icon: _getNotificationIcon(type),
      duration: duration ?? const Duration(seconds: 4),
      action: actions?.firstOrNull?.toSnackBarAction(),
    );

    _showInAppNotification(
      title: title,
      body: body,
      type: type,
      actions: actions,
      onTap: onTap,
    );
  }

  /// Clear all notifications
  void clearAllNotifications() {
    // This would clear the notification queue
    developer.log('All notifications cleared');
  }

  // Private methods

  void _showSnackBar(
    String message,
    Color backgroundColor, {
    HugeIconStroke? icon,
    Duration? duration,
    SnackBarAction? action,
  }) {
    if (context == null) {
      developer.log('Cannot show snackbar: context is null');
      return;
    }

    final messenger = ScaffoldMessenger.of(context!);
    messenger.clearSnackBars();

    final snackBar = SnackBar(
      content: Row(
        children: [
          if (icon != null) ...[
            HugeIcon(
              icon: icon,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      duration: duration ?? const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      action: action,
    );

    messenger.showSnackBar(snackBar);
  }

  void _showInAppNotification({
    required String title,
    required String body,
    required NotificationType type,
    List<NotificationAction>? actions,
    VoidCallback? onTap,
  }) {
    // This would integrate with a notification system
    // For now, we'll just log it
    developer.log('Notification: $title - $body (${type.name})');

    // In a real implementation, this would:
    // 1. Add to notification list
    // 2. Show notification badge
    // 3. Store for notification screen
    // 4. Trigger push notification if app is in background
  }

  void _navigateToTaskDetails(EnhancedFieldTaskEntity task) {
    // Navigate to task details screen
    developer.log('Navigate to task details: ${task.id}');
  }

  void _navigateToFieldDetails(String fieldId) {
    // Navigate to field details screen
    developer.log('Navigate to field details: $fieldId');
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return AppTheme.successColor;
      case NotificationType.error:
        return AppTheme.errorColor;
      case NotificationType.warning:
        return AppTheme.warningColor;
      case NotificationType.info:
        return AppTheme.infoColor;
      case NotificationType.task:
        return AppTheme.accentColor;
    }
  }

  HugeIconStroke _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.success:
        return HugeIcons.strokeRoundedCheckmarkCircle02;
      case NotificationType.error:
        return HugeIcons.strokeRoundedAlertCircle;
      case NotificationType.warning:
        return HugeIcons.strokeRoundedAlertTriangle;
      case NotificationType.info:
        return HugeIcons.strokeRoundedInformationCircle;
      case NotificationType.task:
        return HugeIcons.strokeRoundedClipboardTask;
    }
  }
}

/// Notification types
enum NotificationType {
  success,
  error,
  warning,
  info,
  task,
}

/// Notification action
class NotificationAction {
  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;

  const NotificationAction({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
  });

  SnackBarAction toSnackBarAction() {
    return SnackBarAction(
      label: label,
      onPressed: onPressed,
      textColor: isPrimary ? AppTheme.accentColor : Colors.white,
    );
  }
}

/// Notification model for storing in notification list
class AppNotification {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime createdAt;
  final DateTime? readAt;
  final Map<String, dynamic>? data;
  final List<NotificationAction>? actions;
  final VoidCallback? onTap;

  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.readAt,
    this.data,
    this.actions,
    this.onTap,
  });

  bool get isRead => readAt != null;

  AppNotification markAsRead() {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      type: type,
      createdAt: createdAt,
      readAt: DateTime.now(),
      data: data,
      actions: actions,
      onTap: onTap,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'type': type.name,
      'created_at': createdAt.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
      'data': data,
      'actions': actions?.map((a) => a.label).toList(),
    };
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'],
      title: json['title'],
      body: json['body'],
      type: NotificationType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => NotificationType.info,
      ),
      createdAt: DateTime.parse(json['created_at']),
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at']) : null,
      data: json['data'],
    );
  }
}