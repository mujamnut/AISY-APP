import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/supabase_datasource.dart';
import '../models/task_model.dart';

/// Task repository implementation (data layer)
class TaskRepositoryImpl implements TaskRepository {
  @override
  Future<Either<Failure, List<TaskEntity>>> getAllTasks() async {
    try {
      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .order('created_at', ascending: false);

      final tasks = (response as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(tasks);
    } catch (e) {
      Logger.error('Error fetching tasks', e);
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, TaskEntity>> getTaskById(String id) async {
    try {
      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .eq('id', id)
          .single();

      return Right(TaskModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(NotFoundFailure(message: 'Task not found'));
    }
  }

  @override
  Future<Either<Failure, List<TaskEntity>>> getTasksByLandId(String landId) async {
    try {
      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .eq('land_id', landId)
          .order('due_date', ascending: true);

      final tasks = (response as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(tasks);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<TaskEntity>>> getTasksByStaffId(String staffId) async {
    try {
      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .eq('assigned_to', staffId)
          .order('due_date', ascending: true);

      final tasks = (response as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(tasks);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<TaskEntity>>> getTasksByStatus(String status) async {
    try {
      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .eq('status', status)
          .order('due_date', ascending: true);

      final tasks = (response as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(tasks);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, TaskEntity>> createTask(TaskEntity task) async {
    try {
      final model = TaskModel.fromEntity(task);
      final response = await SupabaseDatasource.client
          .from('tasks')
          .insert(model.toMap(forInsert: true))
          .select()
          .single();

      return Right(TaskModel.fromMap(response).toEntity());
    } catch (e) {
      Logger.error('Error creating task', e);
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, TaskEntity>> updateTask(TaskEntity task) async {
    try {
      final model = TaskModel.fromEntity(task);
      final response = await SupabaseDatasource.client
          .from('tasks')
          .update(model.toMap())
          .eq('id', task.id)
          .select()
          .single();

      return Right(TaskModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTask(String id) async {
    try {
      await SupabaseDatasource.client.from('tasks').delete().eq('id', id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<TaskEntity>>> getOverdueTasks() async {
    try {
      final now = DateTime.now().toIso8601String();
      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .lt('due_date', now)
          .neq('status', 'completed')
          .order('due_date', ascending: true);

      final tasks = (response as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(tasks);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<TaskEntity>>> getTasksDueToday() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final response = await SupabaseDatasource.client
          .from('tasks')
          .select()
          .gte('due_date', startOfDay.toIso8601String())
          .lt('due_date', endOfDay.toIso8601String())
          .order('due_date', ascending: true);

      final tasks = (response as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(tasks);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, TaskEntity>> assignTaskToStaff(String taskId, String staffId) async {
    try {
      final response = await SupabaseDatasource.client
          .from('tasks')
          .update({'assigned_to': staffId})
          .eq('id', taskId)
          .select()
          .single();

      return Right(TaskModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, TaskEntity>> updateTaskStatus(String taskId, String status) async {
    try {
      final updateMap = <String, dynamic>{
        'status': status,
        // set done_at when completed, otherwise null
        'done_at': status.toLowerCase() == 'completed'
            ? DateTime.now().toIso8601String()
            : null,
      };

      final response = await SupabaseDatasource.client
          .from('tasks')
          .update(updateMap)
          .eq('id', taskId)
          .select()
          .single();

      return Right(TaskModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
