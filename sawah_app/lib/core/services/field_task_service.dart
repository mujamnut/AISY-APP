import 'package:dartz/dartz.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/crop_task_template_entity.dart';
import '../../domain/entities/enhanced_field_task_entity.dart' as tasks;
import '../../domain/entities/field_growth_stage_entity.dart';
import '../../domain/entities/land_entity.dart';
import '../../domain/failures/failure.dart';
import '../../domain/repositories/crop_task_template_repository.dart';
import '../../data/models/land_model.dart';
import '../utils/logger.dart';

/// Service untuk mengautomasikan pengurusan task sawah
class FieldTaskService {
  final SupabaseClient _supabaseClient;
  final CropTaskTemplateRepository _templateRepository;

  FieldTaskService(
    this._supabaseClient,
    this._templateRepository,
  );

  /// Generate tasks automatically for a field based on crop type
  Future<Either<Failure, List<tasks.EnhancedFieldTaskEntity>>> generateTasksForField(
    String landId,
    String cropType,
    String? createdBy,
  ) async {
    try {
      Logger.info('Generating tasks for field $landId with crop type: $cropType');

      // Get templates for this crop type
      final templatesResult = await _templateRepository.getTemplatesByCropType(cropType);

      if (templatesResult.isLeft()) {
        return Left(templatesResult.fold((l) => l, (r) => throw Exception()));
      }

      final templates = templatesResult.fold((l) => throw Exception(), (r) => r);
      final generatedTasks = <tasks.EnhancedFieldTaskEntity>[];

      // Get field info to determine planting date and staff assignment
      final field = await _getFieldInfo(landId);
      if (field == null) {
        return Left(ServerFailure('Gagal mendapatkan maklumat sawah'));
      }
      final plantingDate = DateTime.now(); // Assume planting starts today
      final assignedStaffId = field.assignedStaffName; // Get from field assignment

      // Generate tasks based on templates
      for (final template in templates) {
        final task = await _createTaskFromTemplate(
          template,
          landId,
          plantingDate,
          assignedStaffId,
          createdBy,
        );

        if (task != null) {
          generatedTasks.add(task);
        }
      }

      // Sort tasks by sequence order
      generatedTasks.sort((a, b) => a.sequenceOrder.compareTo(b.sequenceOrder));

      // Set up dependencies between tasks
      final tasksWithDependencies = _setupTaskDependencies(generatedTasks);

      // Save tasks to database
      final savedTasks = await _saveTasks(tasksWithDependencies);

      Logger.info('Successfully generated ${savedTasks.length} tasks for field $landId');
      return Right(savedTasks);

    } catch (e) {
      Logger.error('Error generating tasks for field $landId: $e');
      return Left(ServerFailure('Gagal menjana task: $e'));
    }
  }

  /// Update field growth stage based on completed tasks
  Future<Either<Failure, FieldGrowthStageEntity>> updateFieldGrowthStage(
    String landId,
  ) async {
    try {
      Logger.info('Updating growth stage for field $landId');

      // Calculate field progress based on tasks
      final progressResult = await calculateFieldProgress(landId);
      if (progressResult.isLeft()) {
        return Left(progressResult.fold((l) => l, (r) => throw Exception()));
      }

      final progressPercentage = progressResult.fold((l) => throw Exception(), (r) => r);
      final progressInt = progressPercentage.round();

      // Get current field info
      final field = await _getFieldInfo(landId);
      if (field == null) {
        return Left(ServerFailure('Gagal mendapatkan maklumat sawah'));
      }

      // Determine new growth stage based on progress and crop type
      final newStage = _determineGrowthStage(field.cropType ?? 'unknown', progressPercentage);

      // Calculate estimated harvest date
      final estimatedHarvestDate = _calculateEstimatedHarvestDate(field.cropType ?? 'unknown');

      // Update or create growth stage record
      final updatedStage = await _updateGrowthStageRecord(
        landId,
        field.cropType ?? 'unknown',
        newStage, progressInt,
        estimatedHarvestDate,
      );

      Logger.info('Updated growth stage to $newStage for field $landId');
      return Right(updatedStage);

    } catch (e) {
      Logger.error('Error updating growth stage for field $landId: $e');
      return Left(ServerFailure('Gagal mengemas kini pertumbuhan sawah: $e'));
    }
  }

