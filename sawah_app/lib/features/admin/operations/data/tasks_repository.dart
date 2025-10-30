import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../services/supabase_service.dart';
import '../../../../core/utils/logger.dart';

class TaskItem {
  final String id;
  final String landId;
  final String title;
  final String description;
  final String assignedTo;
  final String status;
  final DateTime? dueDate;
  final DateTime createdAt;

  TaskItem({
    required this.id,
    required this.landId,
    required this.title,
    required this.description,
    required this.assignedTo,
    required this.status,
    this.dueDate,
    required this.createdAt,
  });
}

class TasksRepository {
  static const String tableName = 'tasks';

  // Add method to validate user exists by ID
  static Future<bool> userExists(String userId) async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final result = await client
          .from('users')
          .select('id')
          .eq('id', userId)
          .maybeSingle();
      return result != null;
    } catch (e) {
      Logger.error('Error checking if user exists: $e', e);
      return false;
    }
  }

  // Add method to create tasks with validation
  static Future<bool> createTask({
    required String landId,
    required String title,
    required String description,
    required String assignedTo,
    required String status,
    DateTime? dueDate,
  }) async {
    try {
      // First validate that the assigned user exists
      final userExistsResult = await userExists(assignedTo);
      if (!userExistsResult) {
        throw Exception(
          'User with ID $assignedTo does not exist in users table',
        );
      }

      final SupabaseClient client = SupabaseService.client;
      await client.from(tableName).insert({
        'land_id': landId,
        'title': title,
        'description': description,
        'assigned_to': assignedTo, // ✅ Reference users.id (primary key)
        'status': status,
        'due_date': dueDate?.toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      });

      Logger.success('Task created successfully');
      return true;
    } catch (e) {
      Logger.error('Error creating task: $e', e);
      return false;
    }
  }

  // Add method to get available users for task assignment
  static Future<List<Map<String, dynamic>>> getAvailableUsers() async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final List<dynamic> rows = await client
          .from('users')
          .select('id, name, email, role')
          .order('name');

      return rows
          .map(
            (row) => {
              'id': row['id'],
              'name': row['name'] ?? 'Unknown User',
              'email': row['email'],
              'role': row['role'] ?? 'client',
            },
          )
          .toList();
    } catch (e) {
      print('Error fetching available users: $e');
      return [];
    }
  }

  static Future<List<TaskItem>> fetchAll() async {
    try {
      final SupabaseClient client = SupabaseService.client;
      final List<dynamic> rows = await client.from(tableName).select();
      final List<TaskItem> results = <TaskItem>[];

      for (final dynamic raw in rows) {
        if (raw is Map<String, dynamic>) {
          final TaskItem? mapped = _mapRowToTaskItem(raw);
          if (mapped != null) {
            results.add(mapped);
          }
        }
      }

      return results;
    } catch (e) {
      // ignore: avoid_print
      print('TasksRepository.fetchAll error: $e');
      return <TaskItem>[];
    }
  }

  static TaskItem? _mapRowToTaskItem(Map<String, dynamic> row) {
    try {
      // Id (wajib)
      final dynamic rawId = row['id'];
      if (rawId == null) return null;
      final String id = rawId.toString();

      // land_id
      final String landId = (row['land_id'] ?? '').toString();

      // title
      final String title = (row['title'] ?? 'Untitled Task').toString();

      // description
      final String description = (row['description'] ?? '').toString();

      // assigned_to
      final String assignedTo = (row['assigned_to'] ?? '').toString();

      // status
      final String status = (row['status'] ?? 'pending').toString();

      // due_date
      final DateTime? dueDate = _toDate(row['due_date']);

      // created_at
      final dynamic rawCreatedAt = row['created_at'];
      final DateTime createdAt = rawCreatedAt is String
          ? DateTime.tryParse(rawCreatedAt) ?? DateTime.now()
          : DateTime.now();

      return TaskItem(
        id: id,
        landId: landId,
        title: title,
        description: description,
        assignedTo: assignedTo,
        status: status,
        dueDate: dueDate,
        createdAt: createdAt,
      );
    } catch (e) {
      // ignore: avoid_print
      print('TasksRepository._mapRowToTaskItem mapping error: $e');
      return null;
    }
  }

  static DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  static Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in_progress':
        return Colors.orange;
      case 'pending':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  static IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle;
      case 'in_progress':
        return Icons.pending;
      case 'pending':
        return Icons.schedule;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.task;
    }
  }
}
