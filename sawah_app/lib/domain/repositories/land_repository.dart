import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/land_entity.dart';

/// Land (Sawah) repository interface (domain layer)
/// Defines contract for land data operations
abstract class LandRepository {
  /// Get all lands
  Future<Either<Failure, List<LandEntity>>> getAllLands();

  /// Get land by ID
  Future<Either<Failure, LandEntity>> getLandById(String id);

  /// Get lands by user ID (owner)
  Future<Either<Failure, List<LandEntity>>> getLandsByUserId(String userId);

  /// Get lands by staff ID (assigned)
  Future<Either<Failure, List<LandEntity>>> getLandsByStaffId(String staffId);

  /// Create new land
  Future<Either<Failure, LandEntity>> createLand(LandEntity land);

  /// Update existing land
  Future<Either<Failure, LandEntity>> updateLand(LandEntity land);

  /// Delete land
  Future<Either<Failure, void>> deleteLand(String id);

  /// Get lands by status
  Future<Either<Failure, List<LandEntity>>> getLandsByStatus(String status);

  /// Search lands by name or location
  Future<Either<Failure, List<LandEntity>>> searchLands(String query);

  /// Assign staff to land
  Future<Either<Failure, LandEntity>> assignStaffToLand(
    String landId,
    String staffId,
  );
}
