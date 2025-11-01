import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:sawah_app/core/theme/app_theme.dart';

class AdminQuickActions extends StatelessWidget {
  final VoidCallback onAddField;
  final VoidCallback onAddUser;
  final VoidCallback onAddTask;
  final VoidCallback onReports;
  const AdminQuickActions({
    super.key,
    required this.onAddField,
    required this.onAddUser,
    required this.onAddTask,
    required this.onReports,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _button(
                  label: 'Tambah Sawah',
                  icon: HugeIcons.strokeRoundedTask01,
                  color: AppTheme.primaryColor,
                  onTap: onAddField,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _button(
                  label: 'Tambah Pengguna',
                  icon: HugeIcons.strokeRoundedUserAdd01,
                  color: AppTheme.infoColor,
                  onTap: onAddUser,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _button(
                  label: 'Buat Tugasan',
                  icon: HugeIcons.strokeRoundedTaskAdd01,
                  color: AppTheme.successColor,
                  onTap: onAddTask,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _button(
                  label: 'Laporan',
                  icon: HugeIcons.strokeRoundedFileSearch,
                  color: AppTheme.warningColor,
                  onTap: onReports,
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _button({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HugeIcon(icon: icon, color: color, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