  /// Auto-assign tasks to responsible staff
  Future<Either<Failure, void>> assignTaskToStaff(String taskId, String staffId) async {
    try {
      Logger.info('Assigning task $taskId to staff $staffId');

      await _supabaseClient
          .from('tasks')
          .update({
            'assigned_to': staffId,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', taskId);

      Logger.info('Successfully assigned task $taskId to staff $staffId');
      return const Right(null);

    } catch (e) {
      Logger.error('Error assigning task $taskId to staff $staffId: $e');
      return Left(ServerFailure('Gagal menetapkan task: $e'));
    }
  }

  /// Check for overdue tasks and send notifications
  Future<Either<Failure, List<tasks.EnhancedFieldTaskEntity>>> checkOverdueTasks() async {
    try {
      Logger.info('Checking for overdue tasks');

      final response = await _supabaseClient
          .from('tasks')
          .select()
          .lt('due_date', DateTime.now().toIso8601String())
          .neq('status', 'completed')
          .neq('status', 'cancelled')
          .order('due_date', ascending: true);

      final overdueTasks = (response as List)
          .map((data) => _mapToEnhancedTask(data))
          .where((task) => task.isOverdue)
          .toList();

      Logger.info('Found ${overdueTasks.length} overdue tasks');

      // TODO: Send notifications to relevant staff
      await _sendOverdueTaskNotifications(overdueTasks);

      return Right(overdueTasks);

    } catch (e) {
      Logger.error('Error checking overdue tasks: $e');
      return Left(ServerFailure('Gagal menyemak task lewat: $e'));
    }
  }

  /// Calculate field completion percentage
  Future<Either<Failure, double>> calculateFieldProgress(String landId) async {
    try {
      final response = await _supabaseClient
          .from('field_task_summary')
          .select('completion_percentage')
          .eq('land_id', landId)
          .single();

      final progress = response['completion_percentage'] as double? ?? 0.0;
      return Right(progress);

    } catch (e) {
      Logger.error('Error calculating field progress for $landId: $e');
      return Left(ServerFailure('Gagal mengira progress sawah: $e'));
    }
  }

  /// Trigger dependent tasks when a task is completed
  Future<Either<Failure, List<tasks.EnhancedFieldTaskEntity>>> triggerDependentTasks(
    String completedTaskId,
  ) async {
    try {
      Logger.info('Triggering dependent tasks for completed task: $completedTaskId');

      // Find tasks that depend on this completed task
      final response = await _supabaseClient
          .from('tasks')
          .select()
          .eq('depends_on', completedTaskId)
          .eq('status', 'on_hold');

      final dependentTasks = (response as List)
          .map((data) => _mapToEnhancedTask(data))
          .toList();

      // Update status of dependent tasks to assigned
      for (final task in dependentTasks) {
        await _supabaseClient
            .from('tasks')
            .update({
              'status': 'assigned',
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', task.id);
      }

      Logger.info('Triggered ${dependentTasks.length} dependent tasks');
      return Right(dependentTasks);

    } catch (e) {
      Logger.error('Error triggering dependent tasks: $e');
      return Left(ServerFailure('Gagal mencetuskan task bergantung: $e'));
    }
  }

  // Private helper methods

  Future<LandEntity?> _getFieldInfo(String landId) async {
    try {
      final response = await _supabaseClient
          .from('lands')
          .select()
          .eq('id', landId)
          .single();

      return LandModel.fromMap(response).toEntity();
    } catch (e) {
      Logger.error('Error getting field info for $landId: $e');
      return null;
    }
  }

  tasks.EnhancedFieldTaskEntity? _createTaskFromTemplate(
    CropTaskTemplateEntity template,
    String landId,
    DateTime plantingDate,
    String? assignedStaffId,
    String? createdBy,
  ) {
    try {
      final dueDate = template.calculateDueDate(plantingDate);
      final now = DateTime.now();

      return tasks.EnhancedFieldTaskEntity(
        id: '', // Will be generated by database
        landId: landId,
        templateId: template.id,
        taskName: template.taskName,
        taskDescription: template.taskDescription,
        status: tasks.TaskStatus.assigned,
        assignedTo: assignedStaffId,
        createdDate: now,
        dueDate: dueDate,
        sequenceOrder: template.sequenceOrder,
        estimatedDuration: template.estimatedDuration,
        priorityLevel: template.priorityLevel,
        autoGenerated: true,
      );
    } catch (e) {
      Logger.error('Error creating task from template: $e');
      return null;
    }
  }

  List<tasks.EnhancedFieldTaskEntity> _setupTaskDependencies(
    List<tasks.EnhancedFieldTaskEntity> taskList,
  ) {
    // Set up simple sequential dependencies
    // Each task depends on the previous one in sequence
    for (int i = 1; i < taskList.length; i++) {
      taskList[i] = taskList[i - 1].copyWith(dependsOn: taskList[i - 1].id);
    }
    return taskList;
  }

  Future<List<tasks.EnhancedFieldTaskEntity>> _saveTasks(
    List<tasks.EnhancedFieldTaskEntity> taskList,
  ) async {
    final savedTasks = <tasks.EnhancedFieldTaskEntity>[];

    for (final task in taskList) {
      try {
        final taskMap = _enhancedTaskToMap(task);
        taskMap.remove('id'); // Let database generate ID

        final response = await _supabaseClient
            .from('tasks')
            .insert(taskMap)
            .select()
            .single();

        final savedTask = _mapToEnhancedTask(response);
        savedTasks.add(savedTask);
      } catch (e) {
        Logger.error('Error saving task ${task.taskName}: $e');
      }
    }

    // Update dependencies now that we have IDs
    for (int i = 1; i < savedTasks.length; i++) {
      try {
        await _supabaseClient
            .from('tasks')
            .update({'depends_on': savedTasks[i - 1].id})
            .eq('id', savedTasks[i].id);

        savedTasks[i] = savedTasks[i].copyWith(dependsOn: savedTasks[i - 1].id);
      } catch (e) {
        Logger.error('Error updating dependency for task ${savedTasks[i].id}: $e');
      }
    }

    return savedTasks;
  }

  String _determineGrowthStage(String cropType, double progressPercentage) {
    final stages = FieldGrowthStageEntity.getStagesForCropType(cropType);

    if (progressPercentage >= 100) {
      return stages.last;
    }

    final stageIndex = ((progressPercentage / 100) * (stages.length - 1)).floor();
    return stages[stageIndex.clamp(0, stages.length - 1)];
  }

  DateTime? _calculateEstimatedHarvestDate(String cropType) {
    final now = DateTime.now();
    switch (cropType.toLowerCase()) {
      case 'padi':
        return now.add(const Duration(days: 90));
      case 'jagung':
        return now.add(const Duration(days: 75));
      case 'sayur':
        return now.add(const Duration(days: 30));
      default:
        return now.add(const Duration(days: 60));
    }
  }

  Future<FieldGrowthStageEntity> _updateGrowthStageRecord(
    String landId,
    String cropType,
    String stage,
    int progress,
    DateTime? harvestDate,
  ) async {
    final now = DateTime.now();

    // Try to update existing record
    try {
      final response = await _supabaseClient
          .from('field_growth_stages')
          .update({
            'current_stage': stage,
            'total_progress_percentage': progress,
            'estimated_harvest_date': harvestDate?.toIso8601String(),
            'updated_at': now.toIso8601String(),
          })
          .eq('land_id', landId)
          .select()
          .single();

      return FieldGrowthStageEntity.fromMap(response);
    } catch (e) {
      // Create new record if update fails
      final newRecord = {
        'land_id': landId,
        'crop_type': cropType,
        'current_stage': stage,
        'stage_start_date': now.toIso8601String(),
        'estimated_harvest_date': harvestDate?.toIso8601String(),
        'total_progress_percentage': progress,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      final response = await _supabaseClient
          .from('field_growth_stages')
          .insert(newRecord)
          .select()
          .single();

      return FieldGrowthStageEntity.fromMap(response);
    }
  }

  Future<void> _sendOverdueTaskNotifications(
    List<tasks.EnhancedFieldTaskEntity> overdueTasks,
  ) async {
    // TODO: Implement notification system
    // This could include:
    // - Push notifications to mobile apps
    // - Email notifications to staff
    // - In-app notifications
    for (final task in overdueTasks) {
      Logger.info('Overdue task: ${task.taskName} for field ${task.landId}');
    }
  }

  tasks.EnhancedFieldTaskEntity _mapToEnhancedTask(Map<String, dynamic> data) {
    return tasks.EnhancedFieldTaskEntity(
      id: data['id'],
      landId: data['land_id'],
      templateId: data['template_id'],
      taskName: data['task_name'],
      taskDescription: data['task_description'],
      status: _taskStatusFromDb(data['status'] as String?),
      assignedTo: data['assigned_to'],
      createdDate: DateTime.parse(data['created_date']),
      dueDate: data['due_date'] != null ? DateTime.parse(data['due_date']) : null,
      completedDate: data['completed_date'] != null ? DateTime.parse(data['completed_date']) : null,
      startedAt: data['started_at'] != null ? DateTime.parse(data['started_at']) : null,
      sequenceOrder: data['sequence_order'] ?? 1,
      dependsOn: data['depends_on'],
      estimatedDuration: data['estimated_duration'] ?? 1,
      actualDuration: data['actual_duration'],
      notes: data['notes'],
      photoEvidence: List<String>.from(data['photo_evidence'] ?? []),
      locationCoordinates: data['location_coordinates'] != null
          ? Map<String, double>.from(data['location_coordinates'])
          : null,
      priorityLevel: data['priority_level'] ?? 1,
      weatherCondition: data['weather_condition'],
      completionNotes: data['completion_notes'],
      reviewedBy: data['reviewed_by'],
      reviewedAt: data['reviewed_at'] != null ? DateTime.parse(data['reviewed_at']) : null,
      qualityRating: data['quality_rating'],
      autoGenerated: data['auto_generated'] ?? false,
      isRecurring: data['is_recurring'] ?? false,
      recurringInterval: data['recurring_interval'],
      nextDueDate: data['next_due_date'] != null ? DateTime.parse(data['next_due_date']) : null,
    );
  }

  Map<String, dynamic> _enhancedTaskToMap(tasks.EnhancedFieldTaskEntity task) {
    return {
      'land_id': task.landId,
      'template_id': task.templateId,
      'task_name': task.taskName,
      'task_description': task.taskDescription,
      'status': _taskStatusToDb(task.status),
      'assigned_to': task.assignedTo,
      'created_date': task.createdDate.toIso8601String(),
      'due_date': task.dueDate?.toIso8601String(),
      'completed_date': task.completedDate?.toIso8601String(),
      'started_at': task.startedAt?.toIso8601String(),
      'sequence_order': task.sequenceOrder,
      'depends_on': task.dependsOn,
      'estimated_duration': task.estimatedDuration,
      'actual_duration': task.actualDuration,
      'notes': task.notes,
      'photo_evidence': task.photoEvidence,
      'location_coordinates': task.locationCoordinates,
      'priority_level': task.priorityLevel,
      'weather_condition': task.weatherCondition,
      'completion_notes': task.completionNotes,
      'reviewed_by': task.reviewedBy,
      'reviewed_at': task.reviewedAt?.toIso8601String(),
      'quality_rating': task.qualityRating,
      'auto_generated': task.autoGenerated,
      'is_recurring': task.isRecurring,
      'recurring_interval': task.recurringInterval,
      'next_due_date': task.nextDueDate?.toIso8601String(),
    };
  }

  // Local mapping helpers to avoid cross-module enum static usage issues
  tasks.TaskStatus _taskStatusFromDb(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'draft':
      case 'draf':
        return tasks.TaskStatus.draft;
      case 'assigned':
      case 'ditugaskan':
        return tasks.TaskStatus.assigned;
      case 'in_progress':
      case 'inprogress':
        return tasks.TaskStatus.inProgress;
      case 'review':
      case 'semakan':
        return tasks.TaskStatus.review;
      case 'completed':
      case 'selesai':
        return tasks.TaskStatus.completed;
      case 'rejected':
      case 'ditolak':
        return tasks.TaskStatus.rejected;
      case 'cancelled':
      case 'dibatalkan':
        return tasks.TaskStatus.cancelled;
      case 'on_hold':
      case 'onhold':
      case 'ditangguhkan':
        return tasks.TaskStatus.onHold;
      default:
        return tasks.TaskStatus.draft;
    }
  }

  String _taskStatusToDb(tasks.TaskStatus status) {
    switch (status) {
      case tasks.TaskStatus.draft:
        return 'draft';
      case tasks.TaskStatus.assigned:
        return 'assigned';
      case tasks.TaskStatus.inProgress:
        return 'in_progress';
      case tasks.TaskStatus.review:
        return 'review';
      case tasks.TaskStatus.completed:
        return 'completed';
      case tasks.TaskStatus.rejected:
        return 'rejected';
      case tasks.TaskStatus.cancelled:
        return 'cancelled';
        case tasks.TaskStatus.onHold:
          return 'on_hold';
      }
  }
}

// Extension method for copying tasks.EnhancedFieldTaskEntity
extension EnhancedFieldTaskEntityCopy on tasks.EnhancedFieldTaskEntity {
  tasks.EnhancedFieldTaskEntity copyWith({
    String? id,
    String? landId,
    String? templateId,
    String? taskName,
    String? taskDescription,
    tasks.TaskStatus? status,
    String? assignedTo,
    DateTime? createdDate,
    DateTime? dueDate,
    DateTime? completedDate,
    DateTime? startedAt,
    int? sequenceOrder,
    String? dependsOn,
    int? estimatedDuration,
    int? actualDuration,
    String? notes,
    List<String>? photoEvidence,
    Map<String, double>? locationCoordinates,
    int? priorityLevel,
    String? weatherCondition,
    String? completionNotes,
    String? reviewedBy,
    DateTime? reviewedAt,
    int? qualityRating,
    bool? autoGenerated,
    bool? isRecurring,
    int? recurringInterval,
    DateTime? nextDueDate,
  }) {
    return tasks.EnhancedFieldTaskEntity(
      id: id ?? this.id,
      landId: landId ?? this.landId,
      templateId: templateId ?? this.templateId,
      taskName: taskName ?? this.taskName,
      taskDescription: taskDescription ?? this.taskDescription,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      createdDate: createdDate ?? this.createdDate,
      dueDate: dueDate ?? this.dueDate,
      completedDate: completedDate ?? this.completedDate,
      startedAt: startedAt ?? this.startedAt,
      sequenceOrder: sequenceOrder ?? this.sequenceOrder,
      dependsOn: dependsOn ?? this.dependsOn,
      estimatedDuration: estimatedDuration ?? this.estimatedDuration,
      actualDuration: actualDuration ?? this.actualDuration,
      notes: notes ?? this.notes,
      photoEvidence: photoEvidence ?? this.photoEvidence,
      locationCoordinates: locationCoordinates ?? this.locationCoordinates,
      priorityLevel: priorityLevel ?? this.priorityLevel,
      weatherCondition: weatherCondition ?? this.weatherCondition,
      completionNotes: completionNotes ?? this.completionNotes,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      qualityRating: qualityRating ?? this.qualityRating,
      autoGenerated: autoGenerated ?? this.autoGenerated,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringInterval: recurringInterval ?? this.recurringInterval,
      nextDueDate: nextDueDate ?? this.nextDueDate,
    );
  }
}







