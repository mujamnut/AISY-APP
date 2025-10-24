import 'package:flutter/material.dart';
import '../../../../services/supabase_service.dart';
import '../../../../screens/login_screen.dart';
import '../../notifications/screens/admin_notifications_screen.dart';
import '../../user_management/screens/user_management_screen.dart';
import '../../field_management/screens/manage_screen.dart';
import '../../reports/screens/admin_report_screen.dart';
import '../../operations/screens/admin_operations_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;
  final bool _hasUnread = true;

  @override
  void initState() {
    super.initState();
    print('AdminHomeScreen initialized');
  }

  late final List<Widget> _pages = [
    const _AdminDashboardPage(),
    const _AdminUsersPage(),
    const _AdminReportsPage(),
    const _AdminInventoryPage(),
    const _AdminSettingsPage(),
  ];

  void _onTap(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          _titleForIndex(_selectedIndex),
          style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w700),
        ),
        actions: [
          // Notifications icon with unread badge
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: IconButton(
              tooltip: 'Notifications',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminNotificationsScreen(),
                  ),
                );
              },
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none, color: Colors.black87),
                  if (_hasUnread)
                    Positioned(
                      right: -1,
                      top: -1,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: GestureDetector(
              onTap: () => _showAccountMenu(context),
              child: _buildAvatar(),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: List.generate(
            _pages.length,
            (i) => HeroMode(
              enabled: _selectedIndex == i,
              child: _pages[i],
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTap,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green[700],
        unselectedItemColor: Colors.grey[600],
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.group_outlined),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.agriculture_outlined),
            label: 'Manage',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.playlist_add_check_circle_outlined),
            label: 'Operations',
          ),
        ],
      ),
    );
  }

  String _titleForIndex(int index) {
    switch (index) {
      case 0:
        return 'Admin Dashboard';
      case 1:
        return 'User Management';
      case 2:
        return 'Reports';
      case 3:
        return 'Management';
      case 4:
        return 'Operations';
      default:
        return 'Admin';
    }
  }

  Widget _buildAvatar() {
    final email = SupabaseService.currentUser?.email ?? 'A';
    final letter = email.isNotEmpty ? email[0].toUpperCase() : 'A';
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.shade300),
      ),
      padding: const EdgeInsets.all(2),
      child: CircleAvatar(
        radius: 16,
        backgroundColor: Colors.green.shade600,
        child: Text(
          letter,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _showAccountMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final email = SupabaseService.currentUser?.email ?? 'Admin';
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              ListTile(
                leading: _buildAvatar(),
                title: Text(email, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Administrator'),
              ),
              const Divider(height: 0),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Profile'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile coming soon')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Account Settings'),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account settings coming soon')),
                  );
                },
              ),
              const Divider(height: 0),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Logout', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await SupabaseService.signOut();
                  } finally {
                    // ignore: use_build_context_synchronously
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _AdminDashboardPage extends StatelessWidget {
  const _AdminDashboardPage();
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Admin Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              final email = SupabaseService.currentUser?.email ?? 'Admin';
              return Text(
                'Welcome, $email!',
                style: const TextStyle(fontSize: 16),
              );
            },
          ),
          const SizedBox(height: 32),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick Stats',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatItem('Total Users', '124'),
                      _StatItem('Active Fields', '86'),
                      _StatItem('Staff', '12'),
                    ],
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

class _StatItem extends StatelessWidget {
  const _StatItem(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _AdminUsersPage extends StatelessWidget {
  const _AdminUsersPage();
  @override
  Widget build(BuildContext context) {
    return const UserManagementScreen();
  }
}

class _AdminReportsPage extends StatelessWidget {
  const _AdminReportsPage();
  @override
  Widget build(BuildContext context) {
    return const AdminReportScreen();
  }
}

class _AdminInventoryPage extends StatelessWidget {
  const _AdminInventoryPage();
  @override
  Widget build(BuildContext context) {
    return const ManageScreen();
  }
}

class _AdminSettingsPage extends StatelessWidget {
  const _AdminSettingsPage();
  @override
  Widget build(BuildContext context) {
    return const AdminOperationsScreen();
  }
}