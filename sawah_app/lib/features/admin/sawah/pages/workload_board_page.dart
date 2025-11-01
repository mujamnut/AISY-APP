import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sawah_app/services/supabase_service.dart';

class WorkloadBoardPage extends StatefulWidget {
  const WorkloadBoardPage({super.key});

  @override
  State<WorkloadBoardPage> createState() => _WorkloadBoardPageState();
}

class _WorkloadBoardPageState extends State<WorkloadBoardPage> {
  bool _loading = true;
  final Map<String?, List<Map<String, dynamic>>> _tasksByStaff = {};
  final Map<String, Map<String, dynamic>> _staffById = {};
  int _threshold = 10; // overload threshold for 7 days
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Gate: only admin allowed
    try {
      final u = SupabaseService.client.auth.currentUser;
      if (u != null) {
        final role = await SupabaseService.getUserRole(u);
        _isAdmin = (role?.toLowerCase() == 'admin');
      }
    } catch (_) {}
    if (!_isAdmin) {
      if (mounted) setState(() {});
      return;
    }
    await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      // Staff list
      final staffRows = await SupabaseService.client
          .from('users')
          .select('id, name, email, role')
          .eq('role', 'staff');
      _staffById.clear();
      for (final r in (staffRows as List)) {
        final m = Map<String, dynamic>.from(r);
        _staffById[m['id'].toString()] = m;
      }

      // Tasks due next 7 days, excluding completed
      final now = DateTime.now();
      final end = now.add(const Duration(days: 7));
      final taskRows = await SupabaseService.client
          .from('tasks')
          .select('id,title,due_date,assigned_to,land_id,status')
          .gte('due_date', now.toIso8601String())
          .lt('due_date', end.toIso8601String())
          .neq('status', 'completed')
          .order('due_date');

      _tasksByStaff.clear();
      for (final r in (taskRows as List)) {
        final m = Map<String, dynamic>.from(r);
        final k = m['assigned_to']?.toString();
        _tasksByStaff.putIfAbsent(k, () => []);
        _tasksByStaff[k]!.add(m);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _staffLabel(String? staffId) {
    if (staffId == null) return 'Unassigned';
    final m = _staffById[staffId];
    if (m == null) return staffId;
    final name = (m['name'] ?? '').toString();
    if (name.isNotEmpty) return name;
    return (m['email'] ?? staffId).toString();
  }

  Future<void> _reassign(String taskId, String toStaffId) async {
    await SupabaseService.client
        .from('tasks')
        .update({'assigned_to': toStaffId})
        .eq('id', taskId);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Workload Board (7 Hari)')),
      body: !_isAdmin
          ? const Center(child: Text('Akses ditolak (Admin sahaja)'))
          : _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      const Text('Ambang overload:'),
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: _threshold,
                        items: const [5, 8, 10, 12, 15]
                            .map((v) => DropdownMenuItem(value: v, child: Text(v.toString())))
                            .toList(),
                        onChanged: (v) => setState(() => _threshold = v ?? _threshold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Groups
                  for (final entry in _tasksByStaff.entries)
                    _buildGroup(entry.key, entry.value)
                ],
              ),
            ),
    );
  }

  Widget _buildGroup(String? staffId, List<Map<String, dynamic>> tasks) {
    final overload = tasks.length > _threshold;
    final color = overload ? Colors.orange : Colors.green;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(_staffLabel(staffId), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withOpacity(.3)),
                  ),
                  child: Text('${tasks.length} due', style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
                ),
                const Spacer(),
                if (staffId == null)
                  TextButton.icon(
                    onPressed: tasks.isEmpty ? null : () async {
                      // Assign all unassigned to a random staff
                      if (_staffById.isEmpty) return;
                      final keys = _staffById.keys.toList();
                      final idx = DateTime.now().microsecondsSinceEpoch % keys.length;
                      final to = keys[idx];
                      for (final t in tasks) {
                        await SupabaseService.client.from('tasks').update({'assigned_to': to}).eq('id', t['id']);
                      }
                      await _load();
                    },
                    icon: const Icon(Icons.shuffle),
                    label: const Text('Assign Rawak'),
                  ),
              ],
            ),
            const Divider(),
            for (final t in tasks) _buildTaskRow(t, staffId)
          ],
        ),
      ),
    );
  }

  Widget _buildTaskRow(Map<String, dynamic> t, String? staffId) {
    final due = DateTime.tryParse((t['due_date'] ?? '').toString());
    final dueStr = due == null ? '-' : DateFormat('dd MMM HH:mm').format(due);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t['title'] ?? '-', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('Due: $dueStr', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              ],
            ),
          ),
          DropdownButton<String>(
            hint: const Text('Reassign'),
            value: null,
            items: _staffById.entries
                .map((e) => DropdownMenuItem<String>(
                      value: e.key,
                      child: Text(_staffLabel(e.key)),
                    ))
                .toList(),
            onChanged: (to) async {
              if (to == null) return;
              await _reassign(t['id'].toString(), to);
            },
          )
        ],
      ),
    );
  }
}
