import 'package:flutter/material.dart';
import 'package:sawah_app/services/supabase_service.dart';

class PhaseConfigPage extends StatefulWidget {
  const PhaseConfigPage({super.key});

  @override
  State<PhaseConfigPage> createState() => _PhaseConfigPageState();
}

class _PhaseConfigPageState extends State<PhaseConfigPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  bool _isAdmin = false;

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
      final resp = await SupabaseService.client
          .from('phase_config')
          .select('*')
          .order('phase');
      setState(() => _rows = List<Map<String, dynamic>>.from(resp));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveRow(Map<String, dynamic> row) async {
    await SupabaseService.client
        .from('phase_config')
        .update({
          'label': row['label'],
          'weight': row['weight'],
          'sla_days': row['sla_days'],
          'active': row['active'],
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('phase', row['phase']);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Phase config updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konfigurasi Fasa')),
      body: !_isAdmin
          ? const Center(child: Text('Akses ditolak (Admin sahaja)'))
          : _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, i) {
                final row = Map<String, dynamic>.from(_rows[i]);
                final weightCtrl = TextEditingController(text: (row['weight'] ?? 0).toString());
                final slaCtrl = TextEditingController(text: (row['sla_days'] ?? '').toString());
                final labelCtrl = TextEditingController(text: (row['label'] ?? '').toString());

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Fasa ${row['phase']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: labelCtrl,
                          decoration: const InputDecoration(labelText: 'Label'),
                          onChanged: (v) => row['label'] = v,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: weightCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Weight (0..1)'),
                                onChanged: (v) => row['weight'] = double.tryParse(v) ?? row['weight'],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: slaCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'SLA Days'),
                                onChanged: (v) => row['sla_days'] = int.tryParse(v) ?? row['sla_days'],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Switch(
                              value: row['active'] == true,
                              onChanged: (v) => setState(() => row['active'] = v),
                            ),
                            const Text('Aktifkan'),
                            const Spacer(),
                            ElevatedButton.icon(
                              onPressed: () async {
                                // Update local row before save
                                row['weight'] = double.tryParse(weightCtrl.text) ?? row['weight'];
                                row['sla_days'] = int.tryParse(slaCtrl.text) ?? row['sla_days'];
                                row['label'] = labelCtrl.text;
                                await _saveRow(row);
                              },
                              icon: const Icon(Icons.save),
                              label: const Text('Simpan'),
                            )
                          ],
                        )
                      ],
                    ),
                  ),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemCount: _rows.length,
            ),
    );
  }
}
