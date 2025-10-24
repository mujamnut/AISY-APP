import 'package:flutter/material.dart';
import '../../user_management/screens/user_management_screen.dart';
import 'field_manager_screen.dart';

class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) {
          final controller = DefaultTabController.of(context);
          return Scaffold(
            backgroundColor: Colors.grey[50],
            body: AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final current = controller.index;
                return Column(
                  children: [
                    // Top tabs under the main app bar title from AdminHomeScreen
                    const Material(
                      color: Colors.white,
                      elevation: 0.5,
                      child: TabBar(
                        indicatorColor: Colors.green,
                        labelColor: Colors.green,
                        unselectedLabelColor: Colors.grey,
                        tabs: [
                          Tab(text: 'Fields'),
                          Tab(text: 'Users'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          HeroMode(enabled: current == 0, child: const FieldManagerScreen()),
                          HeroMode(enabled: current == 1, child: const UserManagementScreen()),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}
