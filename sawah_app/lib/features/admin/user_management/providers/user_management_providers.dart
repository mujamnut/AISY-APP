import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sawah_app/domain/entities/user_entity.dart';
import 'package:sawah_app/domain/entities/land_entity.dart';
import 'package:sawah_app/domain/repositories/user_repository.dart';
import 'package:sawah_app/domain/repositories/land_repository.dart';
import 'package:sawah_app/data/repositories/user_repository_impl.dart';
import 'package:sawah_app/data/repositories/land_repository_impl.dart';

// ============================================================================
// REPOSITORY PROVIDERS
// ============================================================================

final userManagementRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl();
});

final landManagementRepositoryProvider = Provider<LandRepository>((ref) {
  return LandRepositoryImpl();
});

// ============================================================================
// STATE PROVIDERS
// ============================================================================

/// Search query state
final userSearchQueryProvider = StateProvider<String>((ref) => '');

/// Selected role filter
final userRoleFilterProvider = StateProvider<String>((ref) => 'All Roles');

// ============================================================================
// DATA PROVIDERS
// ============================================================================

/// All users provider with auto-refresh
final allUsersListProvider = FutureProvider<List<UserEntity>>((ref) async {
  final repository = ref.read(userManagementRepositoryProvider);
  final result = await repository.getAllUsers();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// Filtered users based on search and role
final filteredUsersProvider = Provider<AsyncValue<List<UserEntity>>>((ref) {
  final usersAsync = ref.watch(allUsersListProvider);
  final searchQuery = ref.watch(userSearchQueryProvider).toLowerCase();
  final roleFilter = ref.watch(userRoleFilterProvider);

  return usersAsync.whenData((users) {
    return users.where((user) {
      // Search filter
      final matchesSearch = searchQuery.isEmpty ||
          user.name.toLowerCase().contains(searchQuery) ||
          user.email.toLowerCase().contains(searchQuery) ||
          user.id.contains(searchQuery);

      // Role filter
      final matchesRole = roleFilter == 'All Roles' ||
          user.role.toLowerCase() == roleFilter.toLowerCase().replaceAll('s', ''); // "Admins" → "admin"

      return matchesSearch && matchesRole;
    }).toList();
  });
});

/// Lands by user ID - Maps public user ID to auth user ID for correct land queries
final userLandsProvider = FutureProvider.family<List<LandEntity>, String>((ref, userId) async {
  final userRepository = ref.read(userManagementRepositoryProvider);
  final landRepository = ref.read(landManagementRepositoryProvider);

  // Step 1: Get the user entity to find the auth user ID
  final userResult = await userRepository.getUserById(userId);

  return userResult.fold(
    (failure) => [],
    (user) async {
      // Step 2: Use the auth user ID for land queries
      if (user.userId == null) {
        return [];
      }

      final landResult = await landRepository.getLandsByUserId(user.userId!);

      return landResult.fold(
        (failure) => [],
        (lands) => lands,
      );
    },
  );
});


/// User by ID
final userByIdProvider = FutureProvider.family<UserEntity, String>((ref, userId) async {
  final repository = ref.read(userManagementRepositoryProvider);
  final result = await repository.getUserById(userId);

  return result.fold(
    (failure) => throw Exception(failure.message),
    (user) => user,
  );
});

// ============================================================================
// STATISTICS PROVIDERS
// ============================================================================

/// User statistics
final userStatsProvider = Provider<UserStats>((ref) {
  final usersAsync = ref.watch(allUsersListProvider);

  return usersAsync.when(
    data: (users) {
      final adminCount = users.where((u) => u.isAdmin).length;
      final staffCount = users.where((u) => u.isStaff).length;
      final clientCount = users.where((u) => u.isClient).length;

      return UserStats(
        totalUsers: users.length,
        adminCount: adminCount,
        staffCount: staffCount,
        clientCount: clientCount,
      );
    },
    loading: () => const UserStats(
      totalUsers: 0,
      adminCount: 0,
      staffCount: 0,
      clientCount: 0,
    ),
    error: (_, __) => const UserStats(
      totalUsers: 0,
      adminCount: 0,
      staffCount: 0,
      clientCount: 0,
    ),
  );
});

// ============================================================================
// MODELS
// ============================================================================

/// User management operations provider
final userManagementProvider = StateNotifierProvider<UserManagementNotifier, AsyncValue<void>>((ref) {
  return UserManagementNotifier(ref.read(userManagementRepositoryProvider));
});

/// User management state notifier
class UserManagementNotifier extends StateNotifier<AsyncValue<void>> {
  final UserRepository _repository;

  UserManagementNotifier(this._repository) : super(const AsyncValue.data(null));

  /// Update user
  Future<bool> updateUser(UserEntity user) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.updateUser(user);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (updatedUser) {
          state = const AsyncValue.data(null);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }

  /// Delete user
  Future<bool> deleteUser(String userId) async {
    state = const AsyncValue.loading();

    try {
      final result = await _repository.deleteUser(userId);

      return result.fold(
        (failure) {
          state = AsyncValue.error(failure.message, StackTrace.current);
          return false;
        },
        (_) {
          state = const AsyncValue.data(null);
          return true;
        },
      );
    } catch (e, stackTrace) {
      state = AsyncValue.error(e.toString(), stackTrace);
      return false;
    }
  }
}

/// User statistics model
class UserStats {
  final int totalUsers;
  final int adminCount;
  final int staffCount;
  final int clientCount;

  const UserStats({
    required this.totalUsers,
    required this.adminCount,
    required this.staffCount,
    required this.clientCount,
  });
}
