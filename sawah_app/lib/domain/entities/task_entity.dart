import 'package:equatable/equatable.dart';

/// Task entity (domain layer)
/// Business logic representation of a task
class TaskEntity extends Equatable {
  final String id;
  final String? landId;
  final String title;
  final String? description;
  final String? assignedTo;
  final String status;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime? doneAt;
  final double? percentDone;
  final bool requiresProof;
  final String? proofUrl;

  const TaskEntity({
    required this.id,
    this.landId,
    required this.title,
    this.description,
    this.assignedTo,
    required this.status,
    this.dueDate,
    required this.createdAt,
    this.doneAt,
    this.percentDone,
    this.requiresProof = false,
    this.proofUrl,
  });

  /// Check if task is pending
  bool get isPending => status.toLowerCase() == 'pending';

  /// Check if task is in progress
  bool get isInProgress => status.toLowerCase() == 'in_progress';

  /// Check if task is completed
  bool get isCompleted => status.toLowerCase() == 'completed';

  /// Check if completed today
  bool get isCompletedToday {
    if (!isCompleted || doneAt == null) return false;
    final d = doneAt!;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return !d.isBefore(start) && d.isBefore(end);
  }

  /// Check if completed in last 7 days
  bool get isCompletedThisWeek {
    if (!isCompleted || doneAt == null) return false;
    final d = doneAt!;
    return d.isAfter(DateTime.now().subtract(const Duration(days: 7)));
  }

  /// Check if task is cancelled
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  /// Check if task is overdue
  bool get isOverdue {
    if (dueDate == null || isCompleted) return false;
    return DateTime.now().isAfter(dueDate!);
  }

  /// Get status color indicator
  String get statusColor {
    if (isCompleted) return 'green';
    if (isOverdue) return 'red';
    if (isInProgress) return 'blue';
    if (isCancelled) return 'grey';
    return 'orange';
  }

  /// Get status text in Malay
  String get statusText {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Menunggu';
      case 'in_progress':
        return 'Sedang Berjalan';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  /// Get formatted due date
  String? get formattedDueDate {
    if (dueDate == null) return null;
    return '${dueDate!.day}/${dueDate!.month}/${dueDate!.year}';
  }

  @override
  List<Object?> get props => [
        id,
        landId,
        title,
        description,
        assignedTo,
        status,
        dueDate,
        createdAt,
        doneAt,
        percentDone,
        requiresProof,
        proofUrl,
      ];

  /// Copy with method
  TaskEntity copyWith({
    String? id,
    String? landId,
    String? title,
    String? description,
    String? assignedTo,
    String? status,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? doneAt,
    double? percentDone,
    bool? requiresProof,
    String? proofUrl,
  }) {
    return TaskEntity(
      id: id ?? this.id,
      landId: landId ?? this.landId,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedTo: assignedTo ?? this.assignedTo,
      status: status ?? this.status,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      doneAt: doneAt ?? this.doneAt,
      percentDone: percentDone ?? this.percentDone,
      requiresProof: requiresProof ?? this.requiresProof,
      proofUrl: proofUrl ?? this.proofUrl,
    );
  }
}
