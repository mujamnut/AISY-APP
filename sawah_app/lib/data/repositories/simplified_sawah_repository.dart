import '../../core/models/simplified_sawah_model.dart';
import '../../services/supabase_service.dart';
import '../../core/utils/logger.dart';

/// Simplified Sawah Repository
///
/// Clean implementation using SimplifiedSawah model
/// Direct database operations without complexity
class SimplifiedSawahRepository {
  static const String _tableName = 'lands';

  /// Get all sawah/fields
  static Future<List<SimplifiedSawah>> getAll() async {
    try {
      final response = await SupabaseService.client
          .from(_tableName)
          .select('*')
          .order('created_at', ascending: false);

      final List<SimplifiedSawah> sawahList = [];
      for (final row in response) {
        if (row is Map<String, dynamic>) {
          final sawah = SimplifiedSawah.fromMap(row);
          sawahList.add(sawah);
        }
      }

      Logger.info('Retrieved ${sawahList.length} sawah records');
      return sawahList;
    } catch (e) {
      Logger.error('Error fetching sawah list: $e');
      throw Exception('Failed to fetch sawah: $e');
    }
  }

  /// Get sawah by ID
  static Future<SimplifiedSawah?> getById(String id) async {
    try {
      final response = await SupabaseService.client
          .from(_tableName)
          .select('*')
          .eq('id', id)
          .single();

      if (response is Map<String, dynamic>) {
        final sawah = SimplifiedSawah.fromMap(response);
        Logger.info('Retrieved sawah: ${sawah.name}');
        return sawah;
      }

      return null;
    } catch (e) {
      Logger.error('Error fetching sawah by ID: $e');
      return null;
    }
  }

  /// Get sawah by owner
  static Future<List<SimplifiedSawah>> getByOwner(String ownerId) async {
    try {
      final response = await SupabaseService.client
          .from(_tableName)
          .select('*')
          .eq('owner_id', ownerId)
          .order('created_at', ascending: false);

      final List<SimplifiedSawah> sawahList = [];
      for (final row in response) {
        if (row is Map<String, dynamic>) {
          final sawah = SimplifiedSawah.fromMap(row);
          sawahList.add(sawah);
        }
      }

      Logger.info('Retrieved ${sawahList.length} sawah for owner: $ownerId');
      return sawahList;
    } catch (e) {
      Logger.error('Error fetching sawah by owner: $e');
      throw Exception('Failed to fetch sawah by owner: $e');
    }
  }

  /// Get sawah assigned to staff
  static Future<List<SimplifiedSawah>> getByStaff(String staffId) async {
    try {
      final response = await SupabaseService.client
          .from(_tableName)
          .select('*')
          .eq('assigned_staff_id', staffId)
          .order('created_at', ascending: false);

      final List<SimplifiedSawah> sawahList = [];
      for (final row in response) {
        if (row is Map<String, dynamic>) {
          final sawah = SimplifiedSawah.fromMap(row);
          sawahList.add(sawah);
        }
      }

      Logger.info('Retrieved ${sawahList.length} sawah for staff: $staffId');
      return sawahList;
    } catch (e) {
      Logger.error('Error fetching sawah by staff: $e');
      throw Exception('Failed to fetch sawah by staff: $e');
    }
  }

  /// Create new sawah
  static Future<SimplifiedSawah> create(SimplifiedSawah sawah) async {
    try {
      final sawahData = sawah.toMap();
      sawahData.remove('id'); // Remove ID for auto-generation
      sawahData['created_at'] = DateTime.now().toIso8601String();

      final response = await SupabaseService.client
          .from(_tableName)
          .insert(sawahData)
          .select()
          .single();

      if (response is Map<String, dynamic>) {
        final createdSawah = SimplifiedSawah.fromMap(response);
        Logger.info('Created sawah: ${createdSawah.name}');
        return createdSawah;
      }

      throw Exception('Failed to create sawah: Invalid response');
    } catch (e) {
      Logger.error('Error creating sawah: $e');
      throw Exception('Failed to create sawah: $e');
    }
  }

  /// Update existing sawah
  static Future<SimplifiedSawah> update(SimplifiedSawah sawah) async {
    try {
      final sawahData = sawah.toMap();
      sawahData.remove('created_at'); // Don't update creation time

      final response = await SupabaseService.client
          .from(_tableName)
          .update(sawahData)
          .eq('id', sawah.id)
          .select()
          .single();

      if (response is Map<String, dynamic>) {
        final updatedSawah = SimplifiedSawah.fromMap(response);
        Logger.info('Updated sawah: ${updatedSawah.name}');
        return updatedSawah;
      }

      throw Exception('Failed to update sawah: Invalid response');
    } catch (e) {
      Logger.error('Error updating sawah: $e');
      throw Exception('Failed to update sawah: $e');
    }
  }

