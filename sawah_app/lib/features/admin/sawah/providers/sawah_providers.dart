import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sawah_app/data/repositories/season_repository.dart';
import 'package:sawah_app/data/repositories/task_repository_impl.dart';
import 'package:sawah_app/domain/entities/task_entity.dart';

// Start season for a land (field)
final startSeasonProvider = FutureProvider.family<bool, String>((ref, landId) async {
  return await SeasonRepository.startSeason(landId);
});

// Current progress for a land (0-100)
final landProgressProvider = FutureProvider.family<double, String>((ref, landId) async {
  return await SeasonRepository.getProgress(landId);
});

// Tasks for a land (phase optional)
final landTasksProvider = FutureProvider.family<List<TaskEntity>, String>((ref, landId) async {
  final repo = TaskRepositoryImpl();
  final result = await repo.getTasksByLandId(landId);
  return result.fold((l) => <TaskEntity>[], (r) => r);
});

