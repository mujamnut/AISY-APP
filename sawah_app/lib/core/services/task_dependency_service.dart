import 'package:dartz/dartz.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/enhanced_field_task_entity.dart';
import '../../core/errors/failures.dart';
import '../extensions/enhanced_field_task_entity_extension.dart';
import 'dart:developer' as developer;

/// Service untuk menguruskan dependencies antara task-task
class TaskDependencyService {
  final SupabaseClient _supabaseClient;

  TaskDependencyService(this._supabaseClient);

  /// Check if task dependencies are met
  Future<Either<Failure, bool>> canStartTask(String taskId) async {
    try {
      // Get the task to check its dependencies
      final taskResponse = await _supabaseClient
          .from('tasks')
          .select('depends_on')
          .eq('id', taskId)
          .single();

      final dependsOn = taskResponse['depends_on'] as String?;

      // If no dependencies, can start
      if (dependsOn == null || dependsOn.isEmpty) {
        return const Right(true);
      }

      // Check if dependent task is completed
      final dependencyResponse = await _supabaseClient
          .from('tasks')
          .select('status')
          .eq('id', dependsOn)
          .single();

      final dependencyStatus = dependencyResponse['status'] as String;
      final isCompleted = dependencyStatus == 'completed';

      developer.log('Task $taskId dependency check: $dependsOn is $dependencyStatus');

      return Right(isCompleted);

    } catch (e) {
      developer.log('Error checking task dependencies for $taskId: $e');
      return Left(ServerFailure(message: 'Gagal menyemak dependencies task: $e'));
    }
  }

  /// Get all tasks that depend on a given task
  Future<Either<Failure, List<EnhancedFieldTaskEntity>>> getDependentTasks(
    String taskId,
  ) async {
    try {
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .eq('depends_on', taskId)
          .neq('status', 'cancelled')
          .order('sequence_order', ascending: true);

      final dependentTasks = (response as List)
          .map((data) => _mapToEnhancedTask(data))
          .toList();

      developer.log('Found ${dependentTasks.length} tasks dependent on $taskId');

      return Right(dependentTasks);

    } catch (e) {
      developer.log('Error getting dependent tasks for $taskId: $e');
      return Left(ServerFailure(message: 'Gagal mendapatkan task bergantung: $e'));
    }
  }

  /// Automatically trigger dependent tasks when a task is completed
  Future<Either<Failure, List<EnhancedFieldTaskEntity>>> triggerDependentTasks(
    String completedTaskId,
  ) async {
    try {
      developer.log('Triggering dependent tasks for completed task: $completedTaskId');

      // Get tasks that depend on the completed task
      final dependentTasksResult = await getDependentTasks(completedTaskId);

      if (dependentTasksResult.isLeft()) {
        return Left(dependentTasksResult.fold((l) => l, (r) => throw Exception()));
      }

      final dependentTasks = dependentTasksResult.fold((l) => throw Exception(), (r) => r);

      // Update status of dependent tasks
      final updatedTasks = <EnhancedFieldTaskEntity>[];

      for (final task in dependentTasks) {
        // Check if all dependencies are met
        final canStartResult = await canStartTask(task.id);

        if (canStartResult.isRight() && canStartResult.fold((l) => false, (r) => r)) {
          // Update task status to assigned if it was on hold
          if (task.status == TaskStatus.onHold) {
            await _updateTaskStatus(task.id, TaskStatus.assigned);
            final updatedTask = task.copy.copyWith(status: TaskStatus.assigned);
            updatedTasks.add(updatedTask);
          }
        }
      }

      developer.log('Triggered ${updatedTasks.length} dependent tasks');
      return Right(updatedTasks);

    } catch (e) {
      developer.log('Error triggering dependent tasks: $e');
      return Left(ServerFailure(message: 'Gagal mencetuskan task bergantung: $e'));
    }
  }

