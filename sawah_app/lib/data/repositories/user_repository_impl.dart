import 'package:dartz/dartz.dart';
import '../../core/errors/exceptions.dart' as app_exceptions;
import '../../core/errors/failures.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import '../datasources/supabase_datasource.dart';
import '../models/user_model.dart';

/// User repository implementation (data layer)
/// Implements UserRepository interface using Supabase
class UserRepositoryImpl implements UserRepository {
  @override
  Future<Either<Failure, List<UserEntity>>> getAllUsers() async {
    try {
      Logger.info('Fetching all users');

      // Use RPC to join users with role-specific tables for complete data
      final response = await SupabaseDatasource.client.rpc('get_users_with_role_details');

      final users = (response as List)
          .map((json) => UserModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      Logger.success('Fetched ${users.length} users');
      return Right(users);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error fetching users', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error fetching users', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getUserById(String id) async {
    try {
      Logger.info('Fetching user by ID: $id');

      final response = await SupabaseDatasource.client
          .from('users')
          .select()
          .eq('id', id)
          .single();

      final user = UserModel.fromMap(response).toEntity();

      Logger.success('Fetched user: ${user.name}');
      return Right(user);
    } on app_exceptions.NotFoundException catch (e) {
      Logger.warning('User not found: $id');
      return Left(NotFoundFailure(message: e.message));
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error fetching user', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error fetching user', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getUserByAuthId(String authId) async {
    try {
      Logger.info('Fetching user by auth ID: $authId');

      final response = await SupabaseDatasource.client
          .from('users')
          .select()
          .eq('user_id', authId)
          .maybeSingle();

      if (response == null) {
        return Left(NotFoundFailure(message: 'User not found'));
      }

      final user = UserModel.fromMap(response).toEntity();

      Logger.success('Fetched user: ${user.name}');
      return Right(user);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error fetching user by auth ID', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error fetching user by auth ID', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> createUser(UserEntity user) async {
    try {
      Logger.info('Creating user: ${user.email}');

      final model = UserModel.fromEntity(user);

      // Start transaction to create user in both tables
      final response = await SupabaseDatasource.client
          .from('users')
          .insert(model.toMap(isInsert: true))
          .select()
          .single();

      final createdUser = UserModel.fromMap(response).toEntity();

      // Also create entry in role-specific table
      await _createRoleSpecificEntry(createdUser);

      Logger.success('Created user: ${createdUser.name}');
      return Right(createdUser);
    } on app_exceptions.ValidationException catch (e) {
      Logger.warning('Validation error creating user', e);
      return Left(ValidationFailure(message: e.message));
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error creating user', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error creating user', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  /// Create entry in role-specific table based on user role
  Future<void> _createRoleSpecificEntry(UserEntity user) async {
    try {
      Map<String, dynamic> roleData = {
        'id': user.id,
        'full_name': user.name,
        'phone': user.phone,
      };

      switch (user.role.toLowerCase()) {
        case 'admin':
          roleData['designation'] = 'Administrator'; // Default designation
          roleData['access_level'] = 1; // Default access level
          await SupabaseDatasource.client.from('admins').insert(roleData);
          break;
        case 'staff':
          roleData['position'] = 'Field Staff'; // Default position
          await SupabaseDatasource.client.from('staffs').insert(roleData);
          break;
        case 'client':
          roleData['address'] = null; // Optional address
          roleData['bank_name'] = null;
          roleData['bank_account_no'] = null;
          roleData['sawah_id'] = null;
          await SupabaseDatasource.client.from('clients').insert(roleData);
          break;
      }

      Logger.info('Created ${user.role} entry for user: ${user.name}');
    } catch (e) {
      Logger.warning('Failed to create role-specific entry for ${user.name}: $e');
      // Don't fail the entire operation if role-specific entry fails
    }
  }

  /// Update entry in role-specific table based on user role
  Future<void> _updateRoleSpecificEntry(UserEntity user) async {
    try {
      Map<String, dynamic> roleData = {
        'full_name': user.name,
        'phone': user.phone,
      };

      switch (user.role.toLowerCase()) {
        case 'admin':
          await SupabaseDatasource.client
              .from('admins')
              .update(roleData)
              .eq('id', user.id);
          break;
        case 'staff':
          roleData['position'] = 'Field Staff'; // Default position
          await SupabaseDatasource.client
              .from('staffs')
              .update(roleData)
              .eq('id', user.id);
          break;
        case 'client':
          await SupabaseDatasource.client
              .from('clients')
              .update(roleData)
              .eq('id', user.id);
          break;
      }

      Logger.info('Updated ${user.role} entry for user: ${user.name}');
    } catch (e) {
      Logger.warning('Failed to update role-specific entry for ${user.name}: $e');
      // Don't fail the entire operation if role-specific entry fails
    }
  }

  /// Delete entry from role-specific table based on user role
  Future<void> _deleteRoleSpecificEntry(String userId, String role) async {
    try {
      switch (role.toLowerCase()) {
        case 'admin':
          await SupabaseDatasource.client.from('admins').delete().eq('id', userId);
          break;
        case 'staff':
          await SupabaseDatasource.client.from('staffs').delete().eq('id', userId);
          break;
        case 'client':
          await SupabaseDatasource.client.from('clients').delete().eq('id', userId);
          break;
      }

      Logger.info('Deleted ${role} entry for user: $userId');
    } catch (e) {
      Logger.warning('Failed to delete role-specific entry for $userId: $e');
      // Don't fail the entire operation if role-specific entry fails
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateUser(UserEntity user) async {
    try {
      Logger.info('Updating user: ${user.id}');

      final model = UserModel.fromEntity(user);
      final response = await SupabaseDatasource.client
          .from('users')
          .update(model.toMap())
          .eq('id', user.id)
          .select()
          .single();

      final updatedUser = UserModel.fromMap(response).toEntity();

      // Also update role-specific table
      await _updateRoleSpecificEntry(updatedUser);

      Logger.success('Updated user: ${updatedUser.name}');
      return Right(updatedUser);
    } on app_exceptions.NotFoundException catch (e) {
      Logger.warning('User not found for update: ${user.id}');
      return Left(NotFoundFailure(message: e.message));
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error updating user', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error updating user', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteUser(String id) async {
    try {
      Logger.info('Deleting user: $id');

      // First, get user role to delete from correct role-specific table
      final userResponse = await SupabaseDatasource.client
          .from('users')
          .select('role')
          .eq('id', id)
          .single();

      final userRole = userResponse['role'] as String;

      // Delete from role-specific table first
      await _deleteRoleSpecificEntry(id, userRole);

      // Then delete from main users table
      await SupabaseDatasource.client.from('users').delete().eq('id', id);

      Logger.success('Deleted user: $id');
      return const Right(null);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error deleting user', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error deleting user', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<UserEntity>>> getUsersByRole(String role) async {
    try {
      Logger.info('Fetching users by role: $role');

      final response = await SupabaseDatasource.client
          .from('users')
          .select()
          .eq('role', role)
          .order('name', ascending: true);

      final users = (response as List)
          .map((json) => UserModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      Logger.success('Fetched ${users.length} users with role: $role');
      return Right(users);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error fetching users by role', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error fetching users by role', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<UserEntity>>> searchUsers(String query) async {
    try {
      Logger.info('Searching users with query: $query');

      final response = await SupabaseDatasource.client
          .from('users')
          .select()
          .or('name.ilike.%$query%,email.ilike.%$query%')
          .order('name', ascending: true);

      final users = (response as List)
          .map((json) => UserModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      Logger.success('Found ${users.length} users matching: $query');
      return Right(users);
    } on app_exceptions.ServerException catch (e) {
      Logger.error('Server error searching users', e);
      return Left(ServerFailure(message: e.message));
    } catch (e, stackTrace) {
      Logger.error('Unknown error searching users', e, stackTrace);
      return Left(UnknownFailure(message: e.toString()));
    }
  }
}