  /// Delete sawah
  static Future<bool> delete(String id) async {
    try {
      // Check if sawah has associated tasks
      final tasksResult = await SupabaseService.client
          .from('tasks')
          .select('id')
          .eq('land_id', id)
          .limit(1);

      if (tasksResult.isNotEmpty) {
        Logger.warning('Cannot delete sawah $id: has associated tasks');
        return false;
      }

      await SupabaseService.client
          .from(_tableName)
          .delete()
          .eq('id', id);

      Logger.info('Deleted sawah: $id');
      return true;
    } catch (e) {
      Logger.error('Error deleting sawah: $e');
      return false;
    }
  }

  /// Search sawah with filters
  static Future<List<SimplifiedSawah>> search({
    String? query,
    String? cropType,
    String? lifecycleStatus,
    String? ownerId,
    String? staffId,
    double? minArea,
    double? maxArea,
    int? limit = 50,
  }) async {
    try {
      var queryBuilder = SupabaseService.client.from(_tableName).select('*');

      // Apply filters
      if (ownerId != null) queryBuilder = queryBuilder.eq('owner_id', ownerId);
      if (staffId != null) queryBuilder = queryBuilder.eq('assigned_staff_id', staffId);
      if (cropType != null) queryBuilder = queryBuilder.eq('crop_type', cropType);
      if (lifecycleStatus != null) {
        queryBuilder = queryBuilder.eq('lifecycle_status', lifecycleStatus);
      }

      // Area range filters
      if (minArea != null) queryBuilder = queryBuilder.gte('area_hectares', minArea);
      if (maxArea != null) queryBuilder = queryBuilder.lte('area_hectares', maxArea);

      // Text search
      if (query != null && query.isNotEmpty) {
        queryBuilder = queryBuilder.or('name.ilike.%$query%,location_json.ilike.%$query%');
      }

      // Apply order and limit
      var finalQuery = queryBuilder.order('created_at', ascending: false);
      if (limit != null) finalQuery = finalQuery.limit(limit);

      final List<dynamic> rows = await finalQuery;

      final List<SimplifiedSawah> results = [];
      for (final row in rows) {
        if (row is Map<String, dynamic>) {
          final sawah = SimplifiedSawah.fromMap(row);
          results.add(sawah);
        }
      }

      Logger.info('Search returned ${results.length} results');
      return results;
    } catch (e) {
      Logger.error('Error searching sawah: $e');
      throw Exception('Failed to search sawah: $e');
    }
  }

  /// Assign staff to sawah
  static Future<bool> assignStaff(String sawahId, String staffId, {String? staffName}) async {
    try {
      final updateData = {
        'assigned_staff_id': staffId,
        'assigned_staff_name': staffName,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await SupabaseService.client
          .from(_tableName)
          .update(updateData)
          .eq('id', sawahId);

      Logger.info('Assigned staff $staffId to sawah $sawahId');
      return true;
    } catch (e) {
      Logger.error('Error assigning staff to sawah: $e');
      return false;
    }
  }

  /// Update sawah lifecycle progress
  static Future<bool> updateProgress(
    String sawahId, {
    String? currentPhase,
    double? progressPercent,
    DateTime? lastPhaseUpdate,
    DateTime? estimatedHarvestDate,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (currentPhase != null) updateData['current_phase'] = currentPhase;
      if (progressPercent != null) updateData['progress_percent'] = progressPercent;
      if (lastPhaseUpdate != null) {
        updateData['last_phase_update'] = lastPhaseUpdate.toIso8601String();
      }
      if (estimatedHarvestDate != null) {
        updateData['estimated_harvest_date'] = estimatedHarvestDate.toIso8601String();
      }

      await SupabaseService.client
          .from(_tableName)
          .update(updateData)
          .eq('id', sawahId);

      Logger.info('Updated progress for sawah $sawahId: ${progressPercent ?? currentPhase}');
      return true;
    } catch (e) {
      Logger.error('Error updating sawah progress: $e');
      return false;
    }
  }

  /// Get statistics
  static Future<Map<String, dynamic>> getStatistics() async {
    try {
      final result = await SupabaseService.client.rpc('get_sawah_statistics');
      Logger.info('Retrieved sawah statistics');
      return result ?? {};
    } catch (e) {
      Logger.error('Error fetching statistics: $e');
      return {};
    }
  }
}