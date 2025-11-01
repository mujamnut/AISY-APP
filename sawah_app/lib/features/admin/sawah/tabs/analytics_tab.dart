import 'package:flutter/material.dart';
import 'package:sawah_app/features/admin/sawah/controllers/sawah_detail_controller.dart';

class AnalyticsTab extends StatelessWidget {
  const AnalyticsTab({super.key, required this.controller});

  final SawahDetailController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Text('Analitik KPI & trend'),
        SizedBox(height: 8),
        Text('Tambah filter tarikh (7/14/30 hari)'),
      ],
    );
  }
}

