import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../core/services/phase_progress_calculator.dart';
import '../../core/services/reminder_service.dart';
import '../../models/sawah.dart';
import '../../domain/entities/task_entity.dart';
import '../../core/theme/app_theme.dart';
import 'field_timeline_widget.dart';

/// Dashboard widget for displaying field progress overview
class FieldProgressDashboard extends StatefulWidget {
  final List<Sawah> fields;
  final List<FieldProgressSummary> progressSummaries;
  final List<ReminderInfo> upcomingReminders;
  final Function(Sawah)? onFieldTap;
  final VoidCallback? onRefresh;

  const FieldProgressDashboard({
    super.key,
    required this.fields,
    required this.progressSummaries,
    required this.upcomingReminders,
    this.onFieldTap,
    this.onRefresh,
  });

  @override
  State<FieldProgressDashboard> createState() => _FieldProgressDashboardState();
}

class _FieldProgressDashboardState extends State<FieldProgressDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;

  // Helper function to convert hex color string to Color
  Color _parseColor(String colorString) {
    if (colorString.startsWith('#')) {
      return Color(int.parse(colorString.substring(1), radix: 16) + 0xFF000000);
    }
    return Colors.grey;
  }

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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header with title and refresh button
            _buildHeader(context),
            const SizedBox(height: 20),

        // Tab bar for different views
        _buildTabBar(),
        const SizedBox(height: 16),

        // Tab content
        SizedBox(
          height: 600, // Fixed height for tab content
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
              _buildTimelineTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
              _buildRemindersTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
            ],
          ),
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        HugeIcon(
          icon: HugeIcons.strokeRoundedDashboard01,
          color: AppTheme.accentColor,
          size: 32.0,
        ),
        const SizedBox(width: 12),
        Text(
          'Dashboard Kemajuan Sawah',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimaryColor,
          ),
        ),
        const Spacer(),
        if (widget.onRefresh != null)
          IconButton.filled(
            onPressed: widget.onRefresh,
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedRefresh01,
              color: Colors.white,
              size: 20.0,
            ),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: Colors.white,
            ),
          ),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.black87,
        unselectedLabelColor: Colors.grey.shade600,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        tabs: [
          Tab(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedDashboard01,
              color: Colors.grey.shade600,
              size: 24.0,
            ),
            text: 'Ringkasan',
          ),
          Tab(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedTimeline01,
              color: Colors.grey.shade600,
              size: 24.0,
            ),
            text: 'Timeline',
          ),
          Tab(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedNotification01,
              color: Colors.grey.shade600,
              size: 24.0,
            ),
            text: 'Peringatan',
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          _buildSummaryCards(),
          const SizedBox(height: 24),

          // Fields Grid
          _buildFieldsGrid(),
          const SizedBox(height: 24),

          // Recent Activity
          _buildRecentActivity(),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ringkasan Keseluruhan',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.5,
          children: [
            _buildSummaryCard(
              'Total Sawah',
              '${widget.fields.length}',
              Icons.agriculture,
              AppTheme.primaryColor,
            ),
            _buildSummaryCard(
              'Sawah Aktif',
              '${widget.fields.where((f) => f.lifecycleStatus == 'Active').length}',
              Icons.play_circle,
              AppTheme.successColor,
            ),
            _buildSummaryCard(
              'Perlu Perhatian',
              '${widget.fields.where((f) => f.needsAttention).length}',
              Icons.warning,
              AppTheme.warningColor,
            ),
            _buildSummaryCard(
              'Siap Dituai',
              '${widget.fields.where((f) => f.currentPhase == 'siap_dituai').length}',
              Icons.inventory_2,
              AppTheme.infoColor,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.trending_up,
                  color: Colors.grey.shade400,
                  size: 16,
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    ).animate().scale(duration: 300.ms);
  }

  Widget _buildFieldsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Status Semua Sawah',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
          ),
          itemCount: widget.fields.length,
          itemBuilder: (context, index) {
            final field = widget.fields[index];
            final progress = widget.progressSummaries.firstWhere(
              (summary) => summary.fieldId == field.id,
              orElse: () => FieldProgressSummary(
                fieldId: field.id,
                overallProgress: 0.0,
                phaseProgress: {},
                currentPhase: field.currentPhase ?? 'penyediaan_tanah',
                estimatedHarvestDate: field.estimatedHarvestDate,
                nextMilestone: 'Mulakan',
                isOnTrack: true,
                daysUntilHarvest: null,
              ),
            );

            return CompactFieldTimeline(
              field: field,
              onTap: () => widget.onFieldTap?.call(field),
            ).animate().fadeIn(
              duration: 300.ms,
              delay: (index * 100).ms,
            );
          },
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktiviti Terkini',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 5, // Show last 5 activities
            itemBuilder: (context, index) {
              final activity = _getMockActivity(index);
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: activity.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    activity.icon,
                    color: activity.color,
                    size: 20,
                  ),
                ),
                title: Text(activity.title),
                subtitle: Text(activity.subtitle),
                trailing: Text(
                  activity.time,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              );
            },
            separatorBuilder: (context, index) => const Divider(),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            'Timeline Semua Sawah',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(widget.fields.length, (index) {
            final field = widget.fields[index];
            final progress = widget.progressSummaries.firstWhere(
              (summary) => summary.fieldId == field.id,
              orElse: () => FieldProgressSummary(
                fieldId: field.id,
                overallProgress: 0.0,
                phaseProgress: {},
                currentPhase: field.currentPhase ?? 'penyediaan_tanah',
                estimatedHarvestDate: field.estimatedHarvestDate,
                nextMilestone: 'Mulakan',
                isOnTrack: true,
                daysUntilHarvest: null,
              ),
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: FieldTimelineWidget(
                field: field,
                progressSummary: progress,
                onPhaseTap: (phase) {
                  // Handle phase tap
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRemindersTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active,
                color: AppTheme.warningColor,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Peringatan Akan Datang',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.warningColor,
                    width: 1,
                  ),
                ),
                child: Text(
                  '${widget.upcomingReminders.length} peringatan',
                  style: TextStyle(
                    color: AppTheme.warningColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (widget.upcomingReminders.isEmpty)
            _buildEmptyReminders()
          else
            _buildRemindersList(),
        ],
      ),
    );
  }

  Widget _buildEmptyReminders() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(
              Icons.check_circle,
              color: AppTheme.successColor,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              'Tiada Peringatan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppTheme.successColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Semua task berada pada trek yang betul',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemindersList() {
    return Column(
      children: [
        // Priority filter chips
        Wrap(
          spacing: 8,
          children: [
            FilterChip(
              label: const Text('Semua'),
              selected: true,
              onSelected: (value) {},
            ),
            FilterChip(
              label: const Text('Tinggi'),
              selected: false,
              onSelected: (value) {},
              backgroundColor: AppTheme.errorColor.withOpacity(0.1),
              selectedColor: AppTheme.errorColor.withOpacity(0.2),
            ),
            FilterChip(
              label: const Text('Sederhana'),
              selected: false,
              onSelected: (value) {},
              backgroundColor: AppTheme.warningColor.withOpacity(0.1),
              selectedColor: AppTheme.warningColor.withOpacity(0.2),
            ),
            FilterChip(
              label: const Text('Rendah'),
              selected: false,
              onSelected: (value) {},
              backgroundColor: AppTheme.successColor.withOpacity(0.1),
              selectedColor: AppTheme.successColor.withOpacity(0.2),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Reminders list
        ...List.generate(widget.upcomingReminders.length, (index) {
          final reminder = widget.upcomingReminders[index];
          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _parseColor(_parseColor(reminder.priorityColor)).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  reminder.typeIcon,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              title: Text(
                reminder.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reminder.message),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        reminder.formattedTargetDate,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _parseColor(_parseColor(reminder.priorityColor)).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${reminder.daysUntilTarget} hari',
                          style: TextStyle(
                            color: _parseColor(reminder.priorityColor),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              trailing: Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey.shade400,
                size: 16,
              ),
            ),
          ).animate().slideX(
            begin: 0.1,
            duration: 300.ms,
            delay: (index * 50).ms,
          );
        }),
      ],
    );
  }

  _MockActivity _getMockActivity(int index) {
    final activities = [
      _MockActivity(
        'Task "Bajak tanah" selesai',
        'Sawah Padi Utara',
        Icons.check_circle,
        AppTheme.successColor,
        '2 jam lalu',
      ),
      _MockActivity(
        'Fasa baru: Penanaman',
        'Sawah Padi Selatan',
        Icons.play_circle,
        AppTheme.accentColor,
        '5 jam lalu',
      ),
      _MockActivity(
        'Task lewat: Baja pertama',
        'Sawah Jagung Timur',
        Icons.warning,
        AppTheme.warningColor,
        '1 hari lalu',
      ),
      _MockActivity(
        'Progress: 75% selesai',
        'Sawah Padi Barat',
        Icons.trending_up,
        AppTheme.infoColor,
        '2 hari lalu',
      ),
      _MockActivity(
        'Task "Tanam benih" dimulakan',
        'Sawah Sayur Tengah',
        Icons.eco,
        AppTheme.primaryColor,
        '3 hari lalu',
      ),
    ];

    return activities[index % activities.length];
  }
}

/// Mock activity model
class _MockActivity {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String time;

  _MockActivity(
    this.title,
    this.subtitle,
    this.icon,
    this.color,
    this.time,
  );
}

/// Compact dashboard widget for smaller screens
class CompactFieldDashboard extends StatelessWidget {
  final List<Sawah> fields;
  final List<FieldProgressSummary> progressSummaries;
  final Function(Sawah)? onFieldTap;

  const CompactFieldDashboard({
    super.key,
    required this.fields,
    required this.progressSummaries,
    this.onFieldTap,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick stats
          _buildQuickStats(),
          const SizedBox(height: 20),

          // Fields list
          _buildCompactFieldsList(),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Aktif',
            '${fields.where((f) => f.lifecycleStatus == 'Active').length}',
            AppTheme.successColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Perhatian',
            '${fields.where((f) => f.needsAttention).length}',
            AppTheme.warningColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Siap',
            '${fields.where((f) => f.currentPhase == 'siap_dituai').length}',
            AppTheme.infoColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactFieldsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Semua Sawah',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(fields.length, (index) {
          final field = fields[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CompactFieldTimeline(
              field: field,
              onTap: () => onFieldTap?.call(field),
            ),
          );
        }),
      ],
    );
  }
}