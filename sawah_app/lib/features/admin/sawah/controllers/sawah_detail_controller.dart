import 'package:flutter/foundation.dart';

/// Lightweight controller for Sawah detail tabs
/// Provides minimal interface used by tabs (overview, tasks, map, activity)
class SawahDetailController extends ChangeNotifier {
  bool online = true;
  DateTime? lastUpdated;

  // Simple phased tasks structure used by TasksTab
  final Map<int, List<dynamic>> tasksByPhase = {
    1: const [],
    2: const [],
    3: const [],
    4: const [],
  };

  bool hasMore = false;

  Future<void> refresh() async {
    lastUpdated = DateTime.now();
    notifyListeners();
  }

  void loadMoreTasks() {
    // No-op placeholder; wire to repository if needed
    hasMore = false;
    notifyListeners();
  }
}

