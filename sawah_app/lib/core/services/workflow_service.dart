import '../models/task_model.dart';
import '../models/user_model.dart';
import '../utils/logger.dart';

/// Simplified Workflow Service for Task Management
///
/// This service handles task state transitions and basic workflow operations
/// following Clean Architecture principles.
class WorkflowService {

  /// Check if user can perform action on task
  bool canPerformAction(Task task, User user, TaskAction action) {
    try {
      // Check basic permissions
      if (!_hasBasicPermission(user, action)) {
        Logger.warning('User ${user.id} lacks basic permission for $action');
        return false;
      }

      // Check task-specific permissions
      return _checkTaskPermission(task, user, action);
    } catch (e) {
      Logger.error('Error checking permissions: $e');
      return false;
    }
  }

  /// Get next valid statuses for a task
  List<TaskStatus> getNextValidStatuses(Task task, User user) {
    final currentStatus = task.status;
    final possibleStatuses = <TaskStatus>[];

    switch (currentStatus) {
      case TaskStatus.draft:
        if (user.isAdmin) {
          possibleStatuses.addAll([TaskStatus.assigned, TaskStatus.cancelled]);
        }
        break;

      case TaskStatus.assigned:
        if (user.isStaff && task.assignedToId == user.id) {
          possibleStatuses.add(TaskStatus.inProgress);
        }
        if (user.isAdmin) {
          possibleStatuses.addAll([TaskStatus.cancelled, TaskStatus.onHold]);
        }
        break;

      case TaskStatus.inProgress:
        if (user.isStaff && task.assignedToId == user.id) {
          possibleStatuses.addAll([TaskStatus.completed, TaskStatus.onHold]);
        }
        if (user.isAdmin) {
          possibleStatuses.add(TaskStatus.cancelled);
        }
        break;

      case TaskStatus.completed:
        if (user.isAdmin) {
          possibleStatuses.addAll([TaskStatus.approved, TaskStatus.rejected]);
        }
        break;

      case TaskStatus.onHold:
        if (user.isAdmin) {
          possibleStatuses.addAll([TaskStatus.assigned, TaskStatus.cancelled]);
        }
        if (user.isStaff && task.assignedToId == user.id) {
          possibleStatuses.add(TaskStatus.inProgress);
        }
        break;

      case TaskStatus.rejected:
        if (user.isStaff && task.assignedToId == user.id) {
          possibleStatuses.add(TaskStatus.inProgress);
        }
        if (user.isAdmin) {
          possibleStatuses.add(TaskStatus.cancelled);
        }
        break;

      case TaskStatus.approved:
      case TaskStatus.cancelled:
        // Final states - no transitions allowed
        break;
    }

    return possibleStatuses;
  }

  /// Update task status with validation
  TaskUpdateResult updateTaskStatus(
    Task task,
    TaskStatus newStatus,
    User updatedBy, {
    String? notes,
  }) {
    try {
      // Validate transition
      if (!getNextValidStatuses(task, updatedBy).contains(newStatus)) {
        return TaskUpdateResult.failure(
          'Cannot transition from ${task.status.displayName} to ${newStatus.displayName}',
        );
      }

      // Update task
      final updatedTask = task.copyWith(
        status: newStatus,
        updatedAt: DateTime.now(),
        updatedBy: updatedBy.id,
        notes: _appendNotes(task.notes, notes, updatedBy.name),
      );

      // Add timestamps for specific transitions
      final finalTask = _addTransitionTimestamps(updatedTask, newStatus);

      Logger.info('Task ${task.id} updated to ${newStatus.displayName} by ${updatedBy.name}');

      return TaskUpdateResult.success(finalTask);
    } catch (e) {
      Logger.error('Error updating task status: $e');
      return TaskUpdateResult.failure('Failed to update task: $e');
    }
  }

