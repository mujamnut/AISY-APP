import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import '../../core/errors/failures.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/land_entity.dart';
import '../../domain/repositories/land_repository.dart';
import '../datasources/supabase_datasource.dart';
import '../models/land_model.dart';

/// Land repository implementation (data layer)
class LandRepositoryImpl implements LandRepository {
  @override
  Future<Either<Failure, List<LandEntity>>> getAllLands() async {
    try {
      // Use RPC to get location as WKT polygon text
      final response = await SupabaseDatasource.client
          .rpc('get_lands_with_polygon')
          .order('created_at', ascending: false);

      final lands = (response as List)
          .map((json) => LandModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(lands);
    } catch (e) {
      Logger.error('Error fetching lands', e);
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, LandEntity>> getLandById(String id) async {
    try {
      final response = await SupabaseDatasource.client
          .rpc('get_land_by_id_with_polygon', params: {'p_land_id': id})
          .single();

      return Right(LandModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(NotFoundFailure(message: 'Land not found'));
    }
  }

  @override
  Future<Either<Failure, List<LandEntity>>> getLandsByUserId(String userId) async {
    try {
      print('=== REPOSITORY DEBUG START ===');
      print('REPO: Searching for userId: $userId');
      print('REPO: userId type: ${userId.runtimeType}');

      final response = await SupabaseDatasource.client
          .rpc('get_all_lands')
          .order('created_at', ascending: false);

      print('REPO: RPC response type: ${response.runtimeType}');
      print('REPO: Total lands from RPC: ${response is List ? (response as List).length : "Not a list"}');

      // Filter by owner_id in the app
      final allLands = (response as List)
          .map((json) => LandModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      print('REPO: Total lands after mapping: ${allLands.length}');

      if (allLands.isNotEmpty) {
        print('REPO: First few lands:');
        for (int i = 0; i < allLands.length && i < 3; i++) {
          final land = allLands[i];
          print('  Land $i:');
          print('    - ID: ${land.id}');
          print('    - Name: ${land.name}');
          print('    - userId: ${land.userId}');
          print('    - userId type: ${land.userId.runtimeType}');
          print('    - Match: ${land.userId == userId}');
          print('    - Case insensitive: ${land.userId.toLowerCase() == userId.toLowerCase()}');
        }
      }

      final lands = allLands.where((land) {
        final matches = land.userId == userId;
        print('REPO: Checking land ${land.name}: ${land.userId} == $userId = $matches');
        return matches;
      }).toList();

      print('REPO: Filtered lands count: ${lands.length}');
      print('=== REPOSITORY DEBUG END ===');

      return Right(lands);
    } catch (e) {
      print('REPO: ERROR: $e');
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<LandEntity>>> getLandsByStaffId(String staffId) async {
    try {
      final response = await SupabaseDatasource.client
          .from('lands')
          .select()
          .eq('assigned_staff_id', staffId)
          .order('created_at', ascending: false);

      final lands = (response as List)
          .map((json) => LandModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(lands);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, LandEntity>> createLand(LandEntity land) async {
    try {
      final model = LandModel.fromEntity(land);
      final dataMap = model.toMap();

      debugPrint('=== AREA DEBUG - REPOSITORY ===');
      debugPrint('Entity areaHectares: ${land.areaHectares.toStringAsFixed(4)} hectares');
      debugPrint('Model areaHectares: ${model.areaHectares.toStringAsFixed(4)} hectares');
      debugPrint('DataMap area_hectares: ${dataMap['area_hectares']}');

      // Handle PostGIS geometry with ST_GeomFromText
      final locationWKT = dataMap['location'] as String?;

      // Location is required (NOT NULL constraint)
      if (locationWKT == null) {
        return Left(ValidationFailure(
          message: 'Location is required. Please select a location on the map.',
        ));
      }

      // Use RPC function to insert with geometry and area
      try {
        final response = await SupabaseDatasource.client.rpc(
          'insert_land_with_location',
          params: {
            'p_name': dataMap['name'],
            'p_owner_id': dataMap['owner_id'],
            'p_location_wkt': locationWKT,
            'p_lease_start': dataMap['lease_start'],
            'p_lease_end': dataMap['lease_end'],
            'p_area_hectares': dataMap['area_hectares'],
            'p_latitude': dataMap['latitude'],
            'p_longitude': dataMap['longitude'],
            'p_location_json': dataMap['polygon'],
          },
        );

        final landId = response as String;

        // Fetch the created land with area calculation
        try {
          final fetchResponse = await SupabaseDatasource.client
              .rpc('get_land_by_id_with_polygon', params: {'p_land_id': landId})
              .single();
          return Right(LandModel.fromMap(fetchResponse).toEntity());
        } catch (e) {
          // Fallback: RPC might not work, try direct fetch
          final directResponse = await SupabaseDatasource.client
              .from('lands')
              .select()
              .eq('id', landId)
              .single();
          return Right(LandModel.fromMap(directResponse).toEntity());
        }
      } catch (rpcError) {
        Logger.error('Error calling insert_land_with_location RPC', rpcError);
        return Left(ServerFailure(
          message: 'Failed to create land. Please ensure Supabase migration is run.',
        ));
      }
    } catch (e) {
      Logger.error('Error creating land', e);
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, LandEntity>> updateLand(LandEntity land) async {
    try {
      final model = LandModel.fromEntity(land);
      final response = await SupabaseDatasource.client
          .from('lands')
          .update(model.toMap())
          .eq('id', land.id)
          .select()
          .single();

      return Right(LandModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteLand(String id) async {
    try {
      await SupabaseDatasource.client.from('lands').delete().eq('id', id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<LandEntity>>> getLandsByStatus(String status) async {
    try {
      final response = await SupabaseDatasource.client
          .from('lands')
          .select()
          .eq('status', status)
          .order('created_at', ascending: false);

      final lands = (response as List)
          .map((json) => LandModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      return Right(lands);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<LandEntity>>> searchLands(String query) async {
    try {
      final response = await SupabaseDatasource.client
          .rpc('get_all_lands')
          .order('name', ascending: true);

      // Filter by search query in the app
      final allLands = (response as List)
          .map((json) => LandModel.fromMap(json as Map<String, dynamic>))
          .map((model) => model.toEntity())
          .toList();

      final lands = allLands.where((land) {
        final lowerQuery = query.toLowerCase();
        return land.name.toLowerCase().contains(lowerQuery) ||
               land.location.toLowerCase().contains(lowerQuery);
      }).toList();

      return Right(lands);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, LandEntity>> assignStaffToLand(String landId, String staffId) async {
    try {
      final response = await SupabaseDatasource.client
          .from('lands')
          .update({'assigned_staff_id': staffId})
          .eq('id', landId)
          .select()
          .single();

      return Right(LandModel.fromMap(response).toEntity());
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
