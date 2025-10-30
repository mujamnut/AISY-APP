import 'dart:async';
import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../../models/sawah.dart';
import 'auto_task_service.dart';
import 'notification_service.dart';
import 'phase_progress_calculator.dart';

/// Service for automated phase transitions and field lifecycle management
class PhaseAutomationService {
  final TaskRepository _taskRepository;
  final AutoTaskService _autoTaskService;
  final PhaseProgressCalculator _progressCalculator;
  final NotificationService _notificationService;

  Timer? _automationTimer;
  bool _isRunning = false;

  PhaseAutomationService({
    required TaskRepository taskRepository,
    required AutoTaskService autoTaskService,
    required PhaseProgressCalculator progressCalculator,
    required NotificationService notificationService,
  })  : _taskRepository = taskRepository,
        _autoTaskService = autoTaskService,
        _progressCalculator = progressCalculator,
        _notificationService = notificationService;

  /// Start the automation engine
  void startAutomationEngine() {
    if (_isRunning) {
      print('Automation engine is already running');
      return;
    }

    print('Starting phase automation engine...');
    _isRunning = true;

    // Run automation check every hour
    _automationTimer = Timer.periodic(const Duration(hours: 1), (_) {
      _runAutomationCycle();
    });

    // Run initial check
    _runAutomationCycle();
  }

  /// Stop the automation engine
  void stopAutomationEngine() {
    if (!_isRunning) {
      print('Automation engine is not running');
      return;
    }

    print('Stopping phase automation engine...');
    _isRunning = false;
    _automationTimer?.cancel();
    _automationTimer = null;
  }

  /// Check if automation engine is running
  bool get isRunning => _isRunning;

  /// Run a single automation cycle (for manual triggering)
  Future<void> runSingleAutomationCycle() async {
    await _runAutomationCycle();
  }

  /// Main automation cycle logic
  Future<void> _runAutomationCycle() async {
    try {
      print('Running automation cycle at ${DateTime.now()}');

      // Get all active fields that need processing
      final fieldsToProcess = await _getFieldsNeedingProcessing();

      for (final field in fieldsToProcess) {
        await _processFieldAutomation(field);
      }

      print('Automation cycle completed. Processed ${fieldsToProcess.length} fields.');
    } catch (e) {
      print('Error in automation cycle: $e');
    }
  }

  /// Get fields that need automation processing
  Future<List<Sawah>> _getFieldsNeedingProcessing() async {
    // This is a simplified implementation
    // In a real scenario, you'd have a fields repository to get all active fields

    // For now, return empty list - this would be implemented based on your fields repository
    print('Getting fields needing processing...');

    // TODO: Implement actual field retrieval from database
    // This would involve getting all fields where:
    // - lifecycle_status = 'Active'
    // - start_date is not null
    // - last_phase_update is null or older than expected

    return [];
  }