  /// Update task sequences when field conditions change
  Future<Either<Failure, void>> updateTaskSequences(String landId) async {
    try {
      developer.log('Updating task sequences for field $landId');

      // Get all tasks for the field
      final response = await _supabaseClient
          .from('tasks')
          .select('id, sequence_order, template_id')
          .eq('land_id', landId)
          .eq('auto_generated', true)
          .order('sequence_order', ascending: true);

      final tasks = response as List;

      // Reorder sequences if needed (ensure continuous sequence)
      for (int i = 0; i < tasks.length; i++) {
        final expectedOrder = i + 1;
        final currentOrder = tasks[i]['sequence_order'] as int?;

        if (currentOrder != expectedOrder) {
          await _supabaseClient
              .from('tasks')
              .update({
                'sequence_order': expectedOrder,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', tasks[i]['id']);

          developer.log('Updated task ${tasks[i]['id']} sequence from $currentOrder to $expectedOrder');
        }
      }

      return const Right(null);

    } catch (e) {
      developer.log('Error updating task sequences: $e');
      return Left(ServerFailure(message: 'Gagal mengemas kini urutan task: $e'));
    }
  }

  /// Create dependency chain for a set of tasks
  Future<Either<Failure, void>> createDependencyChain(
    List<String> taskIdsInOrder,
  ) async {
    try {
      if (taskIdsInOrder.length < 2) {
        return const Right(null); // No dependencies needed for single task
      }

      developer.log('Creating dependency chain for ${taskIdsInOrder.length} tasks');

      // Create sequential dependencies
      for (int i = 1; i < taskIdsInOrder.length; i++) {
        await _supabaseClient
            .from('tasks')
            .update({
              'depends_on': taskIdsInOrder[i - 1],
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', taskIdsInOrder[i]);

        developer.log('Set dependency: ${taskIdsInOrder[i]} depends on ${taskIdsInOrder[i - 1]}');
      }

      return const Right(null);

    } catch (e) {
      developer.log('Error creating dependency chain: $e');
      return Left(ServerFailure(message: 'Gagal mencipta rantaian dependencies: $e'));
    }
  }

  /// Check for circular dependencies in a task set
  Future<Either<Failure, bool>> hasCircularDependencies(List<String> taskIds) async {
    try {
      // Simple circular dependency detection using DFS
      final visited = <String>{};
      final recursionStack = <String>{};

      Future<bool> hasCycle(String taskId) async {
        if (recursionStack.contains(taskId)) {
          return true; // Circular dependency found
        }

        if (visited.contains(taskId)) {
          return false; // Already processed
        }

        visited.add(taskId);
        recursionStack.add(taskId);

        // Check dependencies of current task
        for (final otherTaskId in taskIds) {
          if (await _isDependentOn(otherTaskId, taskId)) {
            if (await hasCycle(otherTaskId)) {
              return true;
            }
          }
        }

        recursionStack.remove(taskId);
        return false;
      }

      for (final taskId in taskIds) {
        if (await hasCycle(taskId)) {
          return const Right(true); // Circular dependency detected
        }
      }

      return const Right(false); // No circular dependencies

    } catch (e) {
      developer.log('Error checking circular dependencies: $e');
      return Left(ServerFailure(message: 'Gagal menyemak dependencies circular: $e'));
    }
  }

  /// Get dependency tree for a task
  Future<Either<Failure, Map<String, List<String>>>> getDependencyTree(
    String taskId,
  ) async {
    try {
      final dependencyTree = <String, List<String>>{};

      // Get tasks that this task depends on
      final taskResponse = await _supabaseClient
          .from('tasks')
          .select('depends_on')
          .eq('id', taskId)
          .single();

      final dependsOn = taskResponse['depends_on'] as String?;

      if (dependsOn != null && dependsOn.isNotEmpty) {
        dependencyTree[taskId] = [dependsOn];
      } else {
        dependencyTree[taskId] = [];
      }

      // Get tasks that depend on this task
      final dependentsResponse = await _supabaseClient
          .from('tasks')
          .select('id')
          .eq('depends_on', taskId);

      final dependents = (dependentsResponse as List)
          .map((data) => data['id'] as String)
          .toList();

      dependencyTree['dependents'] = dependents;

      return Right(dependencyTree);

    } catch (e) {
      developer.log('Error getting dependency tree for $taskId: $e');
      return Left(ServerFailure(message: 'Gagal mendapatkan pokok dependencies: $e'));
    }
  }

  // Private helper methods

  Future<bool> _isDependentOn(String taskId, String dependencyId) async {
    try {
      final response = await _supabaseClient
          .from('tasks')
          .select('depends_on')
          .eq('id', taskId)
          .single();

      final dependsOn = response['depends_on'] as String?;
      return dependsOn == dependencyId;
    } catch (e) {
      return false;
    }
  }

  Future<void> _updateTaskStatus(String taskId, TaskStatus status) async {
    await _supabaseClient
        .from('tasks')
        .update({
          'status': _taskStatusToDb(status),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', taskId);
  }

  EnhancedFieldTaskEntity _mapToEnhancedTask(Map<String, dynamic> data) {
    return EnhancedFieldTaskEntity(
      id: data['id'],
      landId: data['land_id'],
      templateId: data['template_id'],
      taskName: data['task_name'],
      taskDescription: data['task_description'],
      status: _taskStatusFromDb(data['status'] as String?),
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
  }

  // Local status mapping helpers to avoid enum method conflicts
  TaskStatus _taskStatusFromDb(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'draft':
        return TaskStatus.draft;
      case 'assigned':
      case 'pending':
        return TaskStatus.assigned;
      case 'in_progress':
      case 'inprogress':
        return TaskStatus.inProgress;
      case 'review':
        return TaskStatus.review;
      case 'completed':
        return TaskStatus.completed;
      case 'rejected':
        return TaskStatus.rejected;
      case 'cancelled':
        return TaskStatus.cancelled;
      case 'on_hold':
      case 'onhold':
        return TaskStatus.onHold;
      default:
        return TaskStatus.draft;
    }
  }

  String _taskStatusToDb(TaskStatus status) {
    switch (status) {
      case TaskStatus.draft:
        return 'draft';
      case TaskStatus.assigned:
        return 'assigned';
      case TaskStatus.inProgress:
        return 'in_progress';
      case TaskStatus.review:
        return 'review';
      case TaskStatus.completed:
        return 'completed';
      case TaskStatus.rejected:
        return 'rejected';
      case TaskStatus.cancelled:
        return 'cancelled';
        case TaskStatus.onHold:
          return 'on_hold';
      }
  }
}

