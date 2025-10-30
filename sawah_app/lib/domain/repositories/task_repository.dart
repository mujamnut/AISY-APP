import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/task_entity.dart';

/// Task repository interface (domain layer)
/// Defines contract for task data operations
abstract class TaskRepository {
  /// Get all tasks
  Future<Either<Failure, List<TaskEntity>>> getAllTasks();

  /// Get task by ID
  Future<Either<Failure, TaskEntity>> getTaskById(String id);

  /// Get tasks by land ID
  Future<Either<Failure, List<TaskEntity>>> getTasksByLandId(String landId);

  /// Get tasks assigned to staff
  Future<Either<Failure, List<TaskEntity>>> getTasksByStaffId(String staffId);

  /// Get tasks by status
  Future<Either<Failure, List<TaskEntity>>> getTasksByStatus(String status);

  /// Create new task
  Future<Either<Failure, TaskEntity>> createTask(TaskEntity task);

  /// Update existing task
  Future<Either<Failure, TaskEntity>> updateTask(TaskEntity task);

  /// Delete task
  Future<Either<Failure, void>> deleteTask(String id);

  /// Get overdue tasks
  Future<Either<Failure, List<TaskEntity>>> getOverdueTasks();

  /// Get tasks due today
  Future<Either<Failure, List<TaskEntity>>> getTasksDueToday();

  /// Assign task to staff
  Future<Either<Failure, TaskEntity>> assignTaskToStaff(
    String taskId,
    String staffId,
  );

  /// Update task status
  Future<Either<Failure, TaskEntity>> updateTaskStatus(
    String taskId,
    String status,
  );
}
