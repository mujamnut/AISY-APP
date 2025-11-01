import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:sawah_app/core/theme/app_theme.dart';

/// Reports Screen - Paparkan laporan dan statistik
/// Shadcn style dengan charts dan cards
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = 'bulan'; // minggu, bulan, tahun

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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Custom App Bar - Full Width
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Colors.transparent,
                border: Border(
                  bottom: BorderSide(color: AppTheme.borderColor, width: 0.5),
                ),
              ),
              child: Row(
                children: [
                  // Back button
                  IconButton(
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedArrowLeft01,
                      color: AppTheme.textPrimaryColor,
                      size: 24,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),

                  // Title
                  Expanded(
                    child: const Text(
                      'Laporan',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  // Export button (optional)
                  IconButton(
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedDownload02,
                      color: AppTheme.accentColor,
                      size: 24,
                    ),
                    onPressed: () => _exportReports(context),
                  ),
                ],
              ),
            ),

            // Main Content - Full Screen
            Expanded(
              child: Column(
                children: [
                  // Period selector - Full Width
                  _buildPeriodSelector(),

                  // TabBar - Full Width
                  _buildTabBar(),

                  // TabBarView - Full Screen Content
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: const [
                        _OverviewTab(),
                        _SawahReportTab(),
                        _TaskReportTab(),
                      ],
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

  Widget _buildPeriodSelector() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Expanded(child: _buildPeriodChip('Minggu', 'minggu')),
          Expanded(child: _buildPeriodChip('Bulan', 'bulan')),
          Expanded(child: _buildPeriodChip('Tahun', 'tahun')),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(String label, String value) {
    final isSelected = _selectedPeriod == value;

    return GestureDetector(
      onTap: () => setState(() => _selectedPeriod = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.accentColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? Colors.white : AppTheme.textSecondaryColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      indicatorColor: AppTheme.accentColor,
      labelColor: AppTheme.accentColor,
      unselectedLabelColor: AppTheme.textSecondaryColor,
      indicatorWeight: 3,
      labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      unselectedLabelStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      tabs: const [
        Tab(text: 'Ringkasan'),
        Tab(text: 'Sawah'),
        Tab(text: 'Tugasan'),
      ],
    );
  }
}

/// Ringkasan Tab - Overview of all reports
class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Stats - Full Width Grid
          const Text(
            'Statistik Ringkasan',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.3,
            children: [
              _buildOverviewCard(
                'Total Sawah',
                '15',
                '2 sawah baharu',
                HugeIcons.strokeRoundedSquare,
                AppTheme.successColor,
              ),
              _buildOverviewCard(
                'Total Tugasan',
                '42',
                '12 siap minggu ini',
                HugeIcons.strokeRoundedTask01,
                AppTheme.primaryColor,
              ),
              _buildOverviewCard(
                'Aktif Staff',
                '8',
                '6 on-site hari ini',
                HugeIcons.strokeRoundedUserCheck01,
                AppTheme.infoColor,
              ),
              _buildOverviewCard(
                'Kadar Siap',
                '71%',
                'Naik 12% dari bulan lepas',
                HugeIcons.strokeRoundedArrowUp01,
                AppTheme.accentColor,
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Activity Summary
          const Text(
            'Ringkasan Aktiviti',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildActivitySummary(),

          const SizedBox(height: 24),

          // Performance Chart Placeholder
          const Text(
            'Carta Prestasi (Integration)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildPerformanceChart(),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildOverviewCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: HugeIcon(icon: icon, color: color, size: 22),
                ),
              ),
              const Spacer(),
              Icon(Icons.trending_up_rounded, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondaryColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textPrimaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          _buildActivityItem('Menanam Padi', '45%', AppTheme.successColor),
          const SizedBox(height: 12),
          _buildActivityItem('Pembajaan', '30%', AppTheme.primaryColor),
          const SizedBox(height: 12),
          _buildActivityItem('Penyiraman', '20%', AppTheme.infoColor),
          const SizedBox(height: 12),
          _buildActivityItem('Kawalan Perosak', '5%', AppTheme.warningColor),
        ],
      ),
    );
  }

  Widget _buildActivityItem(String label, String percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimaryColor,
              ),
            ),
            Text(
              percentage,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(3),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: double.parse(percentage.replaceFirst('%', '')) / 100,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceChart() {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          const Text(
            'Prestasi Bulanan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),
          // Placeholder untuk chart
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedPieChart02,
                    color: AppTheme.accentColor.withValues(alpha: 0.3),
                    size: 64,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Carta Prestasi (Integration)',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondaryColor.withValues(alpha: 0.7),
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
}

/// Sawah Report Tab
class _SawahReportTab extends StatelessWidget {
  const _SawahReportTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Land Statistics
          const Text(
            'Statistik Sawah',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildLandStats(),

          const SizedBox(height: 24),

          // Land Details Table
          const Text(
            'Senarai Sawah',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildLandTable(),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildLandStats() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.3,
      children: [
        _buildStatCard(
          'Total Sawah',
          '15',
          '0.5 ha - 5 ha',
          HugeIcons.strokeRoundedSquare,
          AppTheme.primaryColor,
        ),
        _buildStatCard(
          'Sawah Aktif',
          '12',
          '80%',
          HugeIcons.strokeRoundedCheckmarkCircle02,
          AppTheme.successColor,
        ),
        _buildStatCard(
          'Sawah Kosong',
          '3',
          '20%',
          HugeIcons.strokeRoundedPauseCircle,
          AppTheme.warningColor,
        ),
        _buildStatCard(
          'Total Luas',
          '32.5 ha',
          'Rata-rata: 2.17 ha',
          HugeIcons.strokeRoundedMaximize01,
          AppTheme.infoColor,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HugeIcon(icon: icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondaryColor,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textPrimaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandTable() {
    final lands = [
      {
        'name': 'Sawah Padi A',
        'area': '2.5 ha',
        'status': 'Aktif',
        'crop': 'Padi MR220',
      },
      {
        'name': 'Sawah Padi B',
        'area': '3.2 ha',
        'status': 'Aktif',
        'crop': 'Padi MR219',
      },
      {
        'name': 'Sawah Padi C',
        'area': '1.8 ha',
        'status': 'Kosong',
        'crop': '-',
      },
      {
        'name': 'Sawah Padi D',
        'area': '2.0 ha',
        'status': 'Aktif',
        'crop': 'Padi MR220',
      },
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Nama',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Luas',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Status',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Tanaman',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Table Rows
          ...lands.map((land) => _buildLandTableRow(land)),
        ],
      ),
    );
  }

  Widget _buildLandTableRow(Map<String, String> land) {
    final isAktif = land['status'] == 'Aktif';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppTheme.borderColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(land['name']!)),
          Expanded(child: Text(land['area']!)),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isAktif
                    ? AppTheme.successColor.withValues(alpha: 0.1)
                    : AppTheme.warningColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  land['status']!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isAktif
                        ? AppTheme.successColor
                        : AppTheme.warningColor,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: Text(land['crop']!)),
        ],
      ),
    );
  }
}

/// Task Report Tab
class _TaskReportTab extends StatelessWidget {
  const _TaskReportTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Task Performance
          const Text(
            'Prestasi Tugasan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildTaskPerformance(),

          const SizedBox(height: 24),

          // Task Categories
          const Text(
            'Kategori Tugasan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildTaskCategories(),

          const SizedBox(height: 24),

          // Staff Performance
          const Text(
            'Prestasi Staff',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 16),

          _buildStaffPerformance(),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms, duration: 400.ms);
  }

  Widget _buildTaskPerformance() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.3,
      children: [
        _buildTaskCard(
          'Siap Tepat Masa',
          '38',
          '90.5%',
          HugeIcons.strokeRoundedCheckmarkCircle02,
          AppTheme.successColor,
        ),
        _buildTaskCard(
          'Tertunda',
          '4',
          '9.5%',
          HugeIcons.strokeRoundedTime02,
          AppTheme.warningColor,
        ),
        _buildTaskCard(
          'Lewat',
          '0',
          '0%',
          HugeIcons.strokeRoundedAlertCircle,
          AppTheme.errorColor,
        ),
        _buildTaskCard(
          'Kadar Siap',
          '90.5%',
          'Naik 5%',
          HugeIcons.strokeRoundedArrowUp01,
          AppTheme.accentColor,
        ),
      ],
    );
  }

  Widget _buildTaskCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HugeIcon(icon: icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondaryColor,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.textPrimaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCategories() {
    final categories = <Map<String, dynamic>>[
      {
        'name': 'Menanam',
        'total': 15,
        'completed': 14,
        'color': AppTheme.successColor,
      },
      {
        'name': 'Pembajaan',
        'total': 12,
        'completed': 10,
        'color': AppTheme.primaryColor,
      },
      {
        'name': 'Penyiraman',
        'total': 8,
        'completed': 8,
        'color': AppTheme.infoColor,
      },
      {
        'name': 'Kawalan',
        'total': 7,
        'completed': 6,
        'color': AppTheme.warningColor,
      },
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: categories.map((category) {
          final completion =
              (category['completed'] as int) / (category['total'] as int);
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      category['name'] as String,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                    Text(
                      '${category['completed']}/${category['total']}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: completion,
                    child: Container(
                      decoration: BoxDecoration(
                        color: category['color'] as Color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStaffPerformance() {
    final staff = [
      {'name': 'Ahmad', 'tasks': 12, 'completed': 12, 'rate': '100%'},
      {'name': 'Siti', 'tasks': 10, 'completed': 9, 'rate': '90%'},
      {'name': 'Razak', 'tasks': 8, 'completed': 8, 'rate': '100%'},
      {'name': 'Mina', 'tasks': 6, 'completed': 5, 'rate': '83%'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'Nama',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Tugasan',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Siap',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Kadar',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Staff Rows
          ...staff.map((s) => _buildStaffRow(s)),
        ],
      ),
    );
  }

  Widget _buildStaffRow(Map<String, dynamic> staff) {
    final isPerfect = staff['rate'] == '100%';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppTheme.borderColor.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(child: Text(staff['name']!)),
          Expanded(child: Text(staff['tasks']!)),
          Expanded(
            child: Text(
              staff['completed']!,
              style: TextStyle(
                color: isPerfect
                    ? AppTheme.successColor
                    : AppTheme.textPrimaryColor,
                fontWeight: isPerfect ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isPerfect
                    ? AppTheme.successColor.withValues(alpha: 0.1)
                    : AppTheme.warningColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  staff['rate']!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isPerfect
                        ? AppTheme.successColor
                        : AppTheme.warningColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Export Reports Functionality
Future<void> _exportReports(BuildContext context) async {
  try {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            const Text('Menjana laporan...'),
          ],
        ),
      ),
    );

    // Simulate export process
    await Future.delayed(const Duration(seconds: 2));

    if (context.mounted) {
      Navigator.of(context).pop(); // Close loading dialog
    }

    if (context.mounted) {
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Laporan berjaya dieksport!'),
          backgroundColor: AppTheme.successColor,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Lihat',
            textColor: AppTheme.accentColor,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Laporan disimpan dalam folder Downloads'),
                  backgroundColor: AppTheme.infoColor,
                ),
              );
            },
          ),
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context).pop(); // Close loading dialog if open
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ralat semasa eksport: $e'),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