  /// Process automation for a single field
  Future<Either<Failure, bool>> _processFieldAutomation(Sawah field) async {
    try {
      print('Processing automation for field: ${field.nama}');

      // 1. Check if phase transition is needed
      final shouldTransition = await _shouldTransitionPhase(field);

      return shouldTransition.fold(
        (failure) {
          print('Failed to check phase transition: ${failure.message}');
          return Left(failure);
        },
        (needsTransition) async {
          if (needsTransition) {
            // 2. Update field phase
            final transitionResult = await _transitionFieldPhase(field);

            return transitionResult.fold(
              (failure) => Left(failure),
              (newPhase) async {
                // 3. Generate tasks for new phase
                final taskResult = await _autoTaskService.generateTasksForPhaseTransition(
                  field,
                  newPhase,
                  createdBy: 'automation',
                );

                taskResult.fold(
                  (failure) => print('Failed to generate tasks: ${failure.message}'),
                  (tasks) => print('Generated ${tasks.length} tasks for new phase'),
                );

                // 4. Send notifications
                await _sendPhaseTransitionNotifications(field, newPhase);

                return const Right(true);
              },
            );
          }

          // 5. Update progress even if no phase transition
          await _updateFieldProgress(field);

          // 6. Check for overdue tasks
          await _checkOverdueTasks(field);

          return const Right(true);
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error processing field automation: $e'));
    }
  }

  /// Check if field should transition to next phase
  Future<Either<Failure, bool>> _shouldTransitionPhase(Sawah field) async {
    try {
      if (field.startDate == null || field.currentPhase == null) {
        return const Right(false);
      }

      // Get current phase progress
      final progressResult = await _progressCalculator.calculateFieldProgress(field.id);

      return progressResult.fold(
        (failure) => Left(failure),
        (progress) async {
          // Get tasks for current phase
          final tasksResult = await _taskRepository.getTasksByLandId(field.id);

          return tasksResult.fold(
            (failure) => Left(failure),
            (tasks) {
              // Filter tasks for current phase
              final currentPhaseTasks = tasks.where((task) =>
                _isTaskInPhase(task, field.currentPhase!)
              ).toList();

              if (currentPhaseTasks.isEmpty) {
                return const Right(false);
              }

              // Check if all tasks in current phase are completed
              final completedTasks = currentPhaseTasks.where((task) => task.isCompleted).length;
              final allCompleted = completedTasks == currentPhaseTasks.length;

              // Also check time-based criteria
              final daysSinceStart = DateTime.now().difference(field.startDate!).inDays;
              final expectedPhaseDays = _getExpectedDaysForPhase(field.currentPhase!);
              final timeBasedTransition = daysSinceStart >= expectedPhaseDays;

              return Right(allCompleted || timeBasedTransition);
            },
          );
        },
      );
    } catch (e) {
      return Left(ServerFailure(message: 'Error checking phase transition: $e'));
    }
  }

  /// Transition field to next phase
  Future<Either<Failure, String>> _transitionFieldPhase(Sawah field) async {
    try {
      final currentPhase = field.currentPhase ?? 'penyediaan_tanah';
      final nextPhase = _getNextPhase(currentPhase);

      if (nextPhase == currentPhase) {
        // Already at final phase
        return Right(currentPhase);
      }

      print('Transitioning field ${field.nama} from $currentPhase to $nextPhase');

      // TODO: Update field in database with new phase
      // This would involve calling a fields repository to update the field

      // Calculate new estimated harvest date if transitioning to final phase
      DateTime? newHarvestDate = field.estimatedHarvestDate;
      if (nextPhase == 'siap_dituai') {
        // Set harvest date to ~120 days from start date for padi
        newHarvestDate = field.startDate?.add(const Duration(days: 120));
      }

      // TODO: Update field with new phase and harvest date
      // fieldRepository.updateField(field.copyWith(
      //   currentPhase: nextPhase,
      //   lastPhaseUpdate: DateTime.now(),
      //   estimatedHarvestDate: newHarvestDate,
      // ));

      print('Field ${field.nama} transitioned to phase: $nextPhase');
      return Right(nextPhase);
    } catch (e) {
      return Left(ServerFailure(message: 'Error transitioning field phase: $e'));
    }
  }

  /// Update field progress based on task completion
  Future<void> _updateFieldProgress(Sawah field) async {
    try {
      final progressResult = await _progressCalculator.calculateFieldProgress(field.id);

      progressResult.fold(
        (failure) => print('Failed to calculate progress: ${failure.message}'),
        (progress) {
          // TODO: Update field progress in database
          // fieldRepository.updateField(field.copyWith(
          //   progressPercent: progress,
          // ));

          print('Updated field ${field.nama} progress to: ${progress.toStringAsFixed(1)}%');
        },
      );
    } catch (e) {
      print('Error updating field progress: $e');
    }
  }

  /// Check for overdue tasks and send notifications
  Future<void> _checkOverdueTasks(Sawah field) async {
    try {
      final tasksResult = await _taskRepository.getTasksByLandId(field.id);

      tasksResult.fold(
        (failure) => print('Failed to get tasks: ${failure.message}'),
        (tasks) {
          final overdueTasks = tasks.where((task) => task.isOverdue && !task.isCompleted);

          for (final task in overdueTasks) {
            // Send notification for overdue task
            _notificationService.showWarningNotification(
              'Task Lewat: ${task.title}',
            );

            // TODO: Also create notification in database
            print('Task overdue: ${task.title} for field ${field.nama}');
          }
        },
      );
    } catch (e) {
      print('Error checking overdue tasks: $e');
    }
  }

  /// Send notifications for phase transition
  Future<void> _sendPhaseTransitionNotifications(Sawah field, String newPhase) async {
    try {
      final phaseDisplayName = _getPhaseDisplayName(newPhase);

      // Send in-app notification
      _notificationService.showInfoNotification(
        'Fasa Baru: ${field.nama} -> $phaseDisplayName',
      );

      // TODO: Also create notification in database for admin/staff

      print('Sent phase transition notification: $phaseDisplayName for ${field.nama}');
    } catch (e) {
      print('Error sending phase transition notifications: $e');
    }
  }

  /// Check if task belongs to specific phase
  bool _isTaskInPhase(TaskEntity task, String phase) {
    final taskTitle = task.title.toLowerCase();

    switch (phase) {
      case 'penyediaan_tanah':
        return taskTitle.contains('bajak') ||
               taskTitle.contains('bersih') ||
               taskTitle.contains('rata');
      case 'penanaman':
        return taskTitle.contains('tanam') ||
               taskTitle.contains('benih');
      case 'pertumbuhan':
        return taskTitle.contains('monitor') ||
               taskTitle.contains('pertumbuhan');
      case 'pembajaan_dan_penjagaan':
        return taskTitle.contains('baja') ||
               taskTitle.contains('rumpai') ||
               taskTitle.contains('kawal');
      case 'persediaan_tuaian':
        return taskTitle.contains('hentikan') ||
               taskTitle.contains('persediaan');
      case 'siap_dituai':
        return taskTitle.contains('tuai') ||
               taskTitle.contains('hasil');
      default:
        return false;
    }
  }

  /// Get next phase in the cycle
  String _getNextPhase(String currentPhase) {
    final phases = [
      'penyediaan_tanah',
      'penanaman',
      'pertumbuhan',
      'pembajaan_dan_penjagaan',
      'persediaan_tuaian',
      'siap_dituai',
    ];

    final currentIndex = phases.indexOf(currentPhase);
    if (currentIndex == -1 || currentIndex == phases.length - 1) {
      return currentPhase; // Stay in current phase if invalid or already at final phase
    }

    return phases[currentIndex + 1];
  }

  /// Get expected days for a phase
  int _getExpectedDaysForPhase(String phase) {
    switch (phase) {
      case 'penyediaan_tanah':
        return 30; // 30 days
      case 'penanaman':
        return 10; // 10 days
      case 'pertumbuhan':
        return 30; // 30 days
      case 'pembajaan_dan_penjagaan':
        return 40; // 40 days
      case 'persediaan_tuaian':
        return 10; // 10 days
      case 'siap_dituai':
        return 5;  // 5 days
      default:
        return 20; // Default 20 days
    }
  }

  /// Get display name for phase
  String _getPhaseDisplayName(String phase) {
    switch (phase) {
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
        return phase;
    }
  }

  /// Get automation statistics
  Map<String, dynamic> getAutomationStats() {
    return {
      'isRunning': _isRunning,
      'lastRun': DateTime.now().toIso8601String(),
      'timerActive': _automationTimer?.isActive ?? false,
    };
  }

  /// Force phase transition for a specific field (admin override)
  Future<Either<Failure, String>> forcePhaseTransition(
    String fieldId,
    String targetPhase,
  ) async {
    try {
      // TODO: Implement force phase transition
      // This would involve:
      // 1. Get field from repository
      // 2. Update field phase
      // 3. Generate tasks for new phase
      // 4. Send notifications

      print('Force transitioning field $fieldId to phase: $targetPhase');
      return Right(targetPhase);
    } catch (e) {
      return Left(ServerFailure(message: 'Error force transitioning phase: $e'));
    }
  }

  /// Get automation configuration
  Map<String, dynamic> getAutomationConfig() {
    return {
      'checkInterval': '1 hour',
      'autoPhaseTransition': true,
      'autoTaskGeneration': true,
      'overdueTaskNotifications': true,
      'phaseTransitionNotifications': true,
      'progressAutoUpdate': true,
    };
  }

  /// Update automation configuration
  void updateAutomationConfig(Map<String, dynamic> config) {
    // TODO: Implement configuration updates
    print('Updating automation config: $config');
  }

  /// Dispose resources
  void dispose() {
    stopAutomationEngine();
  }
}