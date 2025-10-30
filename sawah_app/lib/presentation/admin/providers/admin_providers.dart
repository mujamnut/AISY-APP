import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/user_repository_impl.dart';
import '../../../data/repositories/land_repository_impl.dart';
import '../../../data/repositories/task_repository_impl.dart';
import '../../../domain/entities/user_entity.dart';
import '../../../domain/entities/land_entity.dart';
import '../../../domain/entities/task_entity.dart';
import '../../../domain/entities/activity_entity.dart';
import '../../../domain/repositories/user_repository.dart';
import '../../../domain/repositories/land_repository.dart';
import '../../../domain/repositories/task_repository.dart';
import '../../../data/datasources/supabase_datasource.dart';

// ============================================================================
// REPOSITORY PROVIDERS
// ============================================================================

/// User repository provider
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl();
});

/// Land repository provider
final landRepositoryProvider = Provider<LandRepository>((ref) {
  return LandRepositoryImpl();
});

/// Task repository provider
final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl();
});

// ============================================================================
// DATA PROVIDERS (Admin Dashboard)
// ============================================================================

/// All users provider
final allUsersProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.read(userRepositoryProvider);
  final result = await repository.getAllUsers();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// All lands provider
final allLandsProvider = FutureProvider<List<LandEntity>>((ref) async {
  final repository = ref.read(landRepositoryProvider);
  final result = await repository.getAllLands();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (lands) => lands,
  );
});

/// All tasks provider
final allTasksProvider = FutureProvider<List<TaskEntity>>((ref) async {
  final repository = ref.read(taskRepositoryProvider);
  final result = await repository.getAllTasks();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (tasks) => tasks,
  );
});

/// Staff users provider
final staffUsersProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.read(userRepositoryProvider);
  final result = await repository.getUsersByRole('staff');
  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// Client users provider
final clientUsersProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.read(userRepositoryProvider);
  final result = await repository.getUsersByRole('client');
  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// Admin users provider
final adminUsersProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.read(userRepositoryProvider);
  final result = await repository.getUsersByRole('admin');
  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// Active lands provider
final activeLandsProvider = FutureProvider<List<LandEntity>>((ref) async {
  final repository = ref.read(landRepositoryProvider);
  final result = await repository.getLandsByStatus('active');
  return result.fold(
    (failure) => throw Exception(failure.message),
    (lands) => lands,
  );
});

/// Pending tasks provider
final pendingTasksProvider = FutureProvider<List<TaskEntity>>((ref) async {
  final repository = ref.read(taskRepositoryProvider);
  final result = await repository.getTasksByStatus('pending');
  return result.fold(
    (failure) => throw Exception(failure.message),
    (tasks) => tasks,
  );
});

/// Overdue tasks provider
final overdueTasksProvider = FutureProvider<List<TaskEntity>>((ref) async {
  final repository = ref.read(taskRepositoryProvider);
  final result = await repository.getOverdueTasks();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (tasks) => tasks,
  );
});


/// Tasks due today provider
final tasksDueTodayProvider = FutureProvider<List<TaskEntity>>((ref) async {
  final repository = ref.read(taskRepositoryProvider);
  final result = await repository.getTasksDueToday();
  return result.fold(
    (failure) => throw Exception(failure.message),
    (tasks) => tasks,
  );
});

// ============================================================================
// DASHBOARD STATISTICS PROVIDERS
// ============================================================================

/// Dashboard stats provider
final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final usersAsync = ref.watch(allUsersProvider);
  final landsAsync = ref.watch(allLandsProvider);
  final tasksAsync = ref.watch(allTasksProvider);
  final overdueAsync = ref.watch(overdueTasksProvider);

  return usersAsync.when(
    data: (users) => landsAsync.when(
      data: (lands) => tasksAsync.when(
        data: (tasks) => overdueAsync.when(
          data: (overdue) {
            final staffCount = users.where((u) => u.isStaff).length;
            final clientCount = users.where((u) => u.isClient).length;
            final activeLands = lands.where((l) => l.isActive).length;
            final pendingTasks = tasks.where((t) => t.isPending).length;
            final completedTasks = tasks.where((t) => t.isCompleted).length;

            return DashboardStats(
              totalUsers: users.length,
              totalStaff: staffCount,
              totalClients: clientCount,
              totalLands: lands.length,
              activeLands: activeLands,
              totalTasks: tasks.length,
              pendingTasks: pendingTasks,
              completedTasks: completedTasks,
              overdueTasks: overdue.length,
            );
          },
          loading: () => throw const LoadingException(),
          error: (e, s) => throw e,
        ),
        loading: () => throw const LoadingException(),
        error: (e, s) => throw e,
      ),
      loading: () => throw const LoadingException(),
      error: (e, s) => throw e,
    ),
    loading: () => throw const LoadingException(),
    error: (e, s) => throw e,
  );
});

// ============================================================================
// MODELS
// ============================================================================

/// Dashboard statistics model
class DashboardStats {
  final int totalUsers;
  final int totalStaff;
  final int totalClients;
  final int totalLands;
  final int activeLands;
  final int totalTasks;
  final int pendingTasks;
  final int completedTasks;
  final int overdueTasks;

  const DashboardStats({
    required this.totalUsers,
    required this.totalStaff,
    required this.totalClients,
    required this.totalLands,
    required this.activeLands,
    required this.totalTasks,
    required this.pendingTasks,
    required this.completedTasks,
    required this.overdueTasks,
  });

  double get taskCompletionRate {
    if (totalTasks == 0) return 0;
    return (completedTasks / totalTasks) * 100;
  }

  double get landUtilizationRate {
    if (totalLands == 0) return 0;
    return (activeLands / totalLands) * 100;
  }

