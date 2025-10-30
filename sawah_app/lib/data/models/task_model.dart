import '../../domain/entities/task_entity.dart';

/// Task model (data layer)
/// Handles database serialization/deserialization
class TaskModel extends TaskEntity {
  const TaskModel({
    required super.id,
    super.landId,
    required super.title,
    super.description,
    super.assignedTo,
    required super.status,
    super.dueDate,
    required super.createdAt,
  });

  /// Create model from entity
  factory TaskModel.fromEntity(TaskEntity entity) {
    return TaskModel(
      id: entity.id,
      landId: entity.landId,
      title: entity.title,
      description: entity.description,
      assignedTo: entity.assignedTo,
      status: entity.status,
      dueDate: entity.dueDate,
      createdAt: entity.createdAt,
    );
  }

  /// Create model from database map
  factory TaskModel.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      final str = v.toString();
      return DateTime.tryParse(str);
    }

    return TaskModel(
      id: map['id'] as String,
      landId: map['land_id'] as String?,
      title: (map['title'] ?? '') as String,
      description: map['description'] as String?,
      assignedTo: map['assigned_to'] as String?,
      status: (map['status'] ?? 'pending') as String,
      dueDate: parseDate(map['due_date']),
      createdAt: parseDate(map['created_at']) ?? DateTime.now(),
    );
  }

  /// Convert model to database map
  Map<String, dynamic> toMap({bool forInsert = false}) {
    String? toDateString(DateTime? d) => d?.toIso8601String();
    final map = {
      'land_id': landId,
      'title': title,
      'description': description,
      'assigned_to': assignedTo,
      'status': status,
      'due_date': toDateString(dueDate),
    };

    // Only include ID and created_at for updates, not for inserts
    if (!forInsert) {
      map['id'] = id;
      map['created_at'] = toDateString(createdAt);
    }

    return map;
  }

  /// Convert to entity
  TaskEntity toEntity() {
    return TaskEntity(
      id: id,
      landId: landId,
      title: title,
      description: description,
      assignedTo: assignedTo,
      status: status,
      dueDate: dueDate,
      createdAt: createdAt,
    );
  }
}
