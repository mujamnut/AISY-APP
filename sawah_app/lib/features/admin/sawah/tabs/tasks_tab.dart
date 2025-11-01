import 'package:flutter/material.dart';
import 'package:sawah_app/features/admin/sawah/controllers/sawah_detail_controller.dart';

class TasksTab extends StatelessWidget {
  const TasksTab({super.key, required this.controller});

  final SawahDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final phase in [1, 2, 3, 4]) ...[
                _PhaseHeader(phase: phase),
                const SizedBox(height: 6),
                ...controller.tasksByPhase[phase]!.map((t) => _TaskTile(task: t)).toList(),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        if (controller.hasMore)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ElevatedButton(
              onPressed: controller.loadMoreTasks,
              child: const Text('Lihat lagi'),
            ),
          ),
      ],
    );
  }
}

class _PhaseHeader extends StatelessWidget {
  const _PhaseHeader({required this.phase});
  final int phase;

  String get label => switch (phase) {
        1 => 'Fasa 1 — Penyediaan Tanah',
        2 => 'Fasa 2 — Penanaman',
        3 => 'Fasa 3 — Penjagaan',
        4 => 'Fasa 4 — Penuaian',
        _ => 'Fasa',
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task});
  final dynamic task; // Replace with your TaskEntity/TaskModel

  @override
  Widget build(BuildContext context) {
    final title = (task is Map && task['title'] != null) ? task['title'].toString() : 'Tugasan';
    final status = (task is Map && task['status'] != null) ? task['status'].toString() : 'pending';
    return ListTile(
      title: Text(title),
      subtitle: Text('Status: $status'),
    );
  }
}

