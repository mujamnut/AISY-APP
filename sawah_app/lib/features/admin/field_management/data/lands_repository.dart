import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../services/supabase_service.dart';
import '../../../../models/sawah.dart';

class LandsRepository {
  static const String tableName = 'lands';

  static Future<List<Sawah>> fetchAll() async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final List<dynamic> rows = await client.from(tableName).select();
      final List<Sawah> results = <Sawah>[];
      for (final dynamic raw in rows) {
        if (raw is Map<String, dynamic>) {
          final Sawah? mapped = _mapRowToSawah(raw);
          if (mapped != null) results.add(mapped);
        }
      }
      return results;
    } catch (e) {
      // ignore: avoid_print
      print('LandsRepository.fetchAll error: $e');
      return <Sawah>[];
    }
  }

  static Future<List<Sawah>> fetchByOwner(String ownerId) async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final List<dynamic> rows = await client
          .from(tableName)
          .select()
          .eq('owner_id', ownerId)
          .order('created_at', ascending: false);
      final List<Sawah> results = <Sawah>[];
      for (final dynamic raw in rows) {
        if (raw is Map<String, dynamic>) {
          final Sawah? mapped = _mapRowToSawah(raw);
          if (mapped != null) results.add(mapped);
        }
      }
      return results;
    } catch (e) {
      // ignore: avoid_print
      print('LandsRepository.fetchByOwner error: $e');
      return <Sawah>[];
    }
  }

  static Future<Sawah?> fetchById(String id) async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final Map<String, dynamic>? row = await client
          .from(tableName)
          .select()
          .eq('id', id)
          .maybeSingle();
      return _mapRowToSawah(row);
    } catch (e) {
      // ignore: avoid_print
      print('LandsRepository.fetchById error: $e');
      return null;
    }
  }

  static Future<bool> updateById(String id, Map<String, dynamic> data) async {
    try {
      final SupabaseClient client = SupabaseService.client;
      await client.from(tableName).update(data).eq('id', id);
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('LandsRepository.updateById error: $e');
      return false;
    }
  }

  static Sawah? _mapRowToSawah(Map<String, dynamic>? row) {
    if (row == null) return null;
    try {
      // Id (required)
      final dynamic rawId = row['id'];
      if (rawId == null) return null;
      final String id = rawId.toString();

      // created_at
      final dynamic rawCreatedAt = row['created_at'];
      final DateTime createdAt = rawCreatedAt is String
          ? DateTime.tryParse(rawCreatedAt) ?? DateTime.now()
          : DateTime.now();

      // fields
      final String nama = (row['name'] ?? 'Unnamed Land').toString();
      final String lokasi = (row['location'] ?? '-').toString();
      final String userId = (row['owner_id'] ?? '').toString();
      final DateTime? leaseStart = _toDate(row['lease_start']);
      final DateTime? leaseEnd = _toDate(row['lease_end']);
      final double? lat = _toDouble(row['lat'] ?? row['latitude']);
      final double? lng = _toDouble(row['lng'] ?? row['longitude']);
      final String? cropType = (row['crop_type'] ?? row['crop'])?.toString();
      final String? status = row['status']?.toString();
      final String? assignedStaffName =
          (row['assigned_staff_name'] ?? row['staff_name'])?.toString();
      final String? assignedStaffAvatarUrl =
          (row['assigned_staff_avatar_url'] ?? row['staff_avatar_url'])
              ?.toString();

      // rental status
      final bool disewakan =
          leaseStart != null && leaseEnd != null &&
          DateTime.now().isAfter(leaseStart) &&
          DateTime.now().isBefore(leaseEnd);

      return Sawah(
        id: id,
        createdAt: createdAt,
        nama: nama,
        luasHektar: 0.0,
        lokasi: lokasi,
        disewakan: disewakan,
        penyewa: null,
        tarikhMulaSewa: leaseStart,
        tarikhTamatSewa: leaseEnd,
        hargaSewa: null,
        userId: userId,
        lat: lat,
        lng: lng,
        cropType: cropType,
        status: status,
        assignedStaffName: assignedStaffName,
        assignedStaffAvatarUrl: assignedStaffAvatarUrl,
      );
    } catch (e) {
      // ignore: avoid_print
      print('LandsRepository._mapRowToSawah mapping error: $e');
      return null;
    }
  }

  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}
