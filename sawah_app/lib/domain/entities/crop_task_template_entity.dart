import 'package:equatable/equatable.dart';

/// Crop Task Template entity (domain layer)
/// Template untuk task berdasarkan jenis tanaman
class CropTaskTemplateEntity extends Equatable {
  final String id;
  final String cropType;
  final String taskName;
  final String? taskDescription;
  final int sequenceOrder;
  final int daysAfterPlanting;
  final int? daysBeforeHarvest;
  final bool isRequired;
  final int estimatedDuration;
  final int priorityLevel;
  final String? season;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdBy;
  final bool isActive;

  const CropTaskTemplateEntity({
    required this.id,
    required this.cropType,
    required this.taskName,
    this.taskDescription,
    required this.sequenceOrder,
    this.daysAfterPlanting = 0,
    this.daysBeforeHarvest,
    this.isRequired = true,
    this.estimatedDuration = 1,
    this.priorityLevel = 1,
    this.season,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
    this.isActive = true,
  });

  /// Check if template is applicable for current season
  bool isApplicableForSeason(String? currentSeason) {
    if (season == null || season == 'semua') return true;
    return currentSeason?.toLowerCase() == season?.toLowerCase();
  }

  /// Get priority level text in Malay
  String get priorityText {
    switch (priorityLevel) {
      case 1:
        return 'Sangat Tinggi';
      case 2:
        return 'Tinggi';
      case 3:
        return 'Sederhana';
      case 4:
        return 'Rendah';
      case 5:
        return 'Sangat Rendah';
      default:
        return 'Sederhana';
    }
  }

  /// Get priority color
  String get priorityColor {
    switch (priorityLevel) {
      case 1:
        return '#EF4444'; // Red
      case 2:
        return '#F59E0B'; // Orange
      case 3:
        return '#3B82F6'; // Blue
      case 4:
        return '#10B981'; // Green
      case 5:
        return '#6B7280'; // Gray
      default:
        return '#3B82F6'; // Blue
    }
  }

  /// Calculate due date based on planting date
  DateTime? calculateDueDate(DateTime plantingDate) {
    return plantingDate.add(Duration(days: daysAfterPlanting));
  }

  /// Get estimated duration text
  String get durationText {
    if (estimatedDuration <= 1) return '$estimatedDuration jam';
    return '$estimatedDuration jam';
  }

  /// Check if this is a high priority task
  bool get isHighPriority => priorityLevel <= 2;

  /// Check if this task should appear soon after planting
  bool get isImmediateTask => daysAfterPlanting <= 7;

  @override
  List<Object?> get props => [
        id,
        cropType,
        taskName,
        taskDescription,
        sequenceOrder,
        daysAfterPlanting,
        daysBeforeHarvest,
        isRequired,
        estimatedDuration,
        priorityLevel,
        season,
        createdAt,
        updatedAt,
        createdBy,
        isActive,
      ];

  /// Copy with method
  CropTaskTemplateEntity copyWith({
    String? id,
    String? cropType,
    String? taskName,
    String? taskDescription,
    int? sequenceOrder,
    int? daysAfterPlanting,
    int? daysBeforeHarvest,
    bool? isRequired,
    int? estimatedDuration,
    int? priorityLevel,
    String? season,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    bool? isActive,
  }) {
    return CropTaskTemplateEntity(
      id: id ?? this.id,
      cropType: cropType ?? this.cropType,
      taskName: taskName ?? this.taskName,
      taskDescription: taskDescription ?? this.taskDescription,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      daysAfterPlanting: daysAfterPlanting ?? this.daysAfterPlanting,
      daysBeforeHarvest: daysBeforeHarvest ?? this.daysBeforeHarvest,
      isRequired: isRequired ?? this.isRequired,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      priorityLevel: priorityLevel ?? this.priorityLevel,
      season: season ?? this.season,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Convert to map for database operations
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'crop_type': cropType,
      'task_name': taskName,
      'task_description': taskDescription,
      'sequence_order': sequenceOrder,
      'days_after_planting': daysAfterPlanting,
      'days_before_harvest': daysBeforeHarvest,
      'is_required': isRequired,
      'estimated_duration': estimatedDuration,
      'priority_level': priorityLevel,
      'season': season,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'created_by': createdBy,
      'is_active': isActive,
    };
  }

  /// Create from map
  factory CropTaskTemplateEntity.fromMap(Map<String, dynamic> map) {
    return CropTaskTemplateEntity(
      id: map['id'],
      cropType: map['crop_type'],
      taskName: map['task_name'],
      taskDescription: map['task_description'],
      sequenceOrder: map['sequence_order'] ?? 1,
      daysAfterPlanting: map['days_after_planting'],
      daysBeforeHarvest: map['days_before_harvest'],
      isRequired: map['is_required'] ?? true,
      estimatedDuration: map['estimated_duration'] ?? 1,
      priorityLevel: map['priority_level'] ?? 1,
      season: map['season'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
      createdBy: map['created_by'],
      isActive: map['is_active'] ?? true,
    );
  }
}