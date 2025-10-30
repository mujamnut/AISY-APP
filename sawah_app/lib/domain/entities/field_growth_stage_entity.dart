import 'package:equatable/equatable.dart';

/// Field Growth Stage entity (domain layer)
/// Entiti untuk tracking pertumbuhan sawah
class FieldGrowthStageEntity extends Equatable {
  final String id;
  final String landId;
  final String cropType;
  final String currentStage;
  final DateTime stageStartDate;
  final DateTime? estimatedHarvestDate;
  final int daysInStage;
  final int totalProgressPercentage;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? createdBy;

  const FieldGrowthStageEntity({
    required this.id,
    required this.landId,
    required this.cropType,
    required this.currentStage,
    required this.stageStartDate,
    this.estimatedHarvestDate,
    this.daysInStage = 0,
    this.totalProgressPercentage = 0,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
  });

  /// Get current stage display name in Malay
  String get stageDisplayName {
    switch (currentStage.toLowerCase()) {
      case 'penyediaan_tanah':
        return 'Penyediaan Tanah';
      case 'penanaman':
        return 'Penanaman';
      case 'pertumbuhan':
        return 'Pertumbuhan';
      case 'pembajaan_dan_penjagaan':
        return 'Pembajaan & Penjagaan';
      case 'persediaan_tuaian':
        return 'Persediaan Tuaian';
      case 'siap_dituai':
        return 'Siap Dituai';
      case 'pertumbuhan_awal':
        return 'Pertumbuhan Awal';
      case 'pertumbuhan_akhir':
        return 'Pertumbuhan Akhir';
      case 'penjagaan':
        return 'Penjagaan';
      default:
        return currentStage.split('_').map((word) =>
          word[0].toUpperCase() + word.substring(1)
        ).join(' ');
    }
  }

  /// Get stage color based on progress
  String get stageColor {
    switch (currentStage.toLowerCase()) {
      case 'penyediaan_tanah':
        return '#8B4513'; // Brown
      case 'penanaman':
        return '#228B22'; // Forest Green
      case 'pertumbuhan':
        return '#32CD32'; // Lime Green
      case 'pembajaan_dan_penjagaan':
        return '#FF8C00'; // Dark Orange
      case 'persediaan_tuaian':
        return '#FFD700'; // Gold
      case 'siap_dituai':
        return '#FF6347'; // Tomato
      case 'pertumbuhan_awal':
        return '#90EE90'; // Light Green
      case 'pertumbuhan_akhir':
        return '#006400'; // Dark Green
      case 'penjagaan':
        return '#4682B4'; // Steel Blue
      default:
        return '#6B8E23'; // Olive Green
    }
  }

  /// Check if harvest is approaching (within 7 days)
  bool get isHarvestApproaching {
    if (estimatedHarvestDate == null) return false;
    final daysUntilHarvest = estimatedHarvestDate!.difference(DateTime.now()).inDays;
    return daysUntilHarvest <= 7 && daysUntilHarvest > 0;
  }

  /// Check if harvest is overdue
  bool get isHarvestOverdue {
    if (estimatedHarvestDate == null) return false;
    return DateTime.now().isAfter(estimatedHarvestDate!);
  }

  /// Get days until harvest
  int? get daysUntilHarvest {
    if (estimatedHarvestDate == null) return null;
    return estimatedHarvestDate!.difference(DateTime.now()).inDays;
  }

  /// Get harvest status text
  String get harvestStatus {
    if (estimatedHarvestDate == null) return 'Tidak ditetapkan';

    if (isHarvestOverdue) {
      return 'Tuaian Lewat';
    } else if (isHarvestApproaching) {
      return 'Hampir Tuai';
    } else {
      final days = daysUntilHarvest!;
      if (days > 30) {
        return '$days hari lagi';
      } else if (days > 7) {
        return '${(days / 7).floor()} minggu lagi';
      } else {
        return '$days hari lagi';
      }
    }
  }

  /// Check if stage needs attention
  bool get needsAttention {
    return isHarvestOverdue ||
           (totalProgressPercentage > 50 && daysInStage > 30);
  }

  /// Get progress color
  String get progressColor {
    if (totalProgressPercentage >= 80) {
      return '#10B981'; // Green
    } else if (totalProgressPercentage >= 50) {
      return '#3B82F6'; // Blue
    } else if (totalProgressPercentage >= 25) {
      return '#F59E0B'; // Orange
    } else {
      return '#6B7280'; // Gray
    }
  }

  /// Get growth stage for specific crop type
  static List<String> getStagesForCropType(String cropType) {
    switch (cropType.toLowerCase()) {
      case 'padi':
        return [
          'penyediaan_tanah',
          'penanaman',
          'pertumbuhan',
          'pembajaan_dan_penjagaan',
          'persediaan_tuaian',
          'siap_dituai'
        ];
      case 'jagung':
        return [
          'penyediaan_tanah',
          'penanaman',
          'pertumbuhan_dan_pembajaan',
          'persediaan_tuaian',
          'siap_dituai'
        ];
      case 'sayur':
        return [
          'penyediaan_tanah',
          'penanaman',
          'penjagaan',
          'persediaan_tuaian',
          'siap_dituai'
        ];
      default:
        return [
          'penyediaan_tanah',
          'penanaman',
          'pertumbuhan_awal',
          'pertumbuhan_akhir',
          'siap_dituai'
        ];
    }
  }

  @override
  List<Object?> get props => [
        id,
        landId,
        cropType,
        currentStage,
        stageStartDate,
        estimatedHarvestDate,
        daysInStage,
        totalProgressPercentage,
        notes,
        createdAt,
        updatedAt,
        createdBy,
      ];

  /// Copy with method
  FieldGrowthStageEntity copyWith({
    String? id,
    String? landId,
    String? cropType,
    String? currentStage,
    DateTime? stageStartDate,
    DateTime? estimatedHarvestDate,
    int? daysInStage,
    int? totalProgressPercentage,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return FieldGrowthStageEntity(
      id: id ?? this.id,
      landId: landId ?? this.landId,
      cropType: cropType ?? this.cropType,
      currentStage: currentStage ?? this.currentStage,
      stageStartDate: stageStartDate ?? this.stageStartDate,
      estimatedHarvestDate: estimatedHarvestDate ?? this.estimatedHarvestDate,
      daysInStage: daysInStage ?? this.daysInStage,
      totalProgressPercentage: totalProgressPercentage ?? this.totalProgressPercentage,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  /// Convert to map for database operations
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'land_id': landId,
      'crop_type': cropType,
      'current_stage': currentStage,
      'stage_start_date': stageStartDate.toIso8601String(),
      'estimated_harvest_date': estimatedHarvestDate?.toIso8601String(),
      'days_in_stage': daysInStage,
      'total_progress_percentage': totalProgressPercentage,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'created_by': createdBy,
    };
  }

  /// Create from map
  factory FieldGrowthStageEntity.fromMap(Map<String, dynamic> map) {
    return FieldGrowthStageEntity(
      id: map['id'],
      landId: map['land_id'],
      cropType: map['crop_type'],
      currentStage: map['current_stage'],
      stageStartDate: DateTime.parse(map['stage_start_date']),
      estimatedHarvestDate: map['estimated_harvest_date'] != null
          ? DateTime.parse(map['estimated_harvest_date'])
          : null,
      daysInStage: map['days_in_stage'] ?? 0,
      totalProgressPercentage: map['total_progress_percentage'] ?? 0,
      notes: map['notes'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
      createdBy: map['created_by'],
    );
  }
}