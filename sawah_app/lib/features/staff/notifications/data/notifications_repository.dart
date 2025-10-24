import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../services/supabase_service.dart';
import '../models/notification_item.dart';

class NotificationsRepository {
  static const String table = 'notifications';

  static Future<List<NotificationItem>> fetchForCurrentUser({int limit = 100}) async {
    final user = SupabaseService.currentUser;
    if (user == null) return [];
    final SupabaseClient client = SupabaseService.client;

    try {
      final List<dynamic> rows = await client
          .from(table)
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(limit);

      return rows
          .whereType<Map<String, dynamic>>()
          .map((m) => NotificationItem.fromMap(m))
          .toList();
    } on PostgrestException catch (e) {
      // If table doesn't exist or permission denied, return empty list gracefully
      print('Notifications fetch error: ${e.message}');
      return [];
    } catch (e) {
      print('Notifications fetch error: $e');
      return [];
    }
  }

  static Future<void> markAllReadForCurrentUser() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    final SupabaseClient client = SupabaseService.client;
    try {
      await client
          .from(table)
          .update({'read': true})
          .eq('user_id', user.id)
          .or('read.is.null,read.eq.false');
    } catch (e) {
      // non-blocking
      print('Notifications markAllRead warning: $e');
    }
  }
}
