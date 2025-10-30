import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../../models/sawah.dart';

/// Service for calculating phase and field progress based on task completion
class PhaseProgressCalculator {
  final TaskRepository _taskRepository;

  PhaseProgressCalculator({required TaskRepository taskRepository})
      : _taskRepository = taskRepository;

  /// Calculate field progress based on completed tasks
  Future<Either<Failure, double>> calculateFieldProgress(String fieldId) async {
    try {
      // Get all tasks for the field
      final tasksResult = await _taskRepository.getTasksByLandId(fieldId);

      return tasksResult.fold(
        (failure) => Left(failure),
        (tasks) {
          if (tasks.isEmpty) {
            return const Right(0.0);
          }

          // Calculate progress based on task completion
          final completedTasks = tasks.where((task) => task.isCompleted).length;
          final totalTasks = tasks.length;
          final progress = (completedTasks / totalTasks) * 100;

          return Right(progress);
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error calculating field progress: $e'));
    }
  }

  /// Calculate phase-specific progress
  Future<Either<Failure, Map<String, double>>> calculatePhaseProgress(String fieldId) async {
    try {
      final tasksResult = await _taskRepository.getTasksByLandId(fieldId);

      return tasksResult.fold(
        (failure) => Left(failure),
        (tasks) {
          final phaseProgress = <String, double>{};

          // Group tasks by phase
          final tasksByPhase = <String, List<TaskEntity>>{};
          for (final task in tasks) {
            // This is simplified - in a real implementation, we'd have phase info in tasks
            final phase = _getPhaseFromTaskTitle(task.title);
            tasksByPhase.putIfAbsent(phase, () => []).add(task);
          }

          // Calculate progress for each phase
          for (final entry in tasksByPhase.entries) {
            final phase = entry.key;
            final phaseTasks = entry.value;

            if (phaseTasks.isNotEmpty) {
              final completedTasks = phaseTasks.where((task) => task.isCompleted).length;
              final totalTasks = phaseTasks.length;
              final progress = (completedTasks / totalTasks) * 100;
              phaseProgress[phase] = progress;
            }
          }

          return Right(phaseProgress);
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error calculating phase progress: $e'));
    }
  }

  /// Determine current phase based on task completion and dates
  Future<Either<Failure, String>> determineCurrentPhase(String fieldId, DateTime startDate) async {
    try {
      final tasksResult = await _taskRepository.getTasksByLandId(fieldId);

      return tasksResult.fold(
        (failure) => Left(failure),
        (tasks) {
          // Group tasks by phase
          final tasksByPhase = <String, List<TaskEntity>>{};
          for (final task in tasks) {
            final phase = _getPhaseFromTaskTitle(task.title);
            tasksByPhase.putIfAbsent(phase, () => []).add(task);
          }

          // Define phase order
          final phaseOrder = [
            'penyediaan_tanah',
            'penanaman',
            'pertumbuhan',
            'pembajaan_dan_penjagaan',
            'persediaan_tuaian',
            'siap_dituai',
          ];

          // Find the first incomplete phase
          for (final phase in phaseOrder) {
            final phaseTasks = tasksByPhase[phase] ?? [];

            if (phaseTasks.isEmpty) {
              continue; // Skip phases with no tasks
            }

            final completedTasks = phaseTasks.where((task) => task.isCompleted).length;
            final totalTasks = phaseTasks.length;

            // If phase has incomplete tasks, this is the current phase
            if (completedTasks < totalTasks) {
              return Right(phase);
            }
          }

          // If all phases are complete, return the last phase
          return Right('siap_dituai');
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error determining current phase: $e'));
    }
  }

  /// Calculate estimated harvest date based on current progress
  Future<Either<Failure, DateTime?>> calculateEstimatedHarvestDate(
    String fieldId,
    DateTime startDate,
  ) async {
    try {
      final progressResult = await calculateFieldProgress(fieldId);

      return progressResult.fold(
        (failure) => Left(failure),
        (progress) {
          // Estimate total duration (default 120 days for padi)
          const totalDays = 120;

          // Calculate elapsed days based on progress
          final elapsedDays = (progress / 100) * totalDays;

          // Calculate estimated harvest date
          final estimatedHarvestDate = startDate.add(Duration(days: totalDays.toInt()));

          return Right(estimatedHarvestDate);
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error calculating estimated harvest date: $e'));
    }
  }

  /// Calculate phase completion percentage for display
  double calculatePhaseCompletionPercentage(
    List<TaskEntity> phaseTasks,
    List<TaskEntity> allFieldTasks,
  ) {
    if (allFieldTasks.isEmpty) return 0.0;

    final completedPhaseTasks = phaseTasks.where((task) => task.isCompleted).length;
    final totalPhaseTasks = phaseTasks.length;

    if (totalPhaseTasks == 0) return 0.0;

    return (completedPhaseTasks / totalPhaseTasks) * 100;
  }

  /// Get next milestone based on current progress
  Future<Either<Failure, String>> getNextMilestone(String fieldId) async {
    try {
      final currentPhaseResult = await determineCurrentPhase(fieldId, DateTime.now());

      return currentPhaseResult.fold(
        (failure) => Left(failure),
        (currentPhase) {
          switch (currentPhase) {
            case 'penyediaan_tanah':
              return const Right('Selesaikan penyediaan tanah');
            case 'penanaman':
              return const Right('Mulakan penanaman benih');
            case 'pertumbuhan':
              return const Right('Monitor pertumbuhan tanaman');
            case 'pembajaan_dan_penjagaan':
              return const Right('Lakukan pembajaan kedua');
            case 'persediaan_tuaian':
              return const Right('Hentikan pengairan');
            case 'siap_dituai':
              return const Right('Tuai hasil');
            default:
              return const Right('Mulakan penyediaan tanah');
          }
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error getting next milestone: $e'));
    }
  }

  /// Get progress summary for dashboard display
  Future<Either<Failure, FieldProgressSummary>> getFieldProgressSummary(
    String fieldId,
    Sawah sawah,
  ) async {
    try {
      final progressResult = await calculateFieldProgress(fieldId);
      final phaseProgressResult = await calculatePhaseProgress(fieldId);
      final currentPhaseResult = await determineCurrentPhase(
        fieldId,
        sawah.startDate ?? DateTime.now(),
      );
      final harvestDateResult = await calculateEstimatedHarvestDate(
        fieldId,
        sawah.startDate ?? DateTime.now(),
      );
      final milestoneResult = await getNextMilestone(fieldId);

      return progressResult.fold(
        (failure) => Left(failure),
        (overallProgress) {
          return phaseProgressResult.fold(
            (failure) => Left(failure),
            (phaseProgress) {
              return currentPhaseResult.fold(
                (failure) => Left(failure),
                (currentPhase) {
                  return harvestDateResult.fold(
                    (failure) => Left(failure),
                    (estimatedHarvestDate) {
                      return milestoneResult.fold(
                        (failure) => Left(failure),
                        (nextMilestone) {
                          final summary = FieldProgressSummary(
                            fieldId: fieldId,
                            overallProgress: overallProgress,
                            phaseProgress: phaseProgress,
                            currentPhase: currentPhase,
                            estimatedHarvestDate: estimatedHarvestDate,
                            nextMilestone: nextMilestone,
                            isOnTrack: _isOnTrack(overallProgress, sawah.startDate),
                            daysUntilHarvest: estimatedHarvestDate != null
                                ? estimatedHarvestDate.difference(DateTime.now()).inDays
                                : null,
                          );

                          return Right(summary);
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error getting field progress summary: $e'));
    }
  }

  /// Helper method to determine phase from task title
  String _getPhaseFromTaskTitle(String taskTitle) {
    final title = taskTitle.toLowerCase();

    if (title.contains('bajak') || title.contains('bersih') || title.contains('rata')) {
      return 'penyediaan_tanah';
    } else if (title.contains('tanam') || title.contains('benih')) {
      return 'penanaman';
    } else if (title.contains('monitor') || title.contains('pertumbuhan')) {
      return 'pertumbuhan';
    } else if (title.contains('baja') || title.contains('rumpai') || title.contains('kawal')) {
      return 'pembajaan_dan_penjagaan';
    } else if (title.contains('hentikan') || title.contains('persediaan')) {
      return 'persediaan_tuaian';
    } else if (title.contains('tuai') || title.contains('hasil')) {
      return 'siap_dituai';
    }

    return 'penyediaan_tanah'; // Default phase
  }

  /// Check if field is on track based on progress and start date
  bool _isOnTrack(double progress, DateTime? startDate) {
    if (startDate == null) return true;

    final daysSinceStart = DateTime.now().difference(startDate).inDays;
    final expectedProgress = (daysSinceStart / 120) * 100; // 120 days total

    // Allow 10% tolerance
    return (progress - expectedProgress).abs() <= 10;
  }
}

/// Summary of field progress for dashboard display
class FieldProgressSummary {
  final String fieldId;
  final double overallProgress;
  final Map<String, double> phaseProgress;
  final String currentPhase;
  final DateTime? estimatedHarvestDate;
  final String nextMilestone;
  final bool isOnTrack;
  final int? daysUntilHarvest;

  const FieldProgressSummary({
    required this.fieldId,
    required this.overallProgress,
    required this.phaseProgress,
    required this.currentPhase,
    this.estimatedHarvestDate,
    required this.nextMilestone,
    required this.isOnTrack,
    this.daysUntilHarvest,
  });

  /// Get status color based on progress
  String get statusColor {
    if (overallProgress >= 80) {
      return '#10B981'; // Green
    } else if (overallProgress >= 50) {
      return '#3B82F6'; // Blue
    } else if (overallProgress >= 25) {
      return '#F59E0B'; // Orange
    } else {
      return '#6B7280'; // Gray
    }
  }

  /// Get track status text
  String get trackStatusText {
    if (isOnTrack) {
      return 'On Track';
    } else {
      return 'Behind Schedule';
    }
  }

  /// Get track status color
  String get trackStatusColor {
    return isOnTrack ? '#10B981' : '#EF4444';
  }

  /// Get harvest status text
  String get harvestStatusText {
    if (daysUntilHarvest == null) {
      return 'Not Estimated';
    } else if (daysUntilHarvest! < 0) {
      return 'Overdue';
    } else if (daysUntilHarvest! <= 7) {
      return 'Very Soon';
    } else if (daysUntilHarvest! <= 30) {
      return '${daysUntilHarvest! ~/ 7} weeks';
    } else {
      return '$daysUntilHarvest days';
    }
  }

  /// Get current phase display name
  String get currentPhaseDisplayName {
    switch (currentPhase) {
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
      default:
        return currentPhase;
    }
  }
}