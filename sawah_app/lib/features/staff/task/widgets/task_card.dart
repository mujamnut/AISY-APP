import 'package:flutter/material.dart';
import '../models/task_item_data.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.data, this.supabaseStatus, this.onAction, this.onAddLog});

  final TaskItemData data;
  final String? supabaseStatus;
  final VoidCallback? onAction;
  final VoidCallback? onAddLog;

  @override
  Widget build(BuildContext context) {
    final Color statusColor = switch (data.status) {
      TaskStatus.pending => Colors.orange,
      TaskStatus.inProgress => Colors.blue,
      TaskStatus.completed => Colors.green,
    };

    final String statusLabel = switch (data.status) {
      TaskStatus.pending => 'Pending',
      TaskStatus.inProgress => 'In Progress',
      TaskStatus.completed => 'Completed',
    };

    final bool isCompleted = data.status == TaskStatus.completed;
    final String buttonLabel = isCompleted ? 'View' : 'Mark Done';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 96,
            height: 80,
            decoration: BoxDecoration(
              color: data.color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.landscape, color: Colors.green[700], size: 36),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (supabaseStatus != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 2),
                    child: Text(
                      'Status (Supabase): $supabaseStatus',
                      style: const TextStyle(fontSize: 10, color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  data.plot,
                  style: TextStyle(color: Colors.black.withOpacity(0.6)),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 16,
                      color: Colors.black.withOpacity(0.6),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      data.dueLabel,
                      style: TextStyle(color: Colors.black.withOpacity(0.6)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 36,
                    child: ElevatedButton.icon(
                      onPressed: onAction,
                      icon: Icon(
                        isCompleted ? Icons.visibility : Icons.check,
                      ),
                      label: Text(buttonLabel),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (onAddLog != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: onAddLog,
                      icon: const Icon(Icons.note_add),
                      label: const Text('Tambah Log'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
