import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sawah_app/core/utils/logger.dart';
import 'package:sawah_app/features/admin/home/admin_home_screen.dart';
import 'package:sawah_app/features/admin/widgets/admin_navbar.dart';
import 'package:sawah_app/features/admin/user_management/user_management_screen.dart';
import 'package:sawah_app/features/admin/sawah/screens/sawah_manager_screen.dart';
import 'package:sawah_app/features/admin/operations/operations_screen.dart';
import 'package:sawah_app/features/admin/profile/profile_screen.dart';

/// Admin Main Screen with Bottom Navigation
/// Handles navigation between admin sections
class AdminMainScreen extends ConsumerStatefulWidget {
  final int initialIndex;

  const AdminMainScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends ConsumerState<AdminMainScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavItemTapped(int index) {
    Logger.info('Navbar tapped: $index'); // Debug
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  
  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        physics: const NeverScrollableScrollPhysics(), // Disable swipe
        children: [
          // 0: Home/Dashboard
          AdminHomeScreen(),

          // 1: Field/Land Management
          SawahManagerScreen(),

          // 2: User Management
          UserManagementScreen(),

          // 3: Operations/Tasks
          OperationsScreen(),

          // 4: Profile
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AdminNavbar(
        currentIndex: _currentIndex,
        onTap: _onNavItemTapped,
      ),
    );
  }
}
