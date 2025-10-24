class HistoryLog {
  final String id;
  final String? taskId;
  final String? userId;
  final String? action;
  final String? oldValue;
  final String? newValue;
  final String? note;
  final DateTime? createdAt;

  HistoryLog({
    required this.id,
    this.taskId,
    this.userId,
    this.action,
    this.oldValue,
    this.newValue,
    this.note,
    this.createdAt,
  });

  factory HistoryLog.fromMap(Map<String, dynamic> map) {
    return HistoryLog(
      id: map['log_id'] as String,
      taskId: map['task_id'] as String?,
      userId: map['user_id'] as String?,
      action: map['action'] as String?,
      oldValue: map['old_value'] as String?,
      newValue: map['new_value'] as String?,
      note: map['note'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'log_id': id,
      'task_id': taskId,
      'user_id': userId,
      'action': action,
      'old_value': oldValue,
      'new_value': newValue,
      'note': note,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
