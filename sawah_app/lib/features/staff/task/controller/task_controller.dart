import 'package:flutter/material.dart';
import '../../../../services/supabase_service.dart';
import '../../../admin/operations/data/tasks_repository.dart';
import '../../../admin/field_management/data/lands_repository.dart';
import '../../../../models/sawah.dart';
import '../models/task_item_data.dart';

class TaskController extends ChangeNotifier {
  List<TaskItem> _tasks = [];
  List<Sawah> _lands = [];
  bool _isLoading = true;
  String? _userRole;
  String? _userId;

  List<TaskItem> get tasks => _tasks;
  List<Sawah> get lands => _lands;
  bool get isLoading => _isLoading;
  String? get userRole => _userRole;
  String? get userId => _userId;

  Future<void> loadTasks() async {
    try {
      _setLoading(true);
      notifyListeners();

      final authUser = SupabaseService.currentUser;
      if (authUser == null) return;

      // Get user profile from public.users table
      final userProfile = await SupabaseService.fetchUserProfile(
        authUser.id,
        email: authUser.email,
      );
      if (userProfile == null) {
        print('User profile not found in public.users table');
        _setLoading(false);
        return;
      }

      _userId = userProfile['id'] as String;
      _userRole = userProfile['role'] as String? ?? 'staff';

      // Load tasks based on role
      final tasks = await TasksRepository.fetchAll();
      List<TaskItem> staffTasks;

      if (_userRole == 'admin') {
        // Admin can see all tasks
        staffTasks = tasks;
      } else {
        // Staff can see tasks assigned to them
        staffTasks = tasks.where((task) => task.assignedTo == _userId).toList();
      }

      // Load all lands for reference
      final lands = await LandsRepository.fetchAll();

      _tasks = staffTasks;
      _lands = lands;
      _setLoading(false);
    } catch (e) {
      print('Error loading staff tasks: $e');
      _setLoading(false);
    }
  }

  List<TaskItemData> getAllTasks() {
    return _tasks.map((task) {
      final land = _lands.firstWhere(
        (land) => land.id == task.landId,
        orElse: () => Sawah(
          id: 'unknown',
          nama: 'Unknown Land',
          createdAt: DateTime.now(),
          luasHektar: 0.0,
          lokasi: 'Unknown',
          disewakan: false,
          penyewa: null,
          hargaSewa: 0.0,
          userId: '',
        ),
      );

      return TaskItemData(
        title: task.title,
        plot: land.nama,
        dueLabel: task.dueDate != null
            ? _formatDueDate(task.dueDate!)
            : 'No due date',
        status: _getTaskStatus(task.status),
        color: _getTaskColor(task.status),
      );
    }).toList();
  }

  List<TaskItemData> getFilteredTasks(int segmentIndex) {
    final allTasks = getAllTasks();
    if (segmentIndex == 0) return allTasks; // All

    final byStatus = allTasks.where((t) {
      if (segmentIndex == 1) return t.status == TaskStatus.pending;
      if (segmentIndex == 2) return t.status == TaskStatus.inProgress;
      return t.status == TaskStatus.completed;
    });
    return byStatus.toList();
  }

  String _formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final taskDate = DateTime(date.year, date.month, date.day);

    if (taskDate == today) {
      return 'Today ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (taskDate == tomorrow) {
      return 'Tomorrow ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return '${days[date.weekday - 1]} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
  }

  TaskStatus _getTaskStatus(String status) {
    final s = status.trim().toLowerCase();
    if (s == 'completed') return TaskStatus.completed;
    if (s == 'in_progress' || s == 'in progress') return TaskStatus.inProgress;
    if (s == 'pending') return TaskStatus.pending;
    return TaskStatus.pending;
  }

  Color _getTaskColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green[100]!;
      case 'in_progress':
        return Colors.orange[100]!;
      case 'pending':
        return Colors.blue[100]!;
      default:
        return Colors.grey[100]!;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  bool canCreateTask() {
    return _userRole == 'admin';
  }

  @override
  void dispose() {
    super.dispose();
  }
}
