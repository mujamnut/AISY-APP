import 'package:flutter/material.dart';
import 'package:sawah_app/features/admin/sawah/controllers/sawah_detail_controller.dart';

class MapTab extends StatelessWidget {
  const MapTab({super.key, required this.controller});

  final SawahDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.map, size: 48),
          SizedBox(height: 8),
          Text('Peta & heat legend di sini'),
        ],
      ),
    );
  }
}

