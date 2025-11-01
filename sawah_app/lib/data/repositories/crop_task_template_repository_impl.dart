import 'package:dartz/dartz.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/crop_task_template_entity.dart';
import '../../domain/repositories/crop_task_template_repository.dart';
import '../../domain/failures/failure.dart';
import '../models/crop_task_template_model.dart';

/// Implementation of Crop Task Template Repository
/// Implementasi repository untuk template task tanaman
class CropTaskTemplateRepositoryImpl implements CropTaskTemplateRepository {
  final SupabaseClient _supabaseClient;

  CropTaskTemplateRepositoryImpl(this._supabaseClient);

  @override
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getAllTemplates() async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('is_active', true)
          .order('crop_type', ascending: true)
          .order('sequence_order', ascending: true);

      final templates = (response as List)
          .map((data) => CropTaskTemplateModel.fromMap(data).toEntity())
          .toList();

      return Right(templates);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getTemplatesByCropType(
    String cropType,
  ) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('crop_type', cropType.toLowerCase())
          .eq('is_active', true)
          .order('sequence_order', ascending: true);

      final templates = (response as List)
          .map((data) => CropTaskTemplateModel.fromMap(data).toEntity())
          .toList();

      return Right(templates);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getTemplatesByCropTypeAndSeason(
    String cropType,
    String? season,
  ) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('crop_type', cropType.toLowerCase())
          .eq('is_active', true)
          .order('sequence_order', ascending: true);

      final list = (response as List);
      final seasonLower = season?.toLowerCase();
      final filtered = (seasonLower != null && seasonLower.isNotEmpty)
          ? list.where((e) {
              final s = (e['season'] ?? '').toString().toLowerCase();
              return s == seasonLower || s == 'semua';
            }).toList()
          : list;

      final templates = filtered
          .map((data) => CropTaskTemplateModel.fromMap(data).toEntity())
          .toList();

      return Right(templates);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CropTaskTemplateEntity>> getTemplateById(String id) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('id', id)
          .single();

      final template = CropTaskTemplateModel.fromMap(response).toEntity();
      return Right(template);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') {
        return Left(NotFoundFailure('Template tidak ditemui'));
      }
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CropTaskTemplateEntity>> createTemplate(
    CropTaskTemplateEntity template,
  ) async {
    try {
      final model = CropTaskTemplateModel.fromEntity(template);
      final response = await _supabaseClient
          .from('crop_task_templates')
          .insert(model.toMap()..['id'] = null) // Let database generate ID
          .select()
          .single();

      final createdTemplate = CropTaskTemplateModel.fromMap(response).toEntity();
      return Right(createdTemplate);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, CropTaskTemplateEntity>> updateTemplate(
    CropTaskTemplateEntity template,
  ) async {
    try {
      final model = CropTaskTemplateModel.fromEntity(template);
      final response = await _supabaseClient
          .from('crop_task_templates')
          .update(model.toMap())
          .eq('id', template.id)
          .select()
          .single();

      final updatedTemplate = CropTaskTemplateModel.fromMap(response).toEntity();
      return Right(updatedTemplate);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteTemplate(String id) async {
    try {
      await _supabaseClient
          .from('crop_task_templates')
          .update({'is_active': false, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', id);

      return const Right(null);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getTemplatesSortedBySequence(
    String cropType,
  ) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('crop_type', cropType.toLowerCase())
          .eq('is_active', true)
          .order('sequence_order', ascending: true);

      final templates = (response as List)
          .map((data) => CropTaskTemplateModel.fromMap(data).toEntity())
          .toList();

      return Right(templates);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> templateNameExists(
    String cropType,
    String taskName,
  ) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select('id')
          .eq('crop_type', cropType.toLowerCase())
          .eq('task_name', taskName)
          .eq('is_active', true)
          .maybeSingle();

      return Right(response != null);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<String>>> getAllCropTypes() async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select('crop_type')
          .eq('is_active', true);

      final cropTypes = (response as List)
          .map((data) => data['crop_type'] as String)
          .toSet()
          .toList();

      cropTypes.sort();
      return Right(cropTypes);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getHighPriorityTemplates(
    String cropType,
  ) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('crop_type', cropType.toLowerCase())
          .eq('is_active', true)
          .lte('priority_level', 2) // High priority: 1 or 2
          .order('priority_level', ascending: true)
          .order('sequence_order', ascending: true);

      final templates = (response as List)
          .map((data) => CropTaskTemplateModel.fromMap(data).toEntity())
          .toList();

      return Right(templates);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<CropTaskTemplateEntity>>> getImmediateTasks(
    String cropType,
  ) async {
    try {
      final response = await _supabaseClient
          .from('crop_task_templates')
          .select()
          .eq('crop_type', cropType.toLowerCase())
          .eq('is_active', true)
          .lte('days_after_planting', 7) // Within 7 days of planting
          .order('days_after_planting', ascending: true)
          .order('sequence_order', ascending: true);

      final templates = (response as List)
          .map((data) => CropTaskTemplateModel.fromMap(data).toEntity())
          .toList();

      return Right(templates);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> reorderTemplates(List<String> templateIdsInOrder) async {
    try {
      // Start a transaction by using RPC
      for (int i = 0; i < templateIdsInOrder.length; i++) {
        await _supabaseClient
            .from('crop_task_templates')
            .update({
              'sequence_order': i + 1,
              'updated_at': DateTime.now().toIso8601String()
            })
            .eq('id', templateIdsInOrder[i]);
      }

      return const Right(null);
    } on PostgrestException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return Left(UnexpectedFailure(e.toString()));
    }
  }
}
