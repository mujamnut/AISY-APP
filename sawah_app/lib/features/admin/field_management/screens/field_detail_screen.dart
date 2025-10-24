import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../models/sawah.dart';
import '../data/lands_repository.dart';

class FieldDetailScreen extends StatefulWidget {
  const FieldDetailScreen({super.key, required this.landId});

  final String landId;

  @override
  State<FieldDetailScreen> createState() => _FieldDetailScreenState();
}

class _FieldDetailScreenState extends State<FieldDetailScreen> {
  late Future<Sawah?> _future;

  @override
  void initState() {
    super.initState();
    _future = LandsRepository.fetchById(widget.landId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Field Details'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _openEdit,
            child: const Text('Edit'),
          )
        ],
      ),
      body: FutureBuilder<Sawah?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: Text('Field tidak ditemui'));
          }

          final String status = data.status ?? (data.disewakan ? 'Inactive' : 'Active');
          final Color statusColor =
              (status.toLowerCase() == 'active') ? Colors.green : Colors.grey;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Divider(height: 1),
                _tile(label: 'Field ID/Code', value: data.id),
                const Divider(height: 1),
                _tile(label: 'Location', value: data.lokasi),
                _buildMap(data),
                const Divider(height: 1),
                _tile(label: 'Size', value: '${data.luasHektar} hectares'),
                const Divider(height: 1),
                _tile(label: 'Crop Type', value: data.cropType ?? '-'),
                const Divider(height: 1),
                _assignedStaffTile(
                  name: data.assignedStaffName ?? data.penyewa ?? '-',
                  avatarUrl: data.assignedStaffAvatarUrl,
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Current Status', style: TextStyle(fontSize: 16)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: status.toLowerCase() == 'active' ? Colors.green[100] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(status, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Bottom actions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            // TODO: assign staff flow
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Assign Staff - Coming soon')),
                            );
                          },
                          child: const Text('Assign Staff'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Close'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tile({required String label, required String value}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignedStaffTile({required String name, String? avatarUrl}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Assigned Staff', style: TextStyle(fontSize: 16)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: Colors.orange,
                backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty)
                    ? NetworkImage(avatarUrl)
                    : null,
                child: (avatarUrl == null || avatarUrl.isEmpty)
                    ? const Icon(Icons.person, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 8),
              Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMap(Sawah data) {
    if (data.lat == null || data.lng == null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Center(
            child: Text('Tiada koordinat'),
          ),
        ),
      );
    }

    final LatLng center = LatLng(data.lat!, data.lng!);
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey[300]!),
        ),
        clipBehavior: Clip.antiAlias,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 15,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
              subdomains: const ['a', 'b', 'c'],
              userAgentPackageName: 'com.example.sawah_app',
            ),
            MarkerLayer(markers: [
              Marker(
                point: center,
                width: 40,
                height: 40,
                child: const Icon(Icons.location_on, size: 36, color: Colors.red),
              )
            ])
          ],
        ),
      ),
    );
  }

  void _openEdit() async {
    final current = await _future;
    if (!mounted || current == null) return;

    final cropCtrl = TextEditingController(text: current.cropType ?? '');
    final statusCtrl = TextEditingController(text: current.status ?? '');
    final staffNameCtrl =
        TextEditingController(text: current.assignedStaffName ?? current.penyewa ?? '');
    final staffAvatarCtrl =
        TextEditingController(text: current.assignedStaffAvatarUrl ?? '');

    // ignore: use_build_context_synchronously
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Edit Field', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: cropCtrl,
                decoration: const InputDecoration(labelText: 'Crop Type'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: statusCtrl,
                decoration: const InputDecoration(labelText: 'Status'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: staffNameCtrl,
                decoration: const InputDecoration(labelText: 'Assigned Staff Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: staffAvatarCtrl,
                decoration: const InputDecoration(labelText: 'Assigned Staff Avatar URL'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop({
                      'crop_type': cropCtrl.text.trim().isEmpty ? null : cropCtrl.text.trim(),
                      'status': statusCtrl.text.trim().isEmpty ? null : statusCtrl.text.trim(),
                      'assigned_staff_name': staffNameCtrl.text.trim().isEmpty ? null : staffNameCtrl.text.trim(),
                      'assigned_staff_avatar_url': staffAvatarCtrl.text.trim().isEmpty ? null : staffAvatarCtrl.text.trim(),
                    });
                  },
                  child: const Text('Save'),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );

    if (result != null) {
      // remove nulls to avoid overwriting with null
      result.removeWhere((key, value) => value == null);
      final ok = await LandsRepository.updateById(current.id, result);
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Berjaya dikemaskini')),
        );
        setState(() {
          _future = LandsRepository.fetchById(widget.landId);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal kemaskini')),
        );
      }
    }
  }
}
