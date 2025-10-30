import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../core/theme/app_theme.dart';
import 'field_progress_dashboard.dart';

/// Demo screen to showcase Field Progress Dashboard with tabs
class FieldDashboardDemoScreen extends StatelessWidget {
  const FieldDashboardDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Field Dashboard Demo',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedArrowLeft01,
            color: Colors.black87,
            size: 24.0,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard dengan Tabs',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Berikut adalah Field Progress Dashboard dengan 3 tabs:',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 24),
            Expanded(
              child: FieldProgressDashboard(
                fields: [], // Demo data would go here
                progressSummaries: [], // Demo data would go here
                upcomingReminders: [], // Demo data would go here
                onRefresh: () {
                  // Demo refresh functionality
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}