import 'package:dartz/dartz.dart';
import '../entities/field_analytics_entity.dart';
import '../../core/errors/failures.dart';

/// Repository interface for field analytics operations
abstract class AnalyticsRepository {
  /// Get comprehensive field analytics for a specific period
  Future<Either<Failure, FieldAnalyticsEntity>> getFieldAnalytics(
    String landId, {
    required DateTime periodStart,
    required DateTime periodEnd,
    AnalyticsFilter? filter,
  });

  /// Get analytics for multiple fields
  Future<Either<Failure, List<FieldAnalyticsEntity>>> getMultiFieldAnalytics(
    List<String> landIds, {
    required DateTime periodStart,
    required DateTime periodEnd,
    AnalyticsFilter? filter,
  });

  /// Calculate field performance metrics
  Future<Either<Failure, FieldPerformanceMetrics>> calculatePerformanceMetrics(
    String landId, {
    required DateTime periodStart,
    required DateTime periodEnd,
  });

  /// Get task efficiency analytics
  Future<Either<Failure, List<TaskEfficiencyMetric>>> getTaskEfficiencyAnalytics(
    String landId, {
    required DateTime periodStart,
    required DateTime periodEnd,
    List<String>? taskTypes,
  });

  /// Get growth stage analytics
  Future<Either<Failure, List<GrowthStageMetric>>> getGrowthStageAnalytics(
    String landId, {
    required DateTime periodStart,
    required DateTime periodEnd,
  });

  /// Get weather impact analytics
  Future<Either<Failure, List<WeatherImpactMetric>>> getWeatherImpactAnalytics(
    String landId, {
    required DateTime periodStart,
    required DateTime periodEnd,
  });

  /// Generate yield projections
  Future<Either<Failure, List<YieldProjectionMetric>>> generateYieldProjections(
    String landId, {
    required DateTime projectionDate,
    int daysToHarvest = 90,
  });

  /// Compare field performance across multiple periods
  Future<Either<Failure, Map<AnalyticsPeriod, FieldAnalyticsEntity>>> compareFieldPerformance(
    String landId, {
    required List<AnalyticsPeriod> periods,
    DateTime? baseDate,
  });

  /// Get benchmark data for similar fields in the region
  Future<Either<Failure, Map<String, dynamic>>> getFieldBenchmarkData(
    String landId, {
    String? region,
    String? cropType,
    double? areaRange,
  });

  /// Generate comprehensive analytics report
  Future<Either<Failure, Map<String, dynamic>>> generateAnalyticsReport(
    List<String> landIds, {
    required AnalyticsPeriod period,
    required DateTime reportDate,
    bool includeCharts = true,
    bool includeRecommendations = true,
  });

  /// Get real-time field insights
  Future<Either<Failure, Map<String, dynamic>>> getRealtimeInsights(String landId);

  /// Cache analytics data for offline access
  Future<Either<Failure, void>> cacheAnalyticsData(
    String landId,
    FieldAnalyticsEntity analytics,
  );

  /// Get cached analytics data
  Future<Either<Failure, FieldAnalyticsEntity?>> getCachedAnalyticsData(String landId);

  /// Export analytics data to various formats
  Future<Either<Failure, Map<String, dynamic>>> exportAnalyticsData(
    String landId, {
    required String format, // 'pdf', 'excel', 'json'
    required DateTime periodStart,
    required DateTime periodEnd,
  });
}

/// Analytics use case for field performance insights
class GetFieldAnalyticsUseCase {
  final AnalyticsRepository _repository;

  GetFieldAnalyticsUseCase(this._repository);

  Future<Either<Failure, FieldAnalyticsEntity>> call(
    String landId, {
    required DateTime periodStart,
    required DateTime periodEnd,
    AnalyticsFilter? filter,
  }) async {
    return await _repository.getFieldAnalytics(
      landId,
      periodStart: periodStart,
      periodEnd: periodEnd,
      filter: filter,
    );
  }
}

/// Use case for generating actionable insights
class GenerateInsightsUseCase {
  final AnalyticsRepository _repository;

  GenerateInsightsUseCase(this._repository);

