/// Core Task Model for Clean Architecture
///
/// Simplified task model for workflow management
class Task {
  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final String? assignedToId;
  final String? assignedToName;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? updatedBy;
  final DateTime? dueDate;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? approvedAt;
  final DateTime? assignedAt;
  final TaskPriority priority;
  final String? notes;

  const Task({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    this.assignedToId,
    this.assignedToName,
    required this.createdAt,
    this.updatedAt,
    this.updatedBy,
    this.dueDate,
    this.startedAt,
    this.completedAt,
    this.approvedAt,
    this.assignedAt,
    this.priority = TaskPriority.normal,
    this.notes,
  });

  Task copyWith({
    String? id,
    String? title,
    String? description,
    TaskStatus? status,
    String? assignedToId,
    String? assignedToName,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? updatedBy,
    DateTime? dueDate,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? approvedAt,
    DateTime? assignedAt,
    TaskPriority? priority,
    String? notes,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      assignedToId: assignedToId ?? this.assignedToId,
      assignedToName: assignedToName ?? this.assignedToName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
      dueDate: dueDate ?? this.dueDate,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      approvedAt: approvedAt ?? this.approvedAt,
      assignedAt: assignedAt ?? this.assignedAt,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
    );
  }

  @override
  String toString() {
    return 'Task(id: $id, title: $title, status: $status, assignedTo: $assignedToName)';
  }
}

enum TaskStatus {
  draft('Draft', 'draft'),
  assigned('Assigned', 'assigned'),
  inProgress('In Progress', 'in_progress'),
  completed('Completed', 'completed'),
  approved('Approved', 'approved'),
  rejected('Rejected', 'rejected'),
  onHold('On Hold', 'on_hold'),
  cancelled('Cancelled', 'cancelled');

  const TaskStatus(this.displayName, this.value);

  final String displayName;
  final String value;

  bool get isCompleted => this == completed || this == approved || this == cancelled;
}

enum TaskAction {
  view,
  assign,
  start,
  complete,
  hold,
  approve,
  reject,
  cancel,
}

enum TaskPriority {
  low('Low', 1),
  normal('Normal', 2),
  high('High', 3),
  urgent('Urgent', 4);

  const TaskPriority(this.displayName, this.value);
  final String displayName;
  final int value;
}