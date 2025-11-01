import 'package:flutter/material.dart';
import 'package:sawah_app/services/supabase_service.dart';

class TaskTemplatesPage extends StatefulWidget {
  const TaskTemplatesPage({super.key});

  @override
  State<TaskTemplatesPage> createState() => _TaskTemplatesPageState();
}

class _TaskTemplatesPageState extends State<TaskTemplatesPage> {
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
          .from('task_templates')
          .select('*')
          .order('phase')
          .order('title');
      setState(() => _rows = List<Map<String, dynamic>>.from(resp));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _delete(String id) async {
    await SupabaseService.client.from('task_templates').delete().eq('id', id);
    await _load();
  }

  Future<void> _save(Map<String, dynamic> data, {bool isNew = false}) async {
    final map = {
      'phase': data['phase'],
      'crop_type': (data['crop_type'] as String?)?.trim().isEmpty == true ? null : data['crop_type'],
      'title': data['title'],
      'description': data['description'],
      'due_offset_days': data['due_offset_days'],
      'requires_proof': data['requires_proof'] == true,
      'active': data['active'] == false ? false : true,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (isNew) {
      map['created_at'] = DateTime.now().toIso8601String();
      await SupabaseService.client.from('task_templates').insert(map);
    } else {
      await SupabaseService.client
          .from('task_templates')
          .update(map)
          .eq('id', data['id']);
    }
    await _load();
  }

  void _showEditSheet({Map<String, dynamic>? row}) {
    final data = {
      'id': row?['id'],
      'phase': (row?['phase'] ?? 1) as int,
      'crop_type': (row?['crop_type'] ?? '')?.toString() ?? '',
      'title': (row?['title'] ?? '')?.toString() ?? '',
      'description': (row?['description'] ?? '')?.toString() ?? '',
      'due_offset_days': (row?['due_offset_days'] ?? 7) as int,
      'requires_proof': (row?['requires_proof'] ?? false) as bool,
      'active': (row?['active'] ?? true) as bool,
    };

    final titleCtrl = TextEditingController(text: data['title']);
    final descCtrl = TextEditingController(text: data['description']);
    final cropCtrl = TextEditingController(text: data['crop_type']);
    final dueCtrl = TextEditingController(text: data['due_offset_days'].toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (c) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(c).viewInsets.bottom,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(row == null ? 'Tambah Template' : 'Edit Template',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    Row(children: [
                      const Text('Fasa'),
                      const SizedBox(width: 12),
                      DropdownButton<int>(
                        value: data['phase'],
                        items: const [1, 2, 3, 4]
                            .map((p) => DropdownMenuItem(value: p, child: Text(p.toString())))
                            .toList(),
                        onChanged: (v) => setSheetState(() => data['phase'] = v ?? 1),
                      ),
                      const Spacer(),
                      Row(children: [
                        const Text('Aktif'),
                        Switch(
                          value: data['active'] == true,
                          onChanged: (v) => setSheetState(() => data['active'] = v),
                        ),
                      ])
                    ]),
                    TextField(
                      controller: cropCtrl,
                      decoration: const InputDecoration(labelText: 'Crop Type (opsyenal)'),
                      onChanged: (v) => data['crop_type'] = v,
                    ),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Tajuk Tugasan'),
                      onChanged: (v) => data['title'] = v,
                    ),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(labelText: 'Deskripsi (opsyenal)'),
                      onChanged: (v) => data['description'] = v,
                    ),
                    Row(children: [
                      Expanded(
                        child: TextField(
                          controller: dueCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Due Offset (hari)'),
                          onChanged: (v) => data['due_offset_days'] = int.tryParse(v) ?? data['due_offset_days'],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Row(children: [
                        const Text('Perlu Bukti'),
                        Switch(
                          value: data['requires_proof'] == true,
                          onChanged: (v) => setSheetState(() => data['requires_proof'] = v),
                        ),
                      ])
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Batal'),
                      ),
                      const Spacer(),
                      if (row != null)
                        TextButton(
                          onPressed: () async {
                            await _delete(row['id'].toString());
                            if (mounted) Navigator.pop(c);
                          },
                          child: const Text('Padam', style: TextStyle(color: Colors.red)),
                        ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          data['title'] = titleCtrl.text.trim();
                          data['description'] = descCtrl.text.trim();
                          data['crop_type'] = cropCtrl.text.trim();
                          data['due_offset_days'] = int.tryParse(dueCtrl.text) ?? data['due_offset_days'];
                          await _save(data, isNew: row == null);
                          if (mounted) Navigator.pop(c);
                        },
                        child: const Text('Simpan'),
                      )
                    ])
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Task Templates')),
      body: !_isAdmin
          ? const Center(child: Text('Akses ditolak (Admin sahaja)'))
          : _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemBuilder: (_, i) {
                final r = _rows[i];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                  title: Text(r['title'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Fasa ${r['phase']} • Offset ${r['due_offset_days']} hari • ${r['active'] == true ? 'Aktif' : 'Nyahaktif'}'),
                      if (r['crop_type'] != null) Text('Crop: ${r['crop_type']}'),
                      if (r['requires_proof'] == true) const Text('Memerlukan bukti', style: TextStyle(color: Colors.orange)),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showEditSheet(row: r),
                  ),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemCount: _rows.length,
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEditSheet(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
