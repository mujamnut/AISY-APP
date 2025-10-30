import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_theme.dart';

/// Custom Admin AppBar with Shadcn design
/// - Transparent background (no green!)
/// - Huge icon back button on left
/// - Clean and minimal
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBackPressed;

  const AdminAppBar({
    super.key,
    required this.title,
    this.actions,
    this.showBackButton = true,
    this.onBackPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent, // Transparent!
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: showBackButton
          ? IconButton(
              icon: const HugeIcon(
                icon: HugeIcons.strokeRoundedArrowLeft01,
                color: AppTheme.textPrimaryColor,
                size: 24,
              ),
              onPressed: onBackPressed ?? () => Navigator.of(context).pop(),
            )
          : null,
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimaryColor,
        ),
      ),
      actions: actions,
    );
  }
}

/// Custom Admin SliverAppBar for scrollable pages
class AdminSliverAppBar extends StatelessWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? bottom;
  final bool floating;
  final bool pinned;

  const AdminSliverAppBar({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
    this.floating = false,
    this.pinned = true,
  });

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      backgroundColor: AppTheme.backgroundColor, // Neutral background
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      floating: floating,
      pinned: pinned,
      leading: IconButton(
        icon: const HugeIcon(
          icon: HugeIcons.strokeRoundedArrowLeft01,
          color: AppTheme.textPrimaryColor,
          size: 24,
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimaryColor,
        ),
      ),
      actions: actions,
      bottom: bottom as PreferredSizeWidget?,
    );
  }
}
