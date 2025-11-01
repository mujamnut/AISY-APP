import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:sawah_app/core/theme/app_theme.dart';

/// Admin Bottom Navigation Bar
/// Clean Shadcn design with smooth transitions
class AdminNavbar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AdminNavbar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor, // Pure white
        border: Border(
          top: BorderSide(
            color: AppTheme.borderColor.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                index: 0,
                icon: HugeIcons.strokeRoundedHome01,
                label: 'Home',
                isActive: currentIndex == 0,
              ),
              _buildNavItem(
                index: 1,
                icon: HugeIcons.strokeRoundedSquare,
                label: 'Sawah',
                isActive: currentIndex == 1,
              ),
              _buildNavItem(
                index: 2,
                icon: HugeIcons.strokeRoundedUserMultiple,
                label: 'Pengguna',
                isActive: currentIndex == 2,
              ),
              _buildNavItem(
                index: 3,
                icon: HugeIcons.strokeRoundedTask01,
                label: 'Operasi',
                isActive: currentIndex == 3,
              ),
              _buildNavItem(
                index: 4,
                icon: HugeIcons.strokeRoundedUser,
                label: 'Profile',
                isActive: currentIndex == 4,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
              // Icon with background
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.accentColor.withValues(alpha: 0.1)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: HugeIcon(
                  icon: icon,
                  color: isActive
                      ? AppTheme.accentColor
                      : AppTheme.textSecondaryColor,
                  size: 24,
                ),
              ),
            const SizedBox(height: 4),
            // Label
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive
                    ? AppTheme.accentColor
                    : AppTheme.textSecondaryColor,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
