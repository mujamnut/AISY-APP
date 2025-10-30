import 'package:dartz/dartz.dart';
import '../entities/crop_task_template_entity.dart';
import '../failures/failure.dart';

/// Repository interface for Crop Task Templates
/// Antara muka untuk repository template task berdasarkan tanaman
abstract class CropTaskTemplateRepository {
  /// Get all active templates
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getAllTemplates();

  /// Get templates by crop type
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getTemplatesByCropType(String cropType);

  /// Get templates by crop type and season
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getTemplatesByCropTypeAndSeason(
    String cropType,
    String? season,
  );

  /// Get template by ID
  Future<Either<Failure, CropTaskTemplateEntity>> getTemplateById(String id);

  /// Create new template
  Future<Either<Failure, CropTaskTemplateEntity>> createTemplate(CropTaskTemplateEntity template);

  /// Update template
  Future<Either<Failure, CropTaskTemplateEntity>> updateTemplate(CropTaskTemplateEntity template);

  /// Delete template (soft delete - set is_active to false)
  Future<Either<Failure, void>> deleteTemplate(String id);

  /// Get templates sorted by sequence order
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getTemplatesSortedBySequence(String cropType);

  /// Check if template name already exists for crop type
  Future<Either<Failure, bool>> templateNameExists(String cropType, String taskName);

  /// Get all crop types that have templates
  Future<Either<Failure, List<String>>> getAllCropTypes();

  /// Get high priority templates for a crop type
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getHighPriorityTemplates(String cropType);

  /// Get immediate tasks (tasks that appear within 7 days of planting)
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getImmediateTasks(String cropType);

  /// Reorder templates sequence
  Future<Either<Failure, void>> reorderTemplates(List<String> templateIdsInOrder);
}