  int get inProgressTasks => totalTasks - pendingTasks - completedTasks;
}

// ============================================================================
// RECENT ACTIVITY PROVIDER
// ============================================================================

/// Recent activity provider - fetches latest activities from multiple sources
final recentActivitiesProvider = FutureProvider<List<ActivityEntity>>((ref) async {
  try {
    final activities = <ActivityEntity>[];

    // Fetch recent task updates from task_tracking
    final taskTrackingResponse = await SupabaseDatasource.client
        .from('task_tracking')
        .select('''
          id,
          status,
          timestamp,
          task_id,
          tasks!inner(title),
          staff:users!task_tracking_staff_id_fkey(name)
        ''')
        .order('timestamp', ascending: false)
        .limit(10);

    for (var record in (taskTrackingResponse as List)) {
      final status = record['status'] as String;
      final staffName = record['staff']?['name'] ?? 'Unknown';
      final taskTitle = record['tasks']?['title'] ?? 'Unknown Task';

      String description = '';
      String iconType = 'task_update';

      if (status == 'COMPLETED') {
        description = '$staffName telah selesai tugasan "$taskTitle"';
        iconType = 'task_completed';
      } else if (status == 'STARTED') {
        description = '$staffName memulakan tugasan "$taskTitle"';
        iconType = 'task_started';
      } else {
        description = '$staffName mengemas kini tugasan "$taskTitle" kepada $status';
      }

      activities.add(ActivityEntity(
        id: record['id'] as String,
        type: 'task_update',
        title: 'Kemaskini Tugasan',
        description: description,
        userName: staffName,
        relatedName: taskTitle,
        createdAt: DateTime.parse(record['timestamp'].toString()),
        iconType: iconType,
      ));
    }

    // Fetch recent user creations
    final usersResponse = await SupabaseDatasource.client
        .from('users')
        .select('id, name, role, created_at')
        .order('created_at', ascending: false)
        .limit(5);

    for (var record in (usersResponse as List)) {
      final name = record['name'] as String;
      final role = record['role'] as String;
      final roleDisplay = role == 'client' ? 'Client' : role == 'staff' ? 'Staff' : 'Admin';

      activities.add(ActivityEntity(
        id: record['id'] as String,
        type: 'user_created',
        title: 'Pengguna Baru',
        description: 'Pengguna baru: $name ($roleDisplay)',
        userName: name,
        createdAt: DateTime.parse(record['created_at'].toString()),
        iconType: 'user_created',
      ));
    }

    // Fetch recent land additions
    final landsResponse = await SupabaseDatasource.client
        .from('lands')
        .select('id, name, created_at')
        .order('created_at', ascending: false)
        .limit(5);

    for (var record in (landsResponse as List)) {
      final landName = record['name'] as String;

      activities.add(ActivityEntity(
        id: record['id'] as String,
        type: 'land_added',
        title: 'Sawah Ditambah',
        description: 'Sawah baru "$landName" ditambah ke sistem',
        relatedName: landName,
        createdAt: DateTime.parse(record['created_at'].toString()),
        iconType: 'land_added',
      ));
    }

    // Fetch recent task creations
    final tasksResponse = await SupabaseDatasource.client
        .from('tasks')
        .select('''
          id,
          title,
          created_at,
          assigned:users!tasks_assigned_to_fkey(name)
        ''')
        .order('created_at', ascending: false)
        .limit(5);

    for (var record in (tasksResponse as List)) {
      final taskTitle = record['title'] as String;
      final assignedTo = record['assigned']?['name'] ?? 'Tiada';

      activities.add(ActivityEntity(
        id: record['id'] as String,
        type: 'task_created',
        title: 'Tugasan Baru',
        description: 'Tugasan "$taskTitle" diberikan kepada $assignedTo',
        relatedName: taskTitle,
        userName: assignedTo,
        createdAt: DateTime.parse(record['created_at'].toString()),
        iconType: 'task_created',
      ));
    }

    // Sort all activities by date and take top 10
    activities.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return activities.take(10).toList();
  } catch (e) {
    return [];
  }
});

// ============================================================================
// TODAY'S INSIGHTS PROVIDER
// ============================================================================

/// Today's insights provider
final todayInsightsProvider = FutureProvider<TodayInsights>((ref) async {
  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day);

  try {
    // Tasks completed today
    final completedTodayResponse = await SupabaseDatasource.client
        .from('task_tracking')
        .select('id')
        .eq('status', 'COMPLETED')
        .gte('timestamp', startOfDay.toIso8601String())
        .count();

    // Users created today
    final usersCreatedResponse = await SupabaseDatasource.client
        .from('users')
        .select('id')
        .gte('created_at', startOfDay.toIso8601String())
        .count();

    // Tasks due today
    final tasksDueResponse = await SupabaseDatasource.client
        .from('tasks')
        .select('id')
        .eq('due_date', now.toIso8601String().split('T')[0])
        .count();

    return TodayInsights(
      tasksCompletedToday: completedTodayResponse.count,
      usersCreatedToday: usersCreatedResponse.count,
      tasksDueToday: tasksDueResponse.count,
    );
  } catch (e) {
    return const TodayInsights(
      tasksCompletedToday: 0,
      usersCreatedToday: 0,
      tasksDueToday: 0,
    );
  }
});

/// Loading exception
class LoadingException implements Exception {
  const LoadingException();
}

// ============================================================================
// INSIGHTS MODEL
// ============================================================================

/// Today's insights model
class TodayInsights {
  final int tasksCompletedToday;
  final int usersCreatedToday;
  final int tasksDueToday;

  const TodayInsights({
    required this.tasksCompletedToday,
    required this.usersCreatedToday,
    required this.tasksDueToday,
  });
}
