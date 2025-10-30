import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../domain/entities/enhanced_field_task_entity.dart';
import '../../../domain/entities/field_growth_stage_entity.dart';
import '../../../domain/entities/land_entity.dart';
import '../../../domain/entities/crop_task_template_entity.dart';
import '../../../core/theme/app_theme.dart';
import 'enhanced_task_card.dart';
import 'growth_stage_timeline.dart';
import 'task_creation_dialog.dart';

/// Enhanced Task Management Interface untuk sawah
class EnhancedTaskManagementInterface extends StatefulWidget {
  final LandEntity field;
  final FieldGrowthStageEntity? currentGrowthStage;
  final List<EnhancedFieldTaskEntity> tasks;
  final List<CropTaskTemplateEntity> availableTemplates;
  final Function(EnhancedFieldTaskEntity)? onTaskTap;
  final Function(EnhancedFieldTaskEntity)? onTaskComplete;
  final Function(EnhancedFieldTaskEntity)? onTaskStart;
  final Function(CropTaskTemplateEntity, DateTime, String)? onCreateTask;
  final Function()? onRefresh;

  const EnhancedTaskManagementInterface({
    super.key,
    required this.field,
    this.currentGrowthStage,
    required this.tasks,
    required this.availableTemplates,
    this.onTaskTap,
    this.onTaskComplete,
    this.onTaskStart,
    this.onCreateTask,
    this.onRefresh,
  });

  @override
  State<EnhancedTaskManagementInterface> createState() =>
      _EnhancedTaskManagementInterfaceState();
}

