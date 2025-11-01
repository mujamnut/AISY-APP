import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';

class PriorityAlerts extends StatelessWidget {
  final VoidCallback onSeeAll;
  const PriorityAlerts({super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HugeIcon(icon: HugeIcons.strokeRoundedAlertCircle, color: Colors.red, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Priority Alerts',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const Spacer(),
              TextButton(onPressed: onSeeAll, child: const Text('Lihat semua')),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                child: const HugeIcon(icon: HugeIcons.strokeRoundedAlertCircle, color: Colors.white, size: 20),
              ),
              title: const Text('3 Overdue Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Requires immediate attention'),
              trailing: const HugeIcon(icon: HugeIcons.strokeRoundedNotification02, size: 18, color: Colors.red),
              onTap: onSeeAll,
            ),
          ),
        ],
      ).animate().fadeIn(delay: 300.ms),
    );
  }
}
