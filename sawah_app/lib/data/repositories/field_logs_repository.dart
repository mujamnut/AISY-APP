import 'package:sawah_app/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils/logger.dart';

/// Repository for field logs (ringkas)
/// Table expected: public.field_logs (id uuid default gen_random_uuid())
/// Columns: land_id uuid, staff_user_id uuid, date date, observation text, issue_type text, photo_url text, created_at timestamptz
class FieldLogsRepository {
  static const String _table = 'field_logs';

  static Future<bool> addLog({
    required String landId,
    required String staffUserId,
    required String observation,
    String? issueType,
    String? photoUrl,
    DateTime? date,
  }) async {
    try {
      await SupabaseService.client.from(_table).insert({
        'land_id': landId,
        'staff_user_id': staffUserId,
        'date': (date ?? DateTime.now()).toIso8601String(),
        'observation': observation,
        'issue_type': issueType,
        'photo_url': photoUrl,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e, st) {
      Logger.error('Failed to add field log', e, st);
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> listLogs(String landId, {int limit = 20}) async {
    try {
      final rows = await SupabaseService.client
          .from(_table)
          .select('*')
          .eq('land_id', landId)
          .order('date', ascending: false)
          .limit(limit);
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      Logger.error('Failed to list field logs', e);
      return const [];
    }
  }

  /// Upload photo to Supabase Storage and return public URL
  static Future<String?> uploadPhoto(XFile xfile, String userId) async {
    try {
      final bytes = await xfile.readAsBytes();
      final filename = '${DateTime.now().millisecondsSinceEpoch}_${xfile.name}';
      final path = 'field-logs/$userId/$filename';
      await SupabaseService.client.storage
          .from('field-logs')
          .uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true));
      final publicUrl = SupabaseService.client.storage.from('field-logs').getPublicUrl(path);
      return publicUrl;
    } catch (e, st) {
      Logger.error('Failed to upload photo', e, st);
      return null;
    }
  }
}
