import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/models/simplified_sawah_model.dart';
import '../../../admin/operations/data/tasks_repository.dart';

class FieldProgressScreen extends StatelessWidget {
  final SimplifiedSawah sawah;
  final List<TaskItem> tasks;

  const FieldProgressScreen({
    super.key,
    required this.sawah,
    required this.tasks,
  });

  @override
  Widget build(BuildContext context) {
    final List<_ProgressStep> steps = _generateProgressSteps(tasks);
    final _ProgressStep nextTask = steps.firstWhere(
      (s) => !s.completed,
      orElse: () => steps.last,
    );
    final LatLng center = _parseLatLng(sawah.lokasi ?? '');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress Tracker'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(child: Container()),
                    TextButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => FieldInfoDialog(sawah: sawah),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.green[800],
                        side: const BorderSide(color: Colors.green),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('View Detail'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: 160,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: center,
                      initialZoom: 15,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.sawah_app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: center,
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.green,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ...steps.map((step) => _ProgressStepWidget(step: step)),
              const SizedBox(height: 24),
              const Text(
                'Next Expected Task',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                nextTask?.title ?? '-',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                nextTask != null && !nextTask.completed
                    ? 'Expected on ${nextTask.dateLabel}'
                    : '-',
                style: const TextStyle(color: Colors.green, fontSize: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_ProgressStep> _generateProgressSteps(List<TaskItem> tasks) {
    final List<String> stepNames = [
      'Land Preparation',
      'Planting',
      'Fertilizing',
      'Spraying',
      'Harvesting',
    ];
    return stepNames.map((name) {
      final task = tasks.firstWhere(
        (t) => t.title.toLowerCase().contains(name.toLowerCase()),
        orElse: () => TaskItem(
          id: '',
          landId: '',
          title: name,
          description: '',
          assignedTo: '',
          status: 'pending',
          dueDate: null,
          createdAt: DateTime.now(),
        ),
      );
      final completed = task.status == 'completed';
      final dateLabel = completed
          ? 'Completed on ${_formatDate(task.dueDate)}'
          : 'Expected on ${_formatDate(task.dueDate)}';
      return _ProgressStep(
        icon: _getStepIcon(name),
        title: name,
        completed: completed,
        dateLabel: dateLabel,
      );
    }).toList();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}/${date.year}';
  }

  IconData _getStepIcon(String name) {
    switch (name) {
      case 'Land Preparation':
        return Icons.local_shipping_outlined;
      case 'Planting':
        return Icons.eco_outlined;
      case 'Fertilizing':
        return Icons.grass_outlined;
      case 'Spraying':
        return Icons.brush_outlined;
      case 'Harvesting':
        return Icons.grass_outlined;
      default:
        return Icons.task_alt;
    }
  }

  LatLng _parseLatLng(String lokasi) {
    // Contoh lokasi: "3.12345,101.12345" atau "lat,lng"
    try {
      final parts = lokasi.split(',');
      if (parts.length == 2) {
        final lat = double.tryParse(parts[0].trim()) ?? 0.0;
        final lng = double.tryParse(parts[1].trim()) ?? 0.0;
        return LatLng(lat, lng);
      }
    } catch (_) {}
    return const LatLng(0, 0);
  }
}

class _ProgressStep {
  final IconData icon;
  final String title;
  final bool completed;
  final String dateLabel;
  _ProgressStep({
    required this.icon,
    required this.title,
    required this.completed,
    required this.dateLabel,
  });
}

class _ProgressStepWidget extends StatelessWidget {
  final _ProgressStep step;
  const _ProgressStepWidget({required this.step});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            step.icon,
            color: step.completed ? Colors.green : Colors.grey,
            size: 28,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                step.dateLabel,
                style: TextStyle(
                  color: step.completed ? Colors.green : Colors.grey[700],
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FieldInfoDialog extends StatelessWidget {
  final SimplifiedSawah sawah;
  const FieldInfoDialog({super.key, required this.sawah});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Field Information',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
            ),
            const SizedBox(height: 18),
            _infoRow('Field Name', sawah.nama),
            _infoRow('Location', sawah.lokasi ?? 'Unknown'),
            _infoRow('Size', '${sawah.luasHektar} acres'),
            _infoRow('Lot Number', sawah.id),
            _infoRow('Area', '${sawah.luasHektar} acres'),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
