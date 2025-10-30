import '../entities/land_entity.dart';

/// Entity for field performance analytics data
class FieldAnalyticsEntity {
  final String id;
  final String landId;
  final LandEntity? land;
  final DateTime periodStart;
  final DateTime periodEnd;
  final FieldPerformanceMetrics metrics;
  final List<TaskEfficiencyMetric> taskEfficiency;
  final List<GrowthStageMetric> growthStages;
  final List<WeatherImpactMetric> weatherImpact;
  final List<YieldProjectionMetric> yieldProjections;
  final DateTime lastUpdated;

  const FieldAnalyticsEntity({
    required this.id,
    required this.landId,
    this.land,
    required this.periodStart,
    required this.periodEnd,
    required this.metrics,
    required this.taskEfficiency,
    required this.growthStages,
    required this.weatherImpact,
    required this.yieldProjections,
    required this.lastUpdated,
  });

  /// Calculate overall field performance score (0-100)
  double get overallScore {
    final taskScore = metrics.taskCompletionRate * 0.3;
    final efficiencyScore = (metrics.averageTaskDuration / metrics.estimatedTaskDuration) * 0.2;
    final qualityScore = metrics.averageQualityRating * 20 * 0.2; // Convert 1-5 to 0-100
    final yieldScore = metrics.yieldProjectionAccuracy * 0.3;

    return (taskScore + efficiencyScore + qualityScore + yieldScore).clamp(0.0, 100.0);
  }

  /// Get performance grade
  String get performanceGrade {
    final score = overallScore;
    if (score >= 90) return 'A+ (Excellent)';
    if (score >= 80) return 'A (Very Good)';
    if (score >= 70) return 'B+ (Good)';
    if (score >= 60) return 'B (Average)';
    if (score >= 50) return 'C (Below Average)';
    return 'D (Needs Improvement)';
  }

  /// Get performance color
  String get performanceColor {
    final score = overallScore;
    if (score >= 80) return '#00BF6D'; // Green
    if (score >= 60) return '#F59E0B'; // Amber
    return '#EF4444'; // Red
  }

