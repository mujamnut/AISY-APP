import 'package:flutter/material.dart';
import '../controller/task_controller.dart';
import '../../../../data/repositories/task_repository_impl.dart' as domain_tasks;
import '../widgets/add_log_bottom_sheet.dart';
import '../widgets/task_card.dart';
import '../widgets/summary_chip.dart';
import '../models/task_item_data.dart';

class StaffTasksScreen extends StatefulWidget {
  const StaffTasksScreen({super.key});

  @override
  State<StaffTasksScreen> createState() => _StaffTasksScreenState();
}

class _StaffTasksScreenState extends State<StaffTasksScreen> {
  int _segmentIndex = 0; // 0: All, 1: Pending, 2: In Progress, 3: Completed
  late final TaskController _taskController;

  @override
  void initState() {
    super.initState();
    _taskController = TaskController();
    _taskController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    await _taskController.loadTasks();
  }

  List<TaskItemData> get _allTasks => _taskController.getAllTasks();

  List<TaskItemData> get _filteredTasks =>
      _taskController.getFilteredTasks(_segmentIndex);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadTasks,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryRow(),
                      const SizedBox(height: 16),
                      _buildFilters(),
                      const SizedBox(height: 12),
                      if (_taskController.isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (_filteredTasks.isEmpty)
                        const Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.task_outlined,
                                size: 64,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No tasks found',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ..._buildTaskCards(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTaskCards() {
    final List<Widget> items = [];
    for (final task in _taskController.tasks) {
      if (!_taskController.matchesFilter(task, _segmentIndex)) continue;
      final data = _taskController.mapTask(task);
      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TaskCard(
            data: data,
            supabaseStatus: task.status,
            onAction: data.status == TaskStatus.completed
                ? null
                : () async {
                    final repo = domain_tasks.TaskRepositoryImpl();
                    final result = await repo.updateTaskStatus(task.id, 'completed');
                    result.fold(
                      (failure) => ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed: ${failure.message}')),
                      ),
                      (_) async {
                        await _loadTasks();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Task marked as completed')),
                        );
                      },
                    );
                  },
            // Secondary action: add log
            onAddLog: () async {
              final res = await showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                builder: (context) => AddLogBottomSheet(landId: task.landId),
              );
              if (res == true && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Log berjaya ditambah')),
                );
              }
            },
          ),
        ),
      );
    }
    return items;
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 2,
        left: 16.0,
        right: 16.0,
        bottom: 4.0,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Tasks',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow() {
    if (_taskController.isLoading) {
      return Row(
        children: [
          Expanded(
            child: SummaryChip(title: 'Total', value: '...'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SummaryChip(title: 'In Progress', value: '...'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SummaryChip(title: 'Completed', value: '...'),
          ),
        ],
      );
    }

    int total = _allTasks.length;
    int inProgress = _allTasks
        .where((t) => t.status == TaskStatus.inProgress)
        .length;
    int completed = _allTasks
        .where((t) => t.status == TaskStatus.completed)
        .length;
    return Row(
      children: [
        Expanded(
          child: SummaryChip(title: 'Total', value: '$total'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SummaryChip(title: 'In Progress', value: '$inProgress'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SummaryChip(title: 'Completed', value: '$completed'),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    final labels = ['All', 'Pending', 'In Progress', 'Completed'];
    return Row(
      children: [
        for (int i = 0; i < labels.length; i++)
          Padding(
            padding: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 8),
            child: ChoiceChip(
              label: Text(labels[i]),
              selected: _segmentIndex == i,
              onSelected: (_) => setState(() => _segmentIndex = i),
              selectedColor: Colors.green[100],
            ),
          ),
      ],
    );
  }

  

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }
}
