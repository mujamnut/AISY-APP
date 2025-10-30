import 'dart:async';
import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../../models/sawah.dart';
import 'notification_service.dart';

/// Service for managing reminders and notifications for tasks and field phases
class ReminderService {
  final TaskRepository _taskRepository;
  final NotificationService _notificationService;

  Timer? _reminderTimer;
  bool _isRunning = false;

  // Reminder thresholds (in days before due date)
  static const List<int> reminderThresholds = [7, 3, 1]; // 7 days, 3 days, 1 day before

  ReminderService({
    required TaskRepository taskRepository,
    required NotificationService notificationService,
  })  : _taskRepository = taskRepository,
        _notificationService = notificationService;

  /// Start the reminder service
  void startReminderService() {
    if (_isRunning) {
      print('Reminder service is already running');
      return;
    }

    print('Starting reminder service...');
    _isRunning = true;

    // Check for reminders every 6 hours
    _reminderTimer = Timer.periodic(const Duration(hours: 6), (_) {
      _checkAndSendReminders();
    });

    // Run initial check
    _checkAndSendReminders();
  }

  /// Stop the reminder service
  void stopReminderService() {
    if (!_isRunning) {
      print('Reminder service is not running');
      return;
    }

    print('Stopping reminder service...');
    _isRunning = false;
    _reminderTimer?.cancel();
    _reminderTimer = null;
  }

  /// Check if reminder service is running
  bool get isRunning => _isRunning;

  /// Manually trigger reminder check
  Future<void> checkRemindersNow() async {
    await _checkAndSendReminders();
  }

  /// Main reminder checking logic
  Future<void> _checkAndSendReminders() async {
    try {
      print('Checking reminders at ${DateTime.now()}');

      // Get all pending and in-progress tasks
      final pendingTasksResult = await _taskRepository.getTasksByStatus('pending');
      final inProgressTasksResult = await _taskRepository.getTasksByStatus('in_progress');

      await pendingTasksResult.fold(
        (failure) => print('Failed to get pending tasks: ${failure.message}'),
        (pendingTasks) async {
          await inProgressTasksResult.fold(
            (failure) => print('Failed to get in-progress tasks: ${failure.message}'),
            (inProgressTasks) async {
              final allActiveTasks = [...pendingTasks, ...inProgressTasks];

              for (final task in allActiveTasks) {
                await _checkTaskReminders(task);
              }

              print('Reminder check completed. Checked ${allActiveTasks.length} tasks.');
            },
          );
        },
      );
    } catch (e) {
      print('Error in reminder check: $e');
    }
  }

  /// Check and send reminders for a specific task
  Future<void> _checkTaskReminders(TaskEntity task) async {
    if (task.dueDate == null) return;

    final now = DateTime.now();
    final dueDate = task.dueDate!;
    final daysUntilDue = dueDate.difference(now).inDays;

    // Check each reminder threshold
    for (final threshold in reminderThresholds) {
      if (daysUntilDue == threshold) {
        await _sendTaskReminder(task, threshold);
        break; // Only send one reminder per check cycle
      }
    }

    // Check if task is overdue
    if (daysUntilDue < 0 && !task.isCompleted) {
      await _sendOverdueTaskReminder(task, daysUntilDue.abs());
    }
  }

  /// Send task reminder
  Future<void> _sendTaskReminder(TaskEntity task, int daysUntilDue) async {
    try {
      String reminderMessage;

      switch (daysUntilDue) {
        case 7:
          reminderMessage = 'Task "${task.title}" akan jatuh tempo dalam 7 hari';
          break;
        case 3:
          reminderMessage = 'Task "${task.title}" akan jatuh tempo dalam 3 hari';
          break;
        case 1:
          reminderMessage = 'Task "${task.title}" akan jatuh tempo esok';
          break;
        default:
          reminderMessage = 'Task "${task.title}" akan jatuh tempo';
      }

      _notificationService.showWarningNotification(reminderMessage);

      // TODO: Create notification in database
      print('Sent reminder for task: ${task.title} ($daysUntilDue days until due)');

      _logReminderSent(task.id, 'task_reminder', daysUntilDue);
    } catch (e) {
      print('Error sending task reminder: $e');
    }
  }

