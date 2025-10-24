import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../services/supabase_service.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _loading = true);
    try {
      final data = await SupabaseService.client
          .from('notifications')
          .select()
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        _items = (data as List).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load notifications: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllAsRead() async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      // Try to persist if the table has an is_read column; ignore errors if it doesn't.
      try {
        await SupabaseService.client
            .from('notifications')
            .update({'is_read': true})
            .neq('is_read', true);
      } catch (_) {
        // ignore if column not present or RLS forbids
      }

      if (!mounted) return;
      setState(() {
        _items = _items.map((n) {
          final copy = Map<String, dynamic>.from(n);
          copy['is_read'] = true;
          return copy;
        }).toList();
      });
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  String _titleOf(Map<String, dynamic> n) {
    final v = n['title'] ?? n['action'] ?? n['type'];
    return (v is String && v.trim().isNotEmpty) ? v : 'Notification';
  }

  String _subtitleOf(Map<String, dynamic> n) {
    final v = n['description'] ?? n['message'] ?? n['note'] ?? n['body'];
    return v is String ? v : '';
  }

  DateTime? _createdAtOf(Map<String, dynamic> n) {
    final v = n['created_at'];
    if (v is String) return DateTime.tryParse(v);
    if (v is DateTime) return v;
    return null;
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    return DateFormat('dd MMM yyyy, HH:mm').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton.icon(
            onPressed: _items.isEmpty || _updating ? null : _markAllAsRead,
            icon: const Icon(Icons.mark_email_read_outlined),
            label: const Text('Mark all as read'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: _items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('No notifications')),
                      ],
                    )
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(height: 0),
                      itemBuilder: (context, index) {
                        final n = _items[index];
                        final createdAt = _createdAtOf(n);
                        final isRead = n['is_read'] == true;
                        return ListTile(
                          leading: Icon(
                            isRead ? Icons.notifications_none : Icons.notification_important,
                            color: isRead ? Colors.grey : Colors.redAccent,
                          ),
                          title: Text(
                            _titleOf(n),
                            style: TextStyle(
                              fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_subtitleOf(n).isNotEmpty) Text(_subtitleOf(n)),
                              if (createdAt != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    _formatTime(createdAt),
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ),
                            ],
                          ),
                          onTap: () {
                            // Optional: open detail or mark single as read
                          },
                        );
                      },
                    ),
            ),
    );
  }
}