  FieldAnalyticsEntity copyWith({
    String? id,
    String? landId,
    LandEntity? land,
    DateTime? periodStart,
    DateTime? periodEnd,
    FieldPerformanceMetrics? metrics,
    List<TaskEfficiencyMetric>? taskEfficiency,
    List<GrowthStageMetric>? growthStages,
    List<WeatherImpactMetric>? weatherImpact,
    List<YieldProjectionMetric>? yieldProjections,
    DateTime? lastUpdated,
  }) {
    return FieldAnalyticsEntity(
      id: id ?? this.id,
      landId: landId ?? this.landId,
      land: land ?? this.land,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      metrics: metrics ?? this.metrics,
      taskEfficiency: taskEfficiency ?? this.taskEfficiency,
      growthStages: growthStages ?? this.growthStages,
      weatherImpact: weatherImpact ?? this.weatherImpact,
      yieldProjections: yieldProjections ?? this.yieldProjections,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Field performance metrics
class FieldPerformanceMetrics {
  final double taskCompletionRate; // 0-1
  final double onTimeCompletionRate; // 0-1
  final double averageTaskDuration; // in hours
  final double estimatedTaskDuration; // in hours
  final double averageQualityRating; // 1-5
  final int totalTasksCompleted;
  final int totalTasksAssigned;
  final double yieldProjectionAccuracy; // 0-1
  final double costEfficiency; // 0-1
  final double resourceUtilization; // 0-1
  final int daysToHarvest;
  final double estimatedYield; // in kg/ha
  final double actualYield; // in kg/ha (when available)

  const FieldPerformanceMetrics({
    required this.taskCompletionRate,
    required this.onTimeCompletionRate,
    required this.averageTaskDuration,
    required this.estimatedTaskDuration,
    required this.averageQualityRating,
    required this.totalTasksCompleted,
    required this.totalTasksAssigned,
    required this.yieldProjectionAccuracy,
    required this.costEfficiency,
    required this.resourceUtilization,
    required this.daysToHarvest,
    required this.estimatedYield,
    this.actualYield = 0.0,
  });

  /// Get efficiency percentage (actual vs estimated time)
  double get efficiencyPercentage {
    if (estimatedTaskDuration == 0) return 100.0;
    return (averageTaskDuration / estimatedTaskDuration) * 100;
  }

  /// Get productivity score
  double get productivityScore {
    return (taskCompletionRate * 0.4 +
            onTimeCompletionRate * 0.3 +
            costEfficiency * 0.3) * 100;
  }
}

/// Task efficiency metric for specific task types
class TaskEfficiencyMetric {
  final String taskType;
  final int completedCount;
  final int totalCount;
  final double averageDuration; // in hours
  final double estimatedDuration; // in hours
  final double qualityRating; // 1-5
  final List<DateTime> completionDates;
  final List<double> qualityRatings;

  const TaskEfficiencyMetric({
    required this.taskType,
    required this.completedCount,
    required this.totalCount,
    required this.averageDuration,
    required this.estimatedDuration,
    required this.qualityRating,
    required this.completionDates,
    required this.qualityRatings,
  });

  /// Get completion rate
  double get completionRate {
    if (totalCount == 0) return 0.0;
    return completedCount / totalCount;
  }

  /// Get efficiency score
  double get efficiencyScore {
    if (estimatedDuration == 0) return 100.0;
    return (estimatedDuration / averageDuration) * 100;
  }
}

/// Growth stage metric tracking field development
class GrowthStageMetric {
  final String stageName;
  final DateTime startDate;
  final DateTime? endDate;
  final double progressPercentage; // 0-1
  final int duration; // in days
  final int expectedDuration; // in days
  final List<String> tasksCompleted;
  final int totalTasks;
  final double temperature; // average during stage
  final double rainfall; // total during stage
  final Map<String, dynamic> additionalMetrics;

  const GrowthStageMetric({
    required this.stageName,
    required this.startDate,
    this.endDate,
    required this.progressPercentage,
    required this.duration,
    required this.expectedDuration,
    required this.tasksCompleted,
    required this.totalTasks,
    required this.temperature,
    required this.rainfall,
    this.additionalMetrics = const {},
  });

  /// Get stage efficiency (how well it stayed on schedule)
  double get scheduleEfficiency {
    if (expectedDuration == 0) return 100.0;
    return (expectedDuration / duration) * 100;
  }

  /// Get task completion rate for this stage
  double get taskCompletionRate {
    if (totalTasks == 0) return 0.0;
    return tasksCompleted.length / totalTasks;
  }

  /// Is stage on track
  bool get isOnTrack => scheduleEfficiency >= 90 && taskCompletionRate >= 0.8;
}

/// Weather impact on field performance
class WeatherImpactMetric {
  final DateTime date;
  final double temperature; // in Celsius
  final double humidity; // 0-100
  final double rainfall; // in mm
  final double windSpeed; // in km/h
  final String weatherCondition; // sunny, cloudy, rainy, etc.
  final double workabilityScore; // 0-1 (how suitable for field work)
  final List<String> affectedTasks;
  final double productivityImpact; // -1 to 1 (negative = reduced productivity)

  const WeatherImpactMetric({
    required this.date,
    required this.temperature,
    required this.humidity,
    required this.rainfall,
    required this.windSpeed,
    required this.weatherCondition,
    required this.workabilityScore,
    required this.affectedTasks,
    required this.productivityImpact,
  });

  /// Get weather quality for agricultural work
  String get weatherQuality {
    if (workabilityScore >= 0.8) return 'Excellent';
    if (workabilityScore >= 0.6) return 'Good';
    if (workabilityScore >= 0.4) return 'Fair';
    return 'Poor';
  }
}

/// Yield projection and analysis
class YieldProjectionMetric {
  final DateTime projectionDate;
  final double projectedYield; // in kg/ha
  final double confidenceLevel; // 0-1
  final List<String> factors;
  final Map<String, double> factorWeights;
  final double historicalAverage; // in kg/ha
  final String cropType;
  final int daysToHarvest;

  const YieldProjectionMetric({
    required this.projectionDate,
    required this.projectedYield,
    required this.confidenceLevel,
    required this.factors,
    required this.factorWeights,
    required this.historicalAverage,
    required this.cropType,
    required this.daysToHarvest,
  });

  /// Get yield projection status
  String get projectionStatus {
    if (projectedYield >= historicalAverage * 1.1) return 'Above Average';
    if (projectedYield >= historicalAverage * 0.9) return 'On Track';
    return 'Below Average';
  }

  /// Get yield projection color
  String get projectionColor {
    if (projectedYield >= historicalAverage * 1.1) return '#00BF6D'; // Green
    if (projectedYield >= historicalAverage * 0.9) return '#F59E0B'; // Amber
    return '#EF4444'; // Red
  }

  /// Get confidence level display
  String get confidenceDisplay {
    final confidence = (confidenceLevel * 100).round();
    return '$confidence%';
  }
}

/// Analytics time periods
enum AnalyticsPeriod {
  daily('Harian'),
  weekly('Mingguan'),
  monthly('Bulanan'),
  quarterly('Suku Tahun'),
  yearly('Tahunan');

  const AnalyticsPeriod(this.displayName);
  final String displayName;
}

/// Analytics filter options
class AnalyticsFilter {
  final AnalyticsPeriod period;
  final List<String> fieldIds;
  final List<String> cropTypes;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String> taskTypes;
  final bool includeWeatherData;
  final bool includeYieldData;
  final bool includeCostData;

  const AnalyticsFilter({
    required this.period,
    this.fieldIds = const [],
    this.cropTypes = const [],
    this.startDate,
    this.endDate,
    this.taskTypes = const [],
    this.includeWeatherData = true,
    this.includeYieldData = true,
    this.includeCostData = false,
  });
}