  /// Send overdue task reminder
  Future<void> _sendOverdueTaskReminder(TaskEntity task, int daysOverdue) async {
    try {
      String overdueMessage;

      if (daysOverdue == 1) {
        overdueMessage = 'Task "${task.title}" sudah lewat 1 hari';
      } else {
        overdueMessage = 'Task "${task.title}" sudah lewat $daysOverdue hari';
      }

      _notificationService.showErrorNotification(overdueMessage);

      // TODO: Create notification in database
      print('Sent overdue reminder for task: ${task.title} ($daysOverdue days overdue)');

      _logReminderSent(task.id, 'overdue_reminder', -daysOverdue);
    } catch (e) {
      print('Error sending overdue reminder: $e');
    }
  }

  /// Send phase transition reminder
  Future<void> sendPhaseTransitionReminder(
    Sawah field,
    String currentPhase,
    String nextPhase,
    int daysUntilTransition,
  ) async {
    try {
      String reminderMessage;

      if (daysUntilTransition <= 0) {
        reminderMessage = 'Sawah ${field.nama} sudah sedia untuk berpindah ke fasa: ${_getPhaseDisplayName(nextPhase)}';
      } else {
        reminderMessage = 'Sawah ${field.nama} akan berpindah ke fasa ${_getPhaseDisplayName(nextPhase)} dalam $daysUntilTransition hari';
      }

      _notificationService.showInfoNotification(reminderMessage);

      print('Sent phase transition reminder: $reminderMessage');

      _logReminderSent(field.id, 'phase_transition', daysUntilTransition);
    } catch (e) {
      print('Error sending phase transition reminder: $e');
    }
  }

  /// Send harvest reminder
  Future<void> sendHarvestReminder(
    Sawah field,
    int daysUntilHarvest,
  ) async {
    try {
      String reminderMessage;

      if (daysUntilHarvest <= 0) {
        reminderMessage = 'Sawah ${field.nama} sudah sedia untuk dituai!';
      } else if (daysUntilHarvest <= 7) {
        reminderMessage = 'Sawah ${field.nama} akan dituai dalam $daysUntilHarvest hari';
      } else {
        reminderMessage = 'Sawah ${field.nama} dijangka dituai dalam $daysUntilHarvest hari';
      }

      _notificationService.showInfoNotification(reminderMessage);

      print('Sent harvest reminder: $reminderMessage');

      _logReminderSent(field.id, 'harvest_reminder', daysUntilHarvest);
    } catch (e) {
      print('Error sending harvest reminder: $e');
    }
  }

  /// Send field progress update
  Future<void> sendFieldProgressUpdate(
    Sawah field,
    double currentProgress,
    String nextMilestone,
  ) async {
    try {
      final progressPercentage = currentProgress.round();
      final message = 'Progress ${field.nama}: $progressPercentage% - Seterusnya: $nextMilestone';

      _notificationService.showInfoNotification(message);

      print('Sent progress update: $message');

      _logReminderSent(field.id, 'progress_update', progressPercentage);
    } catch (e) {
      print('Error sending progress update: $e');
    }
  }

