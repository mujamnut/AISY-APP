import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/task_entity.dart';
import '../providers/admin_providers.dart' hide allTasksProvider;
import 'providers/operations_providers.dart';
import 'widgets/add_task_dialog.dart';
import 'widgets/edit_task_dialog.dart';
import 'widgets/delete_task_dialog.dart';

/// Operations Screen - Task Management for Admin
/// Clean Architecture with Shadcn style
class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key});

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(allTasksProvider);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Operasi & Tugasan',
          style: TextStyle(
            color: AppTheme.textPrimaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const HugeIcon(
              icon: HugeIcons.strokeRoundedAdd01,
              color: AppTheme.accentColor,
              size: 24,
            ),
            onPressed: () {
              _showAddTaskDialog();
            },
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.accentColor,
          unselectedLabelColor: AppTheme.textSecondaryColor,
          indicatorColor: AppTheme.accentColor,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Pending'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          _buildSearchBar(),

          // Tasks List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(allTasksProvider);
                await Future.delayed(const Duration(milliseconds: 500));
              },
              color: AppTheme.accentColor,
              child: TabBarView(
                controller: _tabController,
                children: [
                  // All Tasks
                  tasksAsync.when(
                    data: (tasks) => _buildTasksList(context, tasks),
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
                      ),
                    ),
                    error: (error, stack) => _buildErrorState(error.toString()),
                  ),

                  // Pending Tasks
                  tasksAsync.when(
                    data: (tasks) {
                      final pending = tasks.where((t) => t.isPending).toList();
                      return _buildTasksList(context, pending);
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
                      ),
                    ),
                    error: (error, stack) => _buildErrorState(error.toString()),
                  ),

                  // Completed Tasks
                  tasksAsync.when(
                    data: (tasks) {
                      final completed = tasks.where((t) => t.isCompleted).toList();
                      return _buildTasksList(context, completed);
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(AppTheme.accentColor),
                      ),
                    ),
                    error: (error, stack) => _buildErrorState(error.toString()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Cari tugasan...',
          hintStyle: TextStyle(color: AppTheme.textSecondaryColor),
          prefixIcon: const HugeIcon(
            icon: HugeIcons.strokeRoundedSearch01,
            color: AppTheme.textSecondaryColor,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const HugeIcon(
                    icon: HugeIcons.strokeRoundedCancel01,
                    color: AppTheme.textSecondaryColor,
                    size: 20,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          filled: true,
          fillColor: AppTheme.cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.borderColor.withValues(alpha: 0.5),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: AppTheme.borderColor.withValues(alpha: 0.5),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppTheme.accentColor,
              width: 2,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildTasksList(BuildContext context, List<TaskEntity> tasks) {
    // Filter by search
    var filteredTasks = tasks.where((task) {
      return _searchController.text.isEmpty ||
          task.title.toLowerCase().contains(_searchController.text.toLowerCase());
    }).toList();

    if (filteredTasks.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: filteredTasks.length,
      itemBuilder: (context, index) {
        final task = filteredTasks[index];
        return _buildTaskCard(context, task, index)
            .animate()
            .fadeIn(duration: 300.ms, delay: (50 * index).ms)
            .slideX(begin: 0.1, end: 0);
      },
    );
  }

  Widget _buildTaskCard(BuildContext context, TaskEntity task, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.borderColor.withValues(alpha: 0.5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            _showTaskDetail(task);
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Status Icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _getStatusColor(task).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: HugeIcon(
                          icon: _getStatusIcon(task),
                          color: _getStatusColor(task),
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Title & Status
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimaryColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          _buildStatusBadge(task),
                        ],
                      ),
                    ),

                    // Chevron
                    const Icon(
                      Icons.chevron_right,
                      color: AppTheme.textSecondaryColor,
                      size: 24,
                    ),
                  ],
                ),
                if (task.description != null && task.description!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    task.description!,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondaryColor,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (task.dueDate != null) ...[
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedCalendar03,
                        color: _isOverdue(task)
                            ? AppTheme.errorColor
                            : AppTheme.textSecondaryColor,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        task.formattedDueDate ?? 'Tiada tarikh',
                        style: TextStyle(
                          fontSize: 12,
                          color: _isOverdue(task)
                              ? AppTheme.errorColor
                              : AppTheme.textSecondaryColor,
                          fontWeight: _isOverdue(task) ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(TaskEntity task) {
    Color color;
    String text;

    if (task.isCompleted) {
      color = AppTheme.successColor;
      text = 'Selesai';
    } else if (task.isPending) {
      color = AppTheme.warningColor;
      text = 'Pending';
    } else {
      color = AppTheme.infoColor;
      text = 'Sedang Berjalan';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Color _getStatusColor(TaskEntity task) {
    if (task.isCompleted) return AppTheme.successColor;
    if (_isOverdue(task)) return AppTheme.errorColor;
    if (task.isPending) return AppTheme.warningColor;
    return AppTheme.infoColor;
  }

  IconData _getStatusIcon(TaskEntity task) {
    if (task.isCompleted) return HugeIcons.strokeRoundedCheckmarkCircle02;
    if (_isOverdue(task)) return HugeIcons.strokeRoundedAlertCircle;
    if (task.isPending) return HugeIcons.strokeRoundedClock01;
    return HugeIcons.strokeRoundedTask01;
  }

  bool _isOverdue(TaskEntity task) {
    if (task.dueDate == null) return false;
    if (task.isCompleted) return false;
    return DateTime.now().isAfter(task.dueDate!);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            HugeIcons.strokeRoundedTask01,
            size: 80,
            color: AppTheme.textSecondaryColor.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Tiada tugasan dijumpai',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tugasan akan dipaparkan di sini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondaryColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              HugeIcons.strokeRoundedAlertCircle,
              size: 64,
              color: AppTheme.errorColor.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Ralat memuatkan data',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => AddTaskDialog(
        onTaskAdded: () {
          // Refresh the tasks list
          ref.invalidate(allTasksProvider);
        },
      ),
    );
  }

  void _showTaskDetail(TaskEntity task) {
    showDialog(
      context: context,
      builder: (context) => _buildTaskDetailDialog(task),
    );
  }

  Widget _buildTaskDetailDialog(TaskEntity task) {
    return Dialog(
      backgroundColor: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _getStatusColor(task).withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _getStatusColor(task),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: HugeIcon(
                        icon: _getStatusIcon(task),
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _buildStatusBadge(task),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedCancel01,
                      color: AppTheme.textSecondaryColor,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Description
                    if (task.description != null && task.description!.isNotEmpty) ...[
                      const Text(
                        'Keterangan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        task.description!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Due Date
                    if (task.dueDate != null) ...[
                      Row(
                        children: [
                          const HugeIcon(
                            icon: HugeIcons.strokeRoundedCalendar03,
                            color: AppTheme.textSecondaryColor,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Tarikh Tamat',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        task.formattedDueDate ?? 'Tiada tarikh',
                        style: TextStyle(
                          fontSize: 14,
                          color: _isOverdue(task) ? AppTheme.errorColor : AppTheme.textSecondaryColor,
                          fontWeight: _isOverdue(task) ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Created Date
                    Row(
                      children: [
                        const HugeIcon(
                          icon: HugeIcons.strokeRoundedClock01,
                          color: AppTheme.textSecondaryColor,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Dicipta',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${task.createdAt.day}/${task.createdAt.month}/${task.createdAt.year}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  // Delete Button
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _deleteTask(task),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: const BorderSide(color: AppTheme.errorColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedDelete01,
                        color: AppTheme.errorColor,
                        size: 20,
                      ),
                      label: const Text(
                        'Padam',
                        style: TextStyle(
                          color: AppTheme.errorColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Edit Button
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _editTask(task),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const HugeIcon(
                        icon: HugeIcons.strokeRoundedEdit01,
                        color: Colors.white,
                        size: 20,
                      ),
                      label: const Text(
                        'Edit',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _editTask(TaskEntity task) {
    Navigator.of(context).pop();
    showDialog(
      context: context,
      builder: (context) => EditTaskDialog(
        task: task,
        onTaskUpdated: () {
          // Refresh the tasks list
          ref.invalidate(allTasksProvider);
        },
      ),
    );
  }

  void _deleteTask(TaskEntity task) {
    showDialog(
      context: context,
      builder: (context) => DeleteTaskDialog(
        task: task,
        onTaskDeleted: () {
          // Close detail dialog
          Navigator.of(context).pop();
          // Refresh the tasks list
          ref.invalidate(allTasksProvider);
        },
      ),
    );
  }
}
