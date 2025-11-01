import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/supabase_service.dart';
import '../../core/utils/logger.dart';

class InventoryItem {
  final String id;
  final String name;
  final String category;
  final String? description;
  final num quantity;
  final String unit;
  final String? location;
  final DateTime? updatedAt;

  InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    this.description,
    required this.quantity,
    required this.unit,
    this.location,
    this.updatedAt,
  });

  // Derived UI helpers
  String get status {
    if (quantity <= 0) return 'Out of Stock';
    if (quantity < 10) return 'Low Stock';
    return 'In Stock';
  }

  Color get statusColor {
    switch (status) {
      case 'Out of Stock':
        return Colors.red;
      case 'Low Stock':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  IconData get statusIcon {
    switch (status) {
      case 'Out of Stock':
        return Icons.remove_shopping_cart;
      case 'Low Stock':
        return Icons.warning_amber;
      default:
        return Icons.check_circle;
    }
  }

  Color get iconColor => InventoryRepository.getTypeColor(category);
  IconData get icon => InventoryRepository.getTypeIcon(category);
  Color get borderColor => InventoryRepository.getTypeColor(category).withValues(alpha: 0.2);
}

class InventoryRepository {
  static const String tableName = 'inventory_items';

  static Future<List<InventoryItem>> fetchAll() async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final List<dynamic> rows = await client
          .from(tableName)
          .select('id, name, category, description, quantity, unit, location, updated_at')
          .order('updated_at', ascending: false);

      return rows
          .whereType<Map<String, dynamic>>()
          .map((row) => InventoryItem(
                id: (row['id'] ?? '').toString(),
                name: (row['name'] ?? 'Unnamed').toString(),
                category: (row['category'] ?? 'Unknown').toString(),
                description: (row['description'] as String?),
                quantity: row['quantity'] ?? 0,
                unit: (row['unit'] ?? 'pcs').toString(),
                location: (row['location'] as String?),
                updatedAt: row['updated_at'] is String
                    ? DateTime.tryParse(row['updated_at'])
                    : (row['updated_at'] as DateTime?),
              ))
          .toList();
    } catch (e) {
      Logger.error('Error fetching inventory: $e', e);
      return [];
    }
  }

  static Future<void> deleteById(String id) async {
    try {
      final SupabaseClient client = SupabaseService.client;
      await client.from(tableName).delete().eq('id', id);
    } catch (e) {
      Logger.error('Error deleting inventory: $e', e);
      rethrow;
    }
  }

  static Future<void> create({
    required String name,
    required String category,
    String? description,
    required num quantity,
    required String unit,
    String? location,
  }) async {
    try {
      final SupabaseClient client = SupabaseService.client;
      await client.from(tableName).insert({
        'name': name,
        'category': category,
        'description': description,
        'quantity': quantity,
        'unit': unit,
        'location': location,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      Logger.error('Error creating inventory: $e', e);
      rethrow;
    }
  }

  static IconData getTypeIcon(String type) {
    final String lowerType = type.toLowerCase();
    if (lowerType.contains('fertilizer') || lowerType.contains('baja')) {
      return Icons.grass;
    } else if (lowerType.contains('pesticide') || lowerType.contains('racun')) {
      return Icons.bug_report;
    } else if (lowerType.contains('seed') || lowerType.contains('benih')) {
      return Icons.spa;
    } else if (lowerType.contains('tool') || lowerType.contains('alat')) {
      return Icons.build;
    } else if (lowerType.contains('machine') || lowerType.contains('mesin')) {
      return Icons.precision_manufacturing;
    }
    return Icons.inventory;
  }

  static Color getTypeColor(String type) {
    final String lowerType = type.toLowerCase();
    if (lowerType.contains('fertilizer') || lowerType.contains('baja')) {
      return Colors.blue;
    } else if (lowerType.contains('pesticide') || lowerType.contains('racun')) {
      return Colors.red;
    } else if (lowerType.contains('seed') || lowerType.contains('benih')) {
      return Colors.green;
    } else if (lowerType.contains('tool') || lowerType.contains('alat')) {
      return Colors.orange;
    } else if (lowerType.contains('machine') || lowerType.contains('mesin')) {
      return Colors.purple;
    }
    return Colors.grey;
  }
}
