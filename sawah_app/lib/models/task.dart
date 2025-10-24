class TaskModel {
  final String id;
  final String? landId;
  final String? title;
  final String? description;
  final String? assignedTo;
  final String? status; // 'pending' | 'in_progress' | 'completed'
  final DateTime? dueDate;
  final DateTime? createdAt;

  TaskModel({
    required this.id,
    this.landId,
    this.title,
    this.description,
    this.assignedTo,
    this.status,
    this.dueDate,
    this.createdAt,
  });

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      final str = v.toString();
      return DateTime.tryParse(str);
    }

    return TaskModel(
      id: map['id'] as String,
      landId: map['land_id'] as String?,
      title: map['title'] as String?,
      description: map['description'] as String?,
      assignedTo: map['assigned_to'] as String?,
      status: map['status'] as String?,
      dueDate: parseDate(map['due_date']),
      createdAt: parseDate(map['created_at']),
    );
  }

  Map<String, dynamic> toMap() {
    String? toDateString(DateTime? d) => d?.toIso8601String();
    return {
      'id': id,
      'land_id': landId,
      'title': title,
      'description': description,
      'assigned_to': assignedTo,
      'status': status,
      'due_date': toDateString(dueDate),
      'created_at': toDateString(createdAt),
    };
  }
}
