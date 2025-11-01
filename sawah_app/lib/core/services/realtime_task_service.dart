import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_service.dart';
import '../../domain/entities/enhanced_field_task_entity.dart';
import '../../domain/entities/field_growth_stage_entity.dart';
// Removed unused imports
import 'dart:developer' as developer;

/// Real-time service untuk menguruskan task updates dan synchronization
class RealtimeTaskService {
  final SupabaseClient _supabaseClient;
  final NotificationService _notificationService;
  final List<Function()> _listeners = [];

  RealtimeTaskService(this._supabaseClient, this._notificationService);

  /// Initialize real-time subscriptions
  void initializeRealtimeUpdates() {
    _subscribeToTaskChanges();
    _subscribeToGrowthStageChanges();
    _subscribeToFieldChanges();
    _schedulePeriodicChecks();
  }

  /// Subscribe to task changes
  void _subscribeToTaskChanges() {
    // Listen for task updates
    _supabaseClient.channel('task_updates').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'tasks',
      callback: (payload, [ref]) {
        _handleTaskChange(payload);
      },
    ).subscribe();
  }

  /// Subscribe to growth stage changes
  void _subscribeToGrowthStageChanges() {
    _supabaseClient.channel('growth_stage_updates').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'field_growth_stages',
      callback: (payload, [ref]) {
        _handleGrowthStageChange(payload);
      },
    ).subscribe();
  }

  /// Subscribe to field changes
  void _subscribeToFieldChanges() {
    _supabaseClient.channel('field_updates').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'lands',
      callback: (payload, [ref]) {
        _handleFieldChange(payload);
      },
    ).subscribe();
  }

  /// Handle task change events
  void _handleTaskChange(PostgresChangePayload payload) {
    final newRecord = payload.newRecord;
    final oldRecord = payload.oldRecord;
    final logRecord = newRecord;
    final logId = logRecord['id'];
    developer.log('Task change detected: ${payload.eventType} - $logId');

    switch (payload.eventType) {
      case PostgresChangeEvent.insert:
        _handleTaskCreated(newRecord);
        break;
      case PostgresChangeEvent.update:
        _handleTaskUpdated(newRecord, oldRecord);
        break;
      case PostgresChangeEvent.delete:
        _handleTaskDeleted(oldRecord);
        break;
      default:
        // Ignore other event types (e.g., all)
        break;
    }

    // Notify all listeners
    for (final listener in _listeners) {
      listener();
    }
  }

  /// Handle task creation
  void _handleTaskCreated(Map<String, dynamic> record) {
    try {
      final task = _mapToTask(record);
      if (task != null) {
        _notificationService.showInfoNotification('Task baru telah dicipta: ${task.taskName}');

        // Check if task is overdue immediately
        if (task.isOverdue) {
          _notificationService.showOverdueTaskNotification(task);
        }

        // Check if task has dependencies that need to be updated
        _checkAndUpdateDependents(task);
      }
    } catch (e) {
      developer.log('Error handling task creation: $e');
    }
  }

  /// Handle task updates
  void _handleTaskUpdated(Map<String, dynamic> newRecord, Map<String, dynamic>? oldRecord) {
    try {
      final oldTask = _mapToTask(oldRecord ?? {});
      final newTask = _mapToTask(newRecord);

      if (newTask == null) return;

      // Check for status changes
      if (oldTask?.status != newTask.status) {
        _handleTaskStatusChange(oldTask!, newTask);
      }

      // Check for assignment changes
      if (oldTask?.assignedTo != newTask.assignedTo && newTask.assignedTo != null) {
        _notificationService.showTaskAssignmentNotification(
          newTask,
          newTask.assignedTo!,
        );
      }

      // Check if task became overdue
      if (!oldTask!.isOverdue && newTask.isOverdue) {
        _notificationService.showOverdueTaskNotification(newTask);
      }

      // Check if task was completed and trigger dependents
      if (oldTask.status != TaskStatus.completed && newTask.status == TaskStatus.completed) {
        _triggerDependentTasks(newTask);
      }
    } catch (e) {
      developer.log('Error handling task update: $e');
    }
  }

  /// Handle task deletion
  void _handleTaskDeleted(Map<String, dynamic> record) {
    developer.log('Task deleted: ${record['id']}');
    // Handle task deletion if needed
  }

  /// Handle task status changes
  void _handleTaskStatusChange(EnhancedFieldTaskEntity oldTask, EnhancedFieldTaskEntity newTask) {
    switch (newTask.status) {
      case TaskStatus.completed:
        _notificationService.showTaskCompletionNotification(newTask);
        break;
      case TaskStatus.inProgress:
        if (oldTask.status != TaskStatus.inProgress) {
          _notificationService.showTaskStartedNotification(newTask);
        }
        break;
      default:
        if (newTask.isOverdue) {
          _notificationService.showOverdueTaskNotification(newTask);
        }
        break;
    }
  }

  /// Handle growth stage changes
  void _handleGrowthStageChange(PostgresChangePayload payload) {
    developer.log('Growth stage change detected: ${payload.eventType}');

    final record = payload.newRecord;

    try {
      final stage = _mapToGrowthStage(record);
      if (stage != null) {
        _notificationService.showGrowthStageUpdateNotification(stage);

        // Check if harvest is approaching
        if (stage.isHarvestApproaching) {
          _notificationService.showHarvestApproachingNotification(stage);
        }
      }
    } catch (e) {
      developer.log('Error handling growth stage change: $e');
    }
  }

  /// Handle field changes
  void _handleFieldChange(PostgresChangePayload payload) {
    developer.log('Field change detected: ${payload.eventType}');
    // Handle field changes if needed
  }

  /// Trigger dependent tasks when a task is completed
  Future<void> _triggerDependentTasks(EnhancedFieldTaskEntity completedTask) async {
    try {
      // Get tasks that depend on this completed task
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .eq('depends_on', completedTask.id)
          .eq('status', 'on_hold');

      final dependentTasks = (response as List)
          .map((data) => _mapToTask(data))
          .where((task) => task != null)
          .cast<EnhancedFieldTaskEntity>()
          .toList();

      for (final dependentTask in dependentTasks) {
        _notificationService.showDependencyCompletedNotification(
          completedTask,
          dependentTask.taskName,
        );

        // Update task status to pending (this would be handled by the backend)
        await _supabaseClient
            .from('tasks')
            .update({'status': 'pending'})
            .eq('id', dependentTask.id);
      }
    } catch (e) {
      developer.log('Error triggering dependent tasks: $e');
    }
  }

  /// Check and update task dependencies
  Future<void> _checkAndUpdateDependents(EnhancedFieldTaskEntity task) async {
    try {
      // This would check if the task's dependencies are met
      // and update the task status accordingly
      // Implementation depends on the TaskDependencyService
    } catch (e) {
      developer.log('Error checking task dependencies: $e');
    }
  }

  /// Schedule periodic checks for overdue tasks
  void _schedulePeriodicChecks() {
    // Check every hour for overdue tasks
    // This could be enhanced to use background processing
    // or push notifications
  }

  /// Add a listener for real-time updates
  void addRealtimeListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  /// Remove a listener
  void removeRealtimeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Manual check for overdue tasks
  Future<List<EnhancedFieldTaskEntity>> checkOverdueTasks() async {
    try {
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .lt('due_date', DateTime.now().toIso8601String())
          .neq('status', 'completed')
          .neq('status', 'cancelled')
          .order('due_date', ascending: true);

      final overdueTasks = (response as List)
          .map((data) => _mapToTask(data))
          .where((task) => task != null)
          .cast<EnhancedFieldTaskEntity>()
          .toList();

      // Send notifications for each overdue task
      for (final task in overdueTasks) {
        _notificationService.showOverdueTaskNotification(task);
      }

      return overdueTasks;
    } catch (e) {
      developer.log('Error checking overdue tasks: $e');
      return [];
    }
  }

  /// Get real-time task statistics
  Future<Map<String, int>> getTaskStatistics() async {
    try {
      final response = await _supabaseClient
          .from('task_summary')
          .select();

      final stats = response.first;
      return {
        'total': stats['total_tasks'] ?? 0,
        'pending': stats['pending_tasks'] ?? 0,
        'inProgress': stats['in_progress_tasks'] ?? 0,
        'completed': stats['completed_tasks'] ?? 0,
        'overdue': stats['overdue_tasks'] ?? 0,
      };
    } catch (e) {
      developer.log('Error getting task statistics: $e');
      return {};
    }
  }

  /// Get tasks by priority level
  Future<List<EnhancedFieldTaskEntity>> getHighPriorityTasks() async {
    try {
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .lte('priority_level', 2)
          .neq('status', 'completed')
          .neq('status', 'cancelled')
          .order('priority_level', ascending: true)
          .order('due_date', ascending: true);

      return (response as List)
          .map((data) => _mapToTask(data))
          .where((task) => task != null)
          .cast<EnhancedFieldTaskEntity>()
          .toList();
    } catch (e) {
      developer.log('Error getting high priority tasks: $e');
      return [];
    }
  }

  /// Get tasks due within specified days
  Future<List<EnhancedFieldTaskEntity>> getTasksDueInDays(int days) async {
    try {
      final futureDate = DateTime.now().add(Duration(days: days));
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .lte('due_date', futureDate.toIso8601String())
          .gt('due_date', DateTime.now().toIso8601String())
          .neq('status', 'completed')
          .neq('status', 'cancelled')
          .order('due_date', ascending: true);

      return (response as List)
          .map((data) => _mapToTask(data))
          .where((task) => task != null)
          .cast<EnhancedFieldTaskEntity>()
          .toList();
    } catch (e) {
      developer.log('Error getting tasks due in $days days: $e');
      return [];
    }
  }

  /// Sync tasks from server (for offline support)
  Future<void> syncTasksFromServer() async {
    try {
      // This would fetch all tasks from server
      // and update local storage
      // Implementation would depend on the local storage solution
      developer.log('Syncing tasks from server...');
    } catch (e) {
      developer.log('Error syncing tasks from server: $e');
    }
  }

  /// Sync a specific task
  Future<void> syncTask(String taskId) async {
    try {
      // Fetch specific task from server
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .eq('id', taskId)
          .single();

      final task = _mapToTask(response);
      if (task != null) {
        // Update local storage
        developer.log('Synced task: ${task.taskName}');
      }
    } catch (e) {
      developer.log('Error syncing task $taskId: $e');
    }
  }

  /// Cleanup subscriptions
  void dispose() {
    // Unsubscribe from all channels
    _supabaseClient.channel('task_updates').unsubscribe();
    _supabaseClient.channel('growth_stage_updates').unsubscribe();
    _supabaseClient.channel('field_updates').unsubscribe();
    _listeners.clear();
  }

  // Helper methods

  EnhancedFieldTaskEntity? _mapToTask(Map<String, dynamic> data) {
    try {
      return EnhancedFieldTaskEntity(
        id: data['id'],
        landId: data['land_id'],
        templateId: data['template_id'],
        taskName: data['task_name'] ?? '',
        taskDescription: data['task_description'],
        status: _parseTaskStatus(data['status']),
        assignedTo: data['assigned_to'],
        createdDate: DateTime.parse(data['created_date']),
        dueDate: data['due_date'] != null ? DateTime.parse(data['due_date']) : null,
        completedDate: data['completed_date'] != null ? DateTime.parse(data['completed_date']) : null,
        startedAt: data['started_at'] != null ? DateTime.parse(data['started_at']) : null,
        sequenceOrder: data['sequence_order'] ?? 1,
        dependsOn: data['depends_on'],
        estimatedDuration: data['estimated_duration'] ?? 1,
        actualDuration: data['actual_duration'],
        notes: data['notes'],
        photoEvidence: List<String>.from(data['photo_evidence'] ?? []),
        locationCoordinates: data['location_coordinates'] != null
            ? Map<String, double>.from(data['location_coordinates'])
            : null,
        priorityLevel: data['priority_level'] ?? 1,
        weatherCondition: data['weather_condition'],
        completionNotes: data['completion_notes'],
        reviewedBy: data['reviewed_by'],
        reviewedAt: data['reviewed_at'] != null ? DateTime.parse(data['reviewed_at']) : null,
        qualityRating: data['quality_rating'],
        autoGenerated: data['auto_generated'] ?? false,
        isRecurring: data['is_recurring'] ?? false,
        recurringInterval: data['recurring_interval'],
        nextDueDate: data['next_due_date'] != null ? DateTime.parse(data['next_due_date']) : null,
      );
    } catch (e) {
      developer.log('Error mapping task: $e');
      return null;
    }
  }

  FieldGrowthStageEntity? _mapToGrowthStage(Map<String, dynamic> data) {
    try {
      return FieldGrowthStageEntity(
        id: data['id'],
        landId: data['land_id'],
        cropType: data['crop_type'],
        currentStage: data['current_stage'],
        stageStartDate: DateTime.parse(data['stage_start_date']),
        estimatedHarvestDate: data['estimated_harvest_date'] != null
            ? DateTime.parse(data['estimated_harvest_date'])
            : null,
        daysInStage: data['days_in_stage'] ?? 0,
        totalProgressPercentage: data['total_progress_percentage'] ?? 0,
        notes: data['notes'],
        createdAt: DateTime.parse(data['created_at']),
        updatedAt: DateTime.parse(data['updated_at']),
        createdBy: data['created_by'],
      );
    } catch (e) {
      developer.log('Error mapping growth stage: $e');
      return null;
    }
  }

  TaskStatus _parseTaskStatus(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending':
        return TaskStatus.assigned; // map legacy 'pending' to domain 'assigned'
      case 'in_progress':
      case 'inprogress':
        return TaskStatus.inProgress;
      case 'completed':
        return TaskStatus.completed;
      case 'cancelled':
        return TaskStatus.cancelled;
      case 'on_hold':
      case 'onhold':
        return TaskStatus.onHold;
      case 'assigned':
        return TaskStatus.assigned;
      case 'draft':
        return TaskStatus.draft;
      case 'review':
        return TaskStatus.review;
      case 'rejected':
        return TaskStatus.rejected;
      default:
        return TaskStatus.draft;
    }
  }
}

/// Real-time update listener
typedef RealtimeUpdateListener = void Function();

/// Real-time event data
class RealtimeEvent {
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  RealtimeEvent({
    required this.type,
    required this.data,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}
