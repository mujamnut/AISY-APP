import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/user_entity.dart';

/// User repository interface (domain layer)
/// Defines contract for user data operations
abstract class UserRepository {
  /// Get all users
  Future<Either<Failure, List<UserEntity>>> getAllUsers();

  /// Get user by ID
  Future<Either<Failure, UserEntity>> getUserById(String id);

  /// Get user by auth user ID
  Future<Either<Failure, UserEntity>> getUserByAuthId(String authId);

  /// Create new user
  Future<Either<Failure, UserEntity>> createUser(UserEntity user);

  /// Update existing user
  Future<Either<Failure, UserEntity>> updateUser(UserEntity user);

  /// Delete user
  Future<Either<Failure, void>> deleteUser(String id);

  /// Get users by role
  Future<Either<Failure, List<UserEntity>>> getUsersByRole(String role);

  /// Search users by name or email
  Future<Either<Failure, List<UserEntity>>> searchUsers(String query);
}