  /// Get upcoming reminders for display
  Future<Either<Failure, List<ReminderInfo>>> getUpcomingReminders() async {
    try {
      final reminders = <ReminderInfo>[];

      // Get upcoming task reminders
      final pendingTasksResult = await _taskRepository.getTasksByStatus('pending');
      final inProgressTasksResult = await _taskRepository.getTasksByStatus('in_progress');

      await pendingTasksResult.fold(
        (failure) => print('Failed to get pending tasks: ${failure.message}'),
        (pendingTasks) async {
          await inProgressTasksResult.fold(
            (failure) => print('Failed to get in-progress tasks: ${failure.message}'),
            (inProgressTasks) {
              final allActiveTasks = [...pendingTasks, ...inProgressTasks];

              for (final task in allActiveTasks) {
                if (task.dueDate != null) {
                  final daysUntilDue = task.dueDate!.difference(DateTime.now()).inDays;

                  if (daysUntilDue >= 0 && daysUntilDue <= 7) {
                    reminders.add(ReminderInfo(
                      id: 'task_${task.id}',
                      type: ReminderType.task,
                      title: task.title,
                      message: 'Akan jatuh tempo dalam $daysUntilDue hari',
                      targetDate: task.dueDate!,
                      priority: _getReminderPriority(daysUntilDue),
                    ));
                  }
                }
              }
            },
          );
        },
      );

      // Sort by priority and date
      reminders.sort((a, b) {
        if (a.priority != b.priority) {
          return b.priority.index - a.priority.index;
        }
        return a.targetDate.compareTo(b.targetDate);
      });

      return Right(reminders.take(10).toList()); // Return top 10 reminders
    } catch (e) {
      return Left(ServerFailure(message: 'Error getting upcoming reminders: $e'));
    }
  }

  /// Log reminder sent to database
  Future<void> _logReminderSent(
    String entityId,
    String reminderType,
    int value,
  ) async {
    try {
      // TODO: Implement logging to database
      // This would create a record in a reminders_log table
      print('Logged reminder: $reminderType for entity $entityId with value $value');
    } catch (e) {
      print('Error logging reminder: $e');
    }
  }

  /// Get reminder priority based on days until due
  ReminderPriority _getReminderPriority(int daysUntilDue) {
    if (daysUntilDue <= 1) {
      return ReminderPriority.high;
    } else if (daysUntilDue <= 3) {
      return ReminderPriority.medium;
    } else {
      return ReminderPriority.low;
    }
  }

  /// Get display name for phase
  String _getPhaseDisplayName(String phase) {
    switch (phase) {
      case 'penyediaan_tanah':
        return 'Penyediaan Tanah';
      case 'penanaman':
        return 'Penanaman';
      case 'pertumbuhan':
        return 'Pertumbuhan';
      case 'pembajaan_dan_penjagaan':
        return 'Pembajaan & Penjagaan';
      case 'persediaan_tuaian':
        return 'Persediaan Tuaian';
      case 'siap_dituai':
        return 'Siap Dituai';
      default:
        return phase;
    }
  }

  /// Get reminder statistics
  Map<String, dynamic> getReminderStats() {
    return {
      'isRunning': _isRunning,
      'reminderThresholds': reminderThresholds,
      'lastCheck': DateTime.now().toIso8601String(),
      'timerActive': _reminderTimer?.isActive ?? false,
    };
  }

  /// Configure reminder thresholds
  void configureReminderThresholds(List<int> thresholds) {
    // TODO: Implement configuration persistence
    print('Configured reminder thresholds: $thresholds');
  }

  /// Dispose resources
  void dispose() {
    stopReminderService();
  }
}

/// Information about a reminder for display
class ReminderInfo {
  final String id;
  final ReminderType type;
  final String title;
  final String message;
  final DateTime targetDate;
  final ReminderPriority priority;

  const ReminderInfo({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.targetDate,
    required this.priority,
  });

  /// Get formatted target date
  String get formattedTargetDate {
    return '${targetDate.day}/${targetDate.month}/${targetDate.year}';
  }

  /// Get days until target
  int get daysUntilTarget {
    return targetDate.difference(DateTime.now()).inDays;
  }

  /// Get priority color
  String get priorityColor {
    switch (priority) {
      case ReminderPriority.high:
        return '#EF4444'; // Red
      case ReminderPriority.medium:
        return '#F59E0B'; // Orange
      case ReminderPriority.low:
        return '#10B981'; // Green
    }
  }

  /// Get type icon
  String get typeIcon {
    switch (type) {
      case ReminderType.task:
        return '📋';
      case ReminderType.phase:
        return '🔄';
      case ReminderType.harvest:
        return '🌾';
      case ReminderType.progress:
        return '📊';
    }
  }
}

/// Types of reminders
enum ReminderType {
  task,
  phase,
  harvest,
  progress,
}

/// Reminder priority levels
enum ReminderPriority {
  low,
  medium,
  high,
}