  /// Assign task to staff member
  TaskUpdateResult assignTask(Task task, User staffMember, User assignedBy) {
    try {
      if (!assignedBy.isAdmin) {
        return TaskUpdateResult.failure('Only admins can assign tasks');
      }

      if (!staffMember.isStaff) {
        return TaskUpdateResult.failure('Task can only be assigned to staff members');
      }

      if (task.status != TaskStatus.draft && task.status != TaskStatus.onHold) {
        return TaskUpdateResult.failure(
          'Can only assign tasks with status: draft or on_hold',
        );
      }

      final updatedTask = task.copyWith(
        status: TaskStatus.assigned,
        assignedToId: staffMember.id,
        assignedToName: staffMember.name,
        updatedAt: DateTime.now(),
        updatedBy: assignedBy.id,
        assignedAt: DateTime.now(),
      );

      Logger.info('Task ${task.id} assigned to ${staffMember.name} by ${assignedBy.name}');

      return TaskUpdateResult.success(updatedTask);
    } catch (e) {
      Logger.error('Error assigning task: $e');
      return TaskUpdateResult.failure('Failed to assign task: $e');
    }
  }

  /// Get task summary for display
  TaskSummary getTaskSummary(Task task) {
    return TaskSummary(
      id: task.id,
      title: task.title,
      status: task.status,
      priority: task.priority,
      assignedTo: task.assignedToName,
      dueDate: task.dueDate,
      isOverdue: _isOverdue(task),
      needsAction: _needsAction(task),
    );
  }

  // Private helper methods

  bool _hasBasicPermission(User user, TaskAction action) {
    switch (action) {
      case TaskAction.view:
        return true; // All users can view tasks
      case TaskAction.assign:
      case TaskAction.approve:
      case TaskAction.reject:
        return user.isAdmin;
      case TaskAction.start:
      case TaskAction.complete:
      case TaskAction.hold:
        return user.isStaff;
      case TaskAction.cancel:
        return user.isAdmin || user.isStaff;
    }
  }

  bool _checkTaskPermission(Task task, User user, TaskAction action) {
    switch (action) {
      case TaskAction.start:
      case TaskAction.complete:
      case TaskAction.hold:
        // Staff can only work on tasks assigned to them
        return task.assignedToId == user.id;
      case TaskAction.cancel:
        // Admins can cancel any task, staff can only cancel their own
        return user.isAdmin || (user.isStaff && task.assignedToId == user.id);
      default:
        return true;
    }
  }

  Task _addTransitionTimestamps(Task task, TaskStatus newStatus) {
    final now = DateTime.now();

    switch (newStatus) {
      case TaskStatus.inProgress:
        return task.copyWith(startedAt: now);
      case TaskStatus.completed:
        return task.copyWith(completedAt: now);
      case TaskStatus.approved:
        return task.copyWith(approvedAt: now);
      default:
        return task;
    }
  }

  String? _appendNotes(String? currentNotes, String? newNotes, String userName) {
    if (newNotes == null || newNotes.isEmpty) return currentNotes;

    final timestamp = DateTime.now().toString().substring(0, 16);
    final noteEntry = '[$timestamp] $userName: $newNotes';

    if (currentNotes == null || currentNotes.isEmpty) {
      return noteEntry;
    }

    return '$currentNotes\n$noteEntry';
  }

  bool _isOverdue(Task task) {
    if (task.dueDate == null) return false;
    if (task.status.isCompleted) return false;
    return DateTime.now().isAfter(task.dueDate!);
  }

  bool _needsAction(Task task) {
    switch (task.status) {
      case TaskStatus.assigned:
      case TaskStatus.rejected:
      case TaskStatus.onHold:
        return true;
      default:
        return false;
    }
  }
}

// Supporting classes for clean architecture

class TaskUpdateResult {
  final bool success;
  final String message;
  final Task? task;

  const TaskUpdateResult._({
    required this.success,
    required this.message,
    this.task,
  });

  factory TaskUpdateResult.success(Task task) {
    return TaskUpdateResult._(
      success: true,
      message: 'Task updated successfully',
      task: task,
    );
  }

  factory TaskUpdateResult.failure(String message) {
    return TaskUpdateResult._(
      success: false,
      message: message,
    );
  }
}

class TaskSummary {
  final String id;
  final String title;
  final TaskStatus status;
  final TaskPriority priority;
  final String? assignedTo;
  final DateTime? dueDate;
  final bool isOverdue;
  final bool needsAction;

  const TaskSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
    this.assignedTo,
    this.dueDate,
    required this.isOverdue,
    required this.needsAction,
  });
}