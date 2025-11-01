import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../data/repositories/field_logs_repository.dart';
import '../../../../services/supabase_service.dart';

class AddLogBottomSheet extends StatefulWidget {
  const AddLogBottomSheet({super.key, required this.landId});
  final String landId;

  @override
  State<AddLogBottomSheet> createState() => _AddLogBottomSheetState();
}

class _AddLogBottomSheetState extends State<AddLogBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _observationController = TextEditingController();
  final _issueController = TextEditingController();
  XFile? _pickedImage;
  bool _submitting = false;

  @override
  void dispose() {
    _observationController.dispose();
    _issueController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (img != null) {
      setState(() => _pickedImage = img);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sesi pengguna tiada')));
      return;
    }
    setState(() => _submitting = true);
    try {
      String? photoUrl;
      if (_pickedImage != null) {
        photoUrl = await FieldLogsRepository.uploadPhoto(_pickedImage!, userId);
      }
      final ok = await FieldLogsRepository.addLog(
        landId: widget.landId,
        staffUserId: userId,
        observation: _observationController.text.trim(),
        issueType: _issueController.text.trim().isEmpty ? null : _issueController.text.trim(),
        photoUrl: photoUrl,
      );
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal tambah log')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          top: 16,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tambah Log Lapangan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _observationController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Pemerhatian / Catatan'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _issueController,
                decoration: const InputDecoration(labelText: 'Isu (pilihan), cth: penyakit, rumpai'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Ambil Gambar'),
                  ),
                  const SizedBox(width: 12),
                  if (_pickedImage != null)
                    const Icon(Icons.check_circle, color: Colors.green),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Simpan Log'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

