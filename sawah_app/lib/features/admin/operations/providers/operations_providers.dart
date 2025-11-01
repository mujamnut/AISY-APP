import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sawah_app/domain/entities/task_entity.dart';
import 'package:sawah_app/domain/entities/user_entity.dart';
import 'package:sawah_app/domain/entities/land_entity.dart';
import 'package:sawah_app/domain/repositories/task_repository.dart';
import 'package:sawah_app/domain/repositories/user_repository.dart';
import 'package:sawah_app/domain/repositories/land_repository.dart';
import 'package:sawah_app/data/repositories/task_repository_impl.dart';
import 'package:sawah_app/data/repositories/user_repository_impl.dart';
import 'package:sawah_app/data/repositories/land_repository_impl.dart';

// ============================================================================
// REPOSITORY PROVIDERS
// ============================================================================

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl();
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl();
});

final landRepositoryProvider = Provider<LandRepository>((ref) {
  return LandRepositoryImpl();
});

// ============================================================================
// STATE PROVIDERS
// ============================================================================

/// Search query state for tasks
final taskSearchQueryProvider = StateProvider<String>((ref) => '');

/// Selected status filter
final taskStatusFilterProvider = StateProvider<String>((ref) => 'all');

/// Selected staff filter
final taskStaffFilterProvider = StateProvider<String>((ref) => 'all');

/// Selected land filter
final taskLandFilterProvider = StateProvider<String>((ref) => 'all');

// ============================================================================
// DATA PROVIDERS
// ============================================================================

/// All tasks provider with auto-refresh
final allTasksProvider = FutureProvider<List<TaskEntity>>((ref) async {
  final repository = ref.read(taskRepositoryProvider);
  final result = await repository.getAllTasks();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (tasks) => tasks,
  );
});

/// Staff users provider for task assignment
final staffUsersProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.read(userRepositoryProvider);
  final result = await repository.getUsersByRole('staff');

  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// All lands provider for task assignment to lands
final allLandsForTasksProvider = FutureProvider<List<LandEntity>>((ref) async {
  final repository = ref.read(landRepositoryProvider);
  final result = await repository.getAllLands();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (lands) => lands,
  );
});

/// Filtered tasks based on search and filters
final filteredTasksProvider = Provider<AsyncValue<List<TaskEntity>>>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);
  final searchQuery = ref.watch(taskSearchQueryProvider).toLowerCase();
  final statusFilter = ref.watch(taskStatusFilterProvider);
  final staffFilter = ref.watch(taskStaffFilterProvider);
  final landFilter = ref.watch(taskLandFilterProvider);

  return tasksAsync.whenData((tasks) {
    return tasks.where((task) {
      // Search filter
      final matchesSearch = searchQuery.isEmpty ||
          task.title.toLowerCase().contains(searchQuery) ||
          (task.description?.toLowerCase().contains(searchQuery) ?? false);

      // Status filter
      final matchesStatus = statusFilter == 'all' ||
          task.status.toLowerCase() == statusFilter.toLowerCase();

      // Staff filter
      final matchesStaff = staffFilter == 'all' ||
          task.assignedTo == staffFilter;

      // Land filter
      final matchesLand = landFilter == 'all' ||
          task.landId == landFilter;

      return matchesSearch && matchesStatus && matchesStaff && matchesLand;
    }).toList();
  });
});

// ============================================================================
// STATISTICS PROVIDERS
// ============================================================================

/// Task statistics provider
final taskStatsProvider = Provider<TaskStats>((ref) {
  final tasksAsync = ref.watch(allTasksProvider);

  return tasksAsync.when(
    data: (tasks) {
      final pendingCount = tasks.where((t) => t.isPending).length;
      final inProgressCount = tasks.where((t) => t.isInProgress).length;
      final completedCount = tasks.where((t) => t.isCompleted).length;
      final cancelledCount = tasks.where((t) => t.isCancelled).length;
      final overdueCount = tasks.where((t) => t.isOverdue).length;

      return TaskStats(
        totalTasks: tasks.length,
        pendingTasks: pendingCount,
        inProgressTasks: inProgressCount,
        completedTasks: completedCount,
        cancelledTasks: cancelledCount,
        overdueTasks: overdueCount,
      );
    },
    loading: () => const TaskStats(
      totalTasks: 0,
      pendingTasks: 0,
      inProgressTasks: 0,
      completedTasks: 0,
      cancelledTasks: 0,
      overdueTasks: 0,
    ),
    error: (_, __) => const TaskStats(
      totalTasks: 0,
      pendingTasks: 0,
      inProgressTasks: 0,
      completedTasks: 0,
      cancelledTasks: 0,
      overdueTasks: 0,
    ),
  );
});

// ============================================================================
// TASK MANAGEMENT PROVIDER
// ============================================================================

/// Task management operations provider
final taskManagementProvider = StateNotifierProvider<TaskManagementNotifier, AsyncValue<void>>((ref) {
  return TaskManagementNotifier(
    ref.read(taskRepositoryProvider),
    ref,
  );
});

/// Task management state notifier
class TaskManagementNotifier extends StateNotifier<AsyncValue<void>> {
  final TaskRepository _repository;
  final Ref _ref;

  TaskManagementNotifier(this._repository, this._ref) : super(const AsyncValue.data(null));

  /// Create new task
  Future<bool> createTask(TaskEntity task) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.createTask(task);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (createdTask) {
          state = const AsyncValue.data(null);
          // Refresh the tasks list
          _ref.invalidate(allTasksProvider);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }

  /// Update task
  Future<bool> updateTask(TaskEntity task) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.updateTask(task);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (updatedTask) {
          state = const AsyncValue.data(null);
          // Refresh the tasks list
          _ref.invalidate(allTasksProvider);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }

  /// Delete task
  Future<bool> deleteTask(String taskId) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.deleteTask(taskId);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (_) {
          state = const AsyncValue.data(null);
          // Refresh the tasks list
          _ref.invalidate(allTasksProvider);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }

  /// Assign task to staff
  Future<bool> assignTaskToStaff(String taskId, String staffId) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.assignTaskToStaff(taskId, staffId);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (updatedTask) {
          state = const AsyncValue.data(null);
          // Refresh the tasks list
          _ref.invalidate(allTasksProvider);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }

  /// Update task status
  Future<bool> updateTaskStatus(String taskId, String status) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.updateTaskStatus(taskId, status);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (updatedTask) {
          state = const AsyncValue.data(null);
          // Refresh the tasks list
          _ref.invalidate(allTasksProvider);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Task statistics model
class TaskStats {
  final int totalTasks;
  final int pendingTasks;
  final int inProgressTasks;
  final int completedTasks;
  final int cancelledTasks;
  final int overdueTasks;

  const TaskStats({
    required this.totalTasks,
    required this.pendingTasks,
    required this.inProgressTasks,
    required this.completedTasks,
    required this.cancelledTasks,
    required this.overdueTasks,
  });

  double get completionRate {
    if (totalTasks == 0) return 0;
    return (completedTasks / totalTasks) * 100;
  }

  double get activeTaskRate {
    if (totalTasks == 0) return 0;
    return ((inProgressTasks + pendingTasks) / totalTasks) * 100;
  }
}
