import 'package:flutter/material.dart';
import 'package:sawah_app/features/admin/sawah/controllers/sawah_detail_controller.dart';

class ActivityTab extends StatelessWidget {
  const ActivityTab({super.key, required this.controller});

  final SawahDetailController controller;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Text('Catatan lapangan & aktiviti staf'),
        ],
      ),
    );
  }
}