  Future<Either<Failure, List<String>>> call(String landId) async {
    final analyticsResult = await _repository.getFieldAnalytics(
      landId,
      periodStart: DateTime.now().subtract(const Duration(days: 30)),
      periodEnd: DateTime.now(),
    );

    return analyticsResult.fold(
      (failure) => Left(failure),
      (analytics) {
        final insights = <String>[];
        final metrics = analytics.metrics;

        // Generate insights based on metrics
        if (metrics.taskCompletionRate < 0.8) {
          insights.add('Task completion rate is below 80%. Consider reviewing task assignments and resource allocation.');
        }

        if (metrics.onTimeCompletionRate < 0.7) {
          insights.add('Many tasks are being completed late. Review scheduling and resource availability.');
        }

        if (metrics.averageQualityRating < 3.5) {
          insights.add('Task quality ratings are below average. Consider additional training or quality control measures.');
        }

        if (metrics.efficiencyPercentage > 110) {
          insights.add('Tasks are taking longer than expected. Review time estimates and potential workflow bottlenecks.');
        }

        // Analyze weather impact
        for (final weather in analytics.weatherImpact) {
          if (weather.productivityImpact < -0.3) {
            insights.add('Weather conditions significantly impacted productivity on ${weather.date.day}/${weather.date.month}');
          }
        }

        // Analyze growth stages
        for (final stage in analytics.growthStages) {
          if (!stage.isOnTrack) {
            insights.add('Growth stage "${stage.stageName}" is behind schedule. Current progress: ${(stage.progressPercentage * 100).round()}%');
          }
        }

        // Yield projections
        if (analytics.yieldProjections.isNotEmpty) {
          final latestProjection = analytics.yieldProjections.last;
          if (latestProjection.projectedYield < latestProjection.historicalAverage * 0.9) {
            insights.add('Yield projection is below historical average. Consider additional interventions.');
          }
        }

        if (insights.isEmpty) {
          insights.add('Field performance is on track. Keep up the good work!');
        }

        return Right(insights);
      },
    );
  }
}

/// Use case for benchmarking field performance
class BenchmarkFieldPerformanceUseCase {
  final AnalyticsRepository _repository;

  BenchmarkFieldPerformanceUseCase(this._repository);

  Future<Either<Failure, Map<String, dynamic>>> call(
    String landId, {
    String? region,
    String? cropType,
  }) async {
    final analyticsResult = await _repository.getFieldAnalytics(
      landId,
      periodStart: DateTime.now().subtract(const Duration(days: 90)),
      periodEnd: DateTime.now(),
    );

    return analyticsResult.fold(
      (failure) => Left(failure),
      (analytics) async {
        final benchmarkResult = await _repository.getFieldBenchmarkData(
          landId,
          region: region,
          cropType: cropType,
          areaRange: analytics.land?.areaHectares,
        );

        return benchmarkResult.fold(
          (failure) => Left(failure),
          (benchmark) {
            final comparison = <String, dynamic>{
              'field_performance': {
                'overall_score': analytics.overallScore,
                'completion_rate': analytics.metrics.taskCompletionRate,
                'quality_rating': analytics.metrics.averageQualityRating,
                'efficiency': analytics.metrics.efficiencyPercentage,
              },
              'benchmark_data': benchmark,
              'rankings': _calculateRankings(analytics, benchmark),
              'recommendations': _generateBenchmarkRecommendations(analytics, benchmark),
            };

            return Right(comparison);
          },
        );
      },
    );
  }

  Map<String, int> _calculateRankings(FieldAnalyticsEntity analytics, Map<String, dynamic> benchmark) {
    // Calculate field rankings compared to benchmark data
    final rankings = <String, int>{};

    // This would normally involve comparing against other fields
    // For now, return placeholder rankings
    rankings['overall'] = 1;
    rankings['productivity'] = 1;
    rankings['quality'] = 1;
    rankings['efficiency'] = 1;

    return rankings;
  }

  List<String> _generateBenchmarkRecommendations(FieldAnalyticsEntity analytics, Map<String, dynamic> benchmark) {
    final recommendations = <String>[];

    // Generate recommendations based on benchmark comparison
    if (analytics.overallScore < 70) {
      recommendations.add('Focus on improving overall field performance to meet regional benchmarks.');
    }

    if (analytics.metrics.taskCompletionRate < 0.85) {
      recommendations.add('Increase task completion rate to match top-performing fields in the region.');
    }

    if (analytics.metrics.averageQualityRating < 4.0) {
      recommendations.add('Implement quality control measures to achieve higher ratings.');
    }

    return recommendations;
  }
}