import 'package:flutter/material.dart';
import 'package:sawah_app/services/supabase_service.dart';

class CronConfigPage extends StatefulWidget {
  const CronConfigPage({super.key});

  @override
  State<CronConfigPage> createState() => _CronConfigPageState();
}

class _CronConfigPageState extends State<CronConfigPage> {
  bool _loading = true;
  bool _isAdmin = false;

  final _progressMin = TextEditingController();
  final _progressDays = TextEditingController();
  final _loadThreshold = TextEditingController();
  final _reminderHours = TextEditingController();
  final _nudgeDays = TextEditingController();
  final _minProgressNudge = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Gate: only admin users can access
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
      final resp = await SupabaseService.client.from('cron_config').select('*').eq('id', 1).maybeSingle();
      final m = (resp ?? {});
      _progressMin.text = (m['progress_alert_min'] ?? 20).toString();
      _progressDays.text = (m['progress_alert_days'] ?? 14).toString();
      _loadThreshold.text = (m['load_alert_threshold'] ?? 10).toString();
      _reminderHours.text = (m['due_reminder_hours'] ?? '24,4').toString();
      _nudgeDays.text = (m['nudge_days'] ?? 3).toString();
      _minProgressNudge.text = (m['min_progress_nudge'] ?? 10).toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final map = {
      'id': 1,
      'progress_alert_min': int.tryParse(_progressMin.text) ?? 20,
      'progress_alert_days': int.tryParse(_progressDays.text) ?? 14,
      'load_alert_threshold': int.tryParse(_loadThreshold.text) ?? 10,
      'due_reminder_hours': _reminderHours.text.trim(),
      'nudge_days': int.tryParse(_nudgeDays.text) ?? 3,
      'min_progress_nudge': int.tryParse(_minProgressNudge.text) ?? 10,
      'updated_at': DateTime.now().toIso8601String(),
    };
    await SupabaseService.client.from('cron_config').upsert(map);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Konfigurasi disimpan')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konfigurasi Cron/Alerts')),
      body: !_isAdmin
          ? const Center(child: Text('Akses ditolak (Admin sahaja)'))
          : _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _field('Progress minimum (%)', _progressMin),
                _field('Progress hari sebelum alert', _progressDays),
                _field('Ambang beban staf (7 hari)', _loadThreshold),
                _field('Due reminder hours (comma)', _reminderHours),
                _field('Nudge days (stale)', _nudgeDays),
                _field('Min progress for nudge', _minProgressNudge),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: const Text('Simpan'),
                )
              ],
            ),
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}
