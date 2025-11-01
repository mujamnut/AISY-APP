import '../../domain/entities/task_entity.dart';

/// Simplified data-layer task status enum (avoid name clash with domain)
enum DataTaskStatus { pending, inProgress, completed, cancelled }

extension DataTaskStatusMapper on DataTaskStatus {
  String get dbValue => switch (this) {
        DataTaskStatus.pending => 'pending',
        DataTaskStatus.inProgress => 'in_progress',
        DataTaskStatus.completed => 'completed',
        DataTaskStatus.cancelled => 'cancelled',
      };

  static DataTaskStatus fromDb(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'in_progress':
        return DataTaskStatus.inProgress;
      case 'completed':
        return DataTaskStatus.completed;
      case 'cancelled':
        return DataTaskStatus.cancelled;
      case 'pending':
      default:
        return DataTaskStatus.pending;
    }
  }
}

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
    super.doneAt,
    super.percentDone,
    super.requiresProof,
    super.proofUrl,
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
      doneAt: entity.doneAt,
      percentDone: entity.percentDone,
      requiresProof: entity.requiresProof,
      proofUrl: entity.proofUrl,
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
      doneAt: parseDate(map['done_at']),
      percentDone: map['percent_done'] == null ? null : (map['percent_done'] is num ? (map['percent_done'] as num).toDouble() : double.tryParse(map['percent_done'].toString())),
      requiresProof: (map['requires_proof'] ?? false) == true,
      proofUrl: map['proof_url'] as String?,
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
      'done_at': toDateString(doneAt),
      'percent_done': percentDone,
      'requires_proof': requiresProof,
      'proof_url': proofUrl,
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
      doneAt: doneAt,
    );
  }
  
  /// Convenient typed status getter (non-breaking with existing String field)
  DataTaskStatus get statusEnum => DataTaskStatusMapper.fromDb(status);
}
