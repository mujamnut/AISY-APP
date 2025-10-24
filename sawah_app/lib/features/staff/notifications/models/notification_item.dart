import 'package:flutter/material.dart';

class NotificationItem {
  final String id;
  final String title;
  final String subtitle;
  final String type; // e.g., 'task', 'status', 'weather'
  final DateTime createdAt;
  final bool read;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.createdAt,
    required this.read,
  });

  factory NotificationItem.fromMap(Map<String, dynamic> map) {
    return NotificationItem(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? map['heading'] ?? 'Notification').toString(),
      subtitle: (map['body'] ?? map['subtitle'] ?? '').toString(),
      type: (map['type'] ?? 'general').toString(),
      createdAt: _parseDate(map['created_at']) ?? DateTime.now(),
      read: (map['read'] == true) || (map['is_read'] == true) || (map['read'] == 1),
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    try {
      return DateTime.parse(v.toString());
    } catch (_) {
      return null;
    }
  }

  IconData get icon {
    switch (type.toLowerCase()) {
      case 'task':
        return Icons.assignment_outlined;
      case 'status':
        return Icons.check_circle_outline;
      case 'weather':
        return Icons.cloud_queue;
      default:
        return Icons.notifications_none;
    }
  }

  String get timeLabel {
    final now = DateTime.now();
    final diff = now.difference(createdAt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
  }
}
