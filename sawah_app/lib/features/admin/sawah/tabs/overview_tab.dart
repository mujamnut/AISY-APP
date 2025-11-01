import 'package:flutter/material.dart';
import 'package:sawah_app/features/admin/sawah/controllers/sawah_detail_controller.dart';

class OverviewTab extends StatelessWidget {
  const OverviewTab({super.key, required this.controller});

  final SawahDetailController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Icon(controller.online ? Icons.wifi : Icons.wifi_off, color: controller.online ? Colors.green : Colors.red),
              const SizedBox(width: 8),
              Text(controller.online ? 'Dalam Talian' : 'Luar Talian'),
              const Spacer(),
              Text(controller.lastUpdated == null ? '' : 'Kemaskini: ${controller.lastUpdated}')
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Ringkasan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('KPI utama, status semasa, dan kemajuan.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

