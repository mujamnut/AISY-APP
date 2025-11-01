import 'package:sawah_app/services/supabase_service.dart';
import '../../core/utils/logger.dart';
import '../../domain/entities/task_entity.dart';
import '../models/task_model.dart';

class SeasonRepository {
  /// Start a season for a land (field)
  /// - Sets start_date/current_phase on lands
  /// - Generates phase-1 tasks (via RPC if available, otherwise fallback)
  static Future<bool> startSeason(String landId) async {
    try {
      // Try RPC first (created in SUPABASE_SEASONAL_FLOW.sql)
      try {
        await SupabaseService.client.rpc('start_season', params: {
          'p_land_id': landId,
        });
        Logger.success('Season started via RPC for land $landId');
        return true;
      } catch (e) {
        Logger.warning('RPC start_season not available, using fallback', e);
      }

      // Fallback: update lands and insert starter tasks
      await SupabaseService.client.from('lands').update({
        'start_date': DateTime.now().toIso8601String(),
        'current_phase': 'penyediaan_tanah',
        'lifecycle_status': 'active',
        'last_phase_update': DateTime.now().toIso8601String(),
      }).eq('id', landId);

      final now = DateTime.now();
      // Fetch available staff ids (role='staff') for random assignment; empty -> null assignment
      List<dynamic> staffRows = [];
      try {
        staffRows = await SupabaseService.client
            .from('users')
            .select('id')
            .eq('role', 'staff');
      } catch (_) {}

      String? pickStaff() {
        if (staffRows.isEmpty) return null;
        if (staffRows.length == 1) return (staffRows.first['id'] ?? '').toString();
        final idx = DateTime.now().microsecondsSinceEpoch % staffRows.length;
        return (staffRows[idx]['id'] ?? '').toString();
      }

      // Bulk insert tasks with explicit phase = 1 and random assigned_to
      final rows = [
        {
          'land_id': landId,
          'title': 'Bersihkan parit',
          'description': 'Pembersihan sistem saliran',
          'status': 'pending',
          'assigned_to': pickStaff(),
          'phase': 1,
          'due_date': now.add(const Duration(days: 3)).toIso8601String(),
          'created_at': now.toIso8601String(),
        },
        {
          'land_id': landId,
          'title': 'Bajak tanah',
          'description': 'Pembajakan dan perataan tanah',
          'status': 'pending',
          'assigned_to': pickStaff(),
          'phase': 1,
          'due_date': now.add(const Duration(days: 7)).toIso8601String(),
          'created_at': now.toIso8601String(),
        },
        {
          'land_id': landId,
          'title': 'Rendam benih',
          'description': 'Rendam dan rawat benih padi',
          'status': 'pending',
          'assigned_to': pickStaff(),
          'phase': 1,
          'due_date': now.add(const Duration(days: 10)).toIso8601String(),
          'created_at': now.toIso8601String(),
        },
        {
          'land_id': landId,
          'title': 'Semai benih',
          'description': 'Penyemaian benih di tapak semaian',
          'status': 'pending',
          'assigned_to': pickStaff(),
          'phase': 1,
          'due_date': now.add(const Duration(days: 14)).toIso8601String(),
          'created_at': now.toIso8601String(),
        },
      ];
      await SupabaseService.client.from('tasks').insert(rows);

      Logger.success('Season started (fallback) for land $landId');
      return true;
    } catch (e, st) {
      Logger.error('Failed to start season', e, st);
      return false;
    }
  }

  /// Get current progress (0-100)
  static Future<double> getProgress(String landId) async {
    try {
      // Try to recalc on demand (safe no-op if function missing)
      try {
        await SupabaseService.client.rpc('recalc_land_progress', params: {
          'p_land_id': landId,
        });
      } catch (e) {
        // Ignore when function not installed; fall back to reading value
      }

      final row = await SupabaseService.client
          .from('lands')
          .select('progress_percent')
          .eq('id', landId)
          .single();
      final v = row['progress_percent'];
      if (v == null) return 0.0;
      return (v is num) ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0;
    } catch (e) {
      Logger.error('Error fetching land progress', e);
      return 0.0;
    }
  }

  /// Get tasks for a land (optionally filter by phase when column exists)
  static Future<List<TaskEntity>> getTasks(String landId, {int? phase}) async {
    try {
      final resp = await (
        phase != null
            ? SupabaseService.client
                .from('tasks')
                .select('*')
                .eq('land_id', landId)
                .eq('phase', phase)
                .order('due_date', ascending: true)
            : SupabaseService.client
                .from('tasks')
                .select('*')
                .eq('land_id', landId)
                .order('due_date', ascending: true)
      );
      return (resp as List)
          .map((json) => TaskModel.fromMap(json as Map<String, dynamic>))
          .map((m) => m.toEntity())
          .toList();
    } catch (e) {
      Logger.error('Error fetching tasks for land', e);
      return const [];
    }
  }

  /// Force-advance phase via RPC (manual fallback)
  static Future<bool> advancePhase(String landId) async {
    try {
      await SupabaseService.client.rpc('auto_advance_phase', params: {
        'p_land_id': landId,
      });
      // Recalc after advancing to keep progress fresh
      try {
        await SupabaseService.client.rpc('recalc_land_progress', params: {
          'p_land_id': landId,
        });
      } catch (_) {}
      return true;
    } catch (e, st) {
      Logger.error('Failed to advance phase', e, st);
      return false;
    }
  }
}