class _EnhancedTaskManagementInterfaceState
    extends State<EnhancedTaskManagementInterface>
    with TickerProviderStateMixin {
  late TabController _tabController;
  String _selectedFilter = 'semua';
  bool _isRefreshing = false;

  final List<String> _filterOptions = [
    'semua',
    'pending',
    'sedang_berjalan',
    'selesai',
    'lewat',
    'keutamaan_tinggi',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<EnhancedFieldTaskEntity> get _filteredTasks {
    switch (_selectedFilter) {
      case 'pending':
        return widget.tasks
            .where((task) => task.status == TaskStatus.pending)
            .toList();
      case 'sedang_berjalan':
        return widget.tasks
            .where((task) => task.status == TaskStatus.inProgress)
            .toList();
      case 'selesai':
        return widget.tasks
            .where((task) => task.status == TaskStatus.completed)
            .toList();
      case 'lewat':
        return widget.tasks.where((task) => task.isOverdue).toList();
      case 'keutamaan_tinggi':
        return widget.tasks.where((task) => task.isHighPriority).toList();
      default:
        return widget.tasks;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        color: AppTheme.accentColor,
        child: Column(
          children: [
            // Header with field info
            _buildHeader(),

            // Growth stage timeline if available
            if (widget.currentGrowthStage != null) ...[
              _buildGrowthSection(),
              const SizedBox(height: 16),
            ],

            // Tab bar for task views
            _buildTabBar(),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTasksList(),
                  _buildProgressView(),
                  _buildCalendarView(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedSoilMoistureField,
                    color: AppTheme.accentColor,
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
                      widget.field.name,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (widget.field.cropType?.isNotEmpty == true) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.accentColor.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.field.cropType!,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.accentColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.field.formattedArea,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.field.assignedStaffName?.isNotEmpty == true) ...[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.accentColor.withValues(alpha: 0.1),
                  child: Text(
                    widget.field.assignedStaffName![0].toUpperCase(),
                    style: TextStyle(
                      color: AppTheme.accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // Task statistics
          _buildTaskStatistics(),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms);
  }

  Widget _buildTaskStatistics() {
    final pendingTasks = widget.tasks
        .where((t) => t.status == TaskStatus.pending)
        .length;
    final inProgressTasks = widget.tasks
        .where((t) => t.status == TaskStatus.inProgress)
        .length;
    final completedTasks = widget.tasks
        .where((t) => t.status == TaskStatus.completed)
        .length;
    final overdueTasks = widget.tasks.where((t) => t.isOverdue).length;

    return Row(
      children: [
        _buildStatCard(
          'Total',
          widget.tasks.length.toString(),
          AppTheme.textPrimaryColor,
        ),
        const SizedBox(width: 12),
        _buildStatCard('Menunggu', pendingTasks.toString(), Colors.orange),
        const SizedBox(width: 12),
        _buildStatCard(
          'Aktif',
          inProgressTasks.toString(),
          AppTheme.accentColor,
        ),
        const SizedBox(width: 12),
        _buildStatCard(
          'Selesai',
          completedTasks.toString(),
          AppTheme.successColor,
        ),
        if (overdueTasks > 0) ...[
          const SizedBox(width: 12),
          _buildStatCard('Lewat', overdueTasks.toString(), AppTheme.errorColor),
        ],
      ],
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGrowthSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GrowthStageTimeline(
        currentStage: widget.currentGrowthStage!,
        allStages: FieldGrowthStageEntity.getStagesForCropType(
          widget.currentGrowthStage!.cropType,
        ),
        onStageTap: (stage) {
          // Handle stage tap - show stage details
        },
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorColor: AppTheme.accentColor,
        labelColor: AppTheme.accentColor,
        unselectedLabelColor: AppTheme.textSecondaryColor,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: const [
          Tab(icon: Icon(Icons.list), text: 'Senarai Task'),
          Tab(icon: Icon(Icons.trending_up), text: 'Progress'),
          Tab(icon: Icon(Icons.calendar_month), text: 'Kalendar'),
        ],
      ),
    );
  }

  Widget _buildTasksList() {
    return Column(
      children: [
        // Filter chips
        Container(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filterOptions.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(_getFilterLabel(filter)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedFilter = selected ? filter : 'semua';
                      });
                    },
                    backgroundColor: AppTheme.cardColor,
                    selectedColor: AppTheme.accentColor.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: isSelected
                          ? AppTheme.accentColor
                          : AppTheme.textSecondaryColor,
                    ),
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.accentColor
                          : AppTheme.borderColor,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        // Task list
        Expanded(
          child: _filteredTasks.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _filteredTasks.length,
                  itemBuilder: (context, index) {
                    final task = _filteredTasks[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: EnhancedTaskCard(
                        task: task,
                        onTaskTap: widget.onTaskTap,
                        onCompleteTask: widget.onTaskComplete,
                        onStartTask: widget.onTaskStart,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildProgressView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Overall progress
          _buildOverallProgressCard(),

          const SizedBox(height: 20),

          // Tasks by stage
          _buildTasksByStageCard(),

          const SizedBox(height: 20),

          // Completion trend
          _buildCompletionTrendCard(),
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Calendar placeholder
          Container(
            height: 400,
            decoration: BoxDecoration(
              color: AppTheme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_month,
                    size: 64,
                    color: AppTheme.textSecondaryColor,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Calendar View',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Task calendar akan datang',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          HugeIcon(
            icon: HugeIcons.strokeRoundedDocumentAttachment,
            color: AppTheme.textSecondaryColor,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'Tiada task untuk ditampilkan',
            style: TextStyle(
              fontSize: 18,
              color: AppTheme.textSecondaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Cipta task baru untuk mula menguruskan sawah ini',
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondaryColor),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildOverallProgressCard() {
    final totalTasks = widget.tasks.length;
    final completedTasks = widget.tasks
        .where((t) => t.status == TaskStatus.completed)
        .length;
    final progressPercentage = totalTasks > 0
        ? (completedTasks / totalTasks * 100).round()
        : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Progress Keseluruhan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 12,
              decoration: BoxDecoration(
                color: AppTheme.borderColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(6),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progressPercentage / 100.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.successColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$completedTasks dari $totalTasks task selesai',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
                Text(
                  '$progressPercentage%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksByStageCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Task Mengikut Status',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 16),
            ...TaskStatus.values.map((status) {
              final count = widget.tasks
                  .where((t) => t.status == status)
                  .length;
              final percentage = widget.tasks.isNotEmpty
                  ? (count / widget.tasks.length * 100).round()
                  : 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Color(
                          int.parse(status.color.replaceFirst('#', '0xFF')),
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        status.displayName,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                    ),
                    Text(
                      '$count task',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$percentage%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(
                          int.parse(status.color.replaceFirst('#', '0xFF')),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionTrendCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Trend Penyelesaian',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.trending_up,
                      size: 48,
                      color: AppTheme.textSecondaryColor,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Chart akan datang',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      onPressed: _showCreateTaskDialog,
      backgroundColor: AppTheme.accentColor,
      icon: HugeIcon(
        icon: HugeIcons.strokeRoundedAdd01,
        color: Colors.white,
        size: 20,
      ),
      label: const Text(
        'Task Baru',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _showCreateTaskDialog() {
    showDialog(
      context: context,
      builder: (context) => TaskCreationDialog(
        field: widget.field,
        availableTemplates: widget.availableTemplates,
        onTaskCreate: (template, dueDate, notes) async {
          if (widget.onCreateTask != null) {
            await widget.onCreateTask!(template, dueDate, notes);
          }
        },
      ),
    );
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _isRefreshing = true;
    });

    if (widget.onRefresh != null) {
      await widget.onRefresh!();
    }

    setState(() {
      _isRefreshing = false;
    });
  }

  String _getFilterLabel(String filter) {
    switch (filter) {
      case 'semua':
        return 'Semua';
      case 'pending':
        return 'Menunggu';
      case 'sedang_berjalan':
        return 'Aktif';
      case 'selesai':
        return 'Selesai';
      case 'lewat':
        return 'Lewat';
      case 'keutamaan_tinggi':
        return 'Keutamaan';
      default:
        return filter;
    }
  }
}
