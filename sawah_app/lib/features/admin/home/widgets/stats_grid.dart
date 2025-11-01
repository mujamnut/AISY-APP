import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:sawah_app/core/theme/app_theme.dart';
import '../../providers/admin_providers.dart';

class StatsGrid extends StatelessWidget {
  final DashboardStats stats;
  const StatsGrid({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.3,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => RepaintBoundary(child: _buildCard(index)),
        childCount: 4,
      ),
    );
  }

  Widget _buildCard(int index) {
    final cards = [
      {
        'title': 'Total Users',
        'value': stats.totalUsers.toString(),
        'subtitle': '${stats.totalStaff} staff, ${stats.totalClients} clients',
        'color': AppTheme.primaryColor,
        'progress': (stats.totalStaff / (stats.totalUsers + 1)) * 100,
        'trend': '+12%',
        'icon': HugeIcons.strokeRoundedUserAdd01,
      },
      {
        'title': 'Active Fields',
        'value': stats.totalLands.toString(),
        'subtitle': '${stats.activeLands} active, ${stats.totalLands - stats.activeLands} inactive',
        'color': AppTheme.successColor,
        'progress': (stats.activeLands / (stats.totalLands + 1)) * 100,
        'trend': '+8%',
        'icon': HugeIcons.strokeRoundedTask01,
      },
      {
        'title': 'Tasks',
        'value': stats.totalTasks.toString(),
        'subtitle': '${stats.pendingTasks} pending, ${stats.totalTasks - stats.pendingTasks} completed',
        'color': AppTheme.infoColor,
        'progress': ((stats.totalTasks - stats.pendingTasks) / (stats.totalTasks + 1)) * 100,
        'trend': '+15%',
        'icon': HugeIcons.strokeRoundedTask01,
      },
      {
        'title': 'Overdue',
        'value': stats.overdueTasks.toString(),
        'subtitle': stats.overdueTasks > 0 ? 'Requires attention' : 'All on track',
        'color': AppTheme.errorColor,
        'progress': stats.overdueTasks > 0 ? 20 : 100,
        'trend': stats.overdueTasks > 0 ? '+2' : '0',
        'icon': HugeIcons.strokeRoundedAlertCircle,
      },
    ];

    final card = cards[index];
    final isNegative = card['title'] == 'Overdue' && stats.overdueTasks > 0;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.borderColor.withValues(alpha: isNegative ? 0.8 : 0.5),
          width: isNegative ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: card['color'] as Color?,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: HugeIcon(icon: card['icon'] as IconData, color: Colors.white, size: 18),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: (card['trend'].toString().startsWith('+') ? Colors.green : Colors.red).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    card['trend'].toString(),
                    style: TextStyle(
                      color: (card['trend'].toString().startsWith('+') ? Colors.green[700] : Colors.red[700]),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              card['value'].toString(),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 2),
            Text(
              card['title'].toString(),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
            const SizedBox(height: 2),
            LinearProgressIndicator(
              value: ((card['progress'] as num?)?.toDouble().abs() ?? 0.0) / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(card['color'] as Color?),
            ),
            const SizedBox(height: 2),
            Text(
              card['subtitle'].toString(),
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: 100 * index));
  }
}
