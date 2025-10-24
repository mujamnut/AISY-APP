import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../services/supabase_service.dart';

class InventoryItem {
  final String id;
  final String name;
  final String category;
  final String description;
  final String quantity;
  final String unit;
  final String location;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String status;
  final Color statusColor;
  final IconData statusIcon;
  final Color iconColor;
  final IconData icon;
  final Color borderColor;

  InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.location,
    required this.createdAt,
    this.updatedAt,
    required this.status,
    required this.statusColor,
    required this.statusIcon,
    required this.iconColor,
    required this.icon,
    required this.borderColor,
  });
}

class InventoryRepository {
  static const String tableName = 'inventory';

  static Future<List<InventoryItem>> fetchAll() async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final List<dynamic> rows = await client.from(tableName).select();
      final List<InventoryItem> results = <InventoryItem>[];

      for (final dynamic raw in rows) {
        if (raw is Map<String, dynamic>) {
          final InventoryItem? mapped = _mapRowToInventoryItem(raw);
          if (mapped != null) {
            results.add(mapped);
          }
        }
      }
      return results;
    } catch (e) {
      // Log dan pulangkan senarai kosong jika gagal
      // ignore: avoid_print
      print('InventoryRepository.fetchAll error: $e');
      return <InventoryItem>[];
    }
  }

  /// Create a new inventory record in Supabase and return the created item
  static Future<InventoryItem?> create({
    required String name,
    required String category,
    String? description,
    required num quantity,
    required String unit,
    String? location,
  }) async {
    try {
      final SupabaseClient client = SupabaseService.client;

      final Map<String, dynamic> payload = {
        'name': name,
        'category': category,
        if (description != null) 'description': description,
        'quantity': quantity,
        'unit': unit,
        if (location != null) 'location': location,
      };

      final Map<String, dynamic> row = await client
          .from(tableName)
          .insert(payload)
          .select()
          .single();

      return _mapRowToInventoryItem(row);
    } catch (e) {
      // ignore: avoid_print
      print('InventoryRepository.create error: $e');
      rethrow;
    }
  }

  static InventoryItem? _mapRowToInventoryItem(Map<String, dynamic> row) {
    try {
      // Id (wajib)
      final dynamic rawId = row['id'] ?? row['inventory_id'] ?? row['uuid'];
      if (rawId == null) return null;
      final String id = rawId.toString();

      // name
      final String name = (row['name'] ?? 'Unnamed Item').toString();

      // category
      final String category = (row['category'] ?? 'Unknown').toString();

      // description
      final String description = (row['description'] ?? '').toString();

      // quantity
      final dynamic rawQuantity = row['quantity'];
      final String quantity = _formatQuantity(rawQuantity);

      // unit
      final String unit = (row['unit'] ?? 'pcs').toString();

      // location
      final String location = (row['location'] ?? 'Unknown').toString();

      // created_at
      final dynamic rawCreatedAt = row['created_at'];
      final DateTime createdAt = rawCreatedAt is String
          ? DateTime.tryParse(rawCreatedAt) ?? DateTime.now()
          : DateTime.now();

      // updated_at
      final dynamic rawUpdatedAt = row['updated_at'];
      final DateTime? updatedAt = rawUpdatedAt is String
          ? DateTime.tryParse(rawUpdatedAt)
          : null;

      // status berdasarkan kuantiti
      final String status = _determineStatus(rawQuantity);
      final Color statusColor = _getStatusColor(status);
      final IconData statusIcon = _getStatusIcon(status);
      final Color borderColor = statusColor;

      // icon berdasarkan category
      final IconData icon = _getTypeIcon(category);
      final Color iconColor = _getTypeColor(category);

      return InventoryItem(
        id: id,
        name: name,
        category: category,
        description: description,
        quantity: quantity,
        unit: unit,
        location: location,
        createdAt: createdAt,
        updatedAt: updatedAt,
        status: status,
        statusColor: statusColor,
        statusIcon: statusIcon,
        iconColor: iconColor,
        icon: icon,
        borderColor: borderColor,
      );
    } catch (e) {
      // ignore row jika mapping gagal
      // ignore: avoid_print
      print('InventoryRepository._mapRowToInventoryItem mapping error: $e');
      return null;
    }
  }

  static String _formatQuantity(dynamic quantity) {
    if (quantity == null) return '0';
    if (quantity is num) {
      if (quantity == 0) return '0';
      return quantity.toString();
    }
    if (quantity is String) {
      final num? parsed = num.tryParse(quantity);
      if (parsed != null) {
        if (parsed == 0) return '0';
        return parsed.toString();
      }
      return quantity; // return as is if can't parse
    }
    return '0';
  }

  static String _determineStatus(dynamic quantity) {
    if (quantity == null) return 'Empty';

    final num? qty = _toNumber(quantity);
    if (qty == null || qty <= 0) return 'Empty';
    if (qty <= 10) return 'Low';
    if (qty <= 50) return 'Medium';
    return 'Sufficient';
  }

  static Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'sufficient':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.orange;
      case 'empty':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  static IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'sufficient':
        return Icons.check;
      case 'medium':
        return Icons.warning;
      case 'low':
        return Icons.warning;
      case 'empty':
        return Icons.close;
      default:
        return Icons.help;
    }
  }

  static IconData _getTypeIcon(String type) {
    final String lowerType = type.toLowerCase();
    if (lowerType.contains('fertilizer') || lowerType.contains('baja')) {
      return Icons.science;
    } else if (lowerType.contains('pesticide') || lowerType.contains('racun')) {
      return Icons.water_drop;
    } else if (lowerType.contains('seed') || lowerType.contains('benih')) {
      return Icons.grass;
    } else if (lowerType.contains('tool') || lowerType.contains('alat')) {
      return Icons.build;
    } else if (lowerType.contains('machine') || lowerType.contains('mesin')) {
      return Icons.precision_manufacturing;
    }
    return Icons.inventory;
  }

  static Color _getTypeColor(String type) {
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

  static String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    if (date is DateTime) {
      return '${date.day} ${_getMonthName(date.month)} ${date.year}';
    }
    if (date is String) {
      final DateTime? parsed = DateTime.tryParse(date);
      if (parsed != null) {
        return '${parsed.day} ${_getMonthName(parsed.month)} ${parsed.year}';
      }
      return date; // return as is if can't parse
    }
    return 'N/A';
  }

  static String _getMonthName(int month) {
    const List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  static String _formatUsage(dynamic usage) {
    if (usage == null) return 'N/A';
    if (usage is String) return usage;
    if (usage is num) return '$usage this month';
    return 'N/A';
  }

  static num? _toNumber(dynamic v) {
    if (v == null) return null;
    if (v is num) return v;
    if (v is String) return num.tryParse(v);
    return null;
  }
}
