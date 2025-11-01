import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sawah_app/core/models/simplified_sawah_model.dart';
import 'package:sawah_app/data/repositories/simplified_sawah_repository.dart';
import 'package:sawah_app/core/utils/logger.dart';

/// Add/Edit Sawah Page with Clean Architecture
///
/// Uses SimplifiedSawah model and SimplifiedSawahRepository
/// Following Clean Architecture principles
class AddEditSawahPage extends StatefulWidget {
  final SimplifiedSawah? sawah;

  const AddEditSawahPage({super.key, this.sawah});

  @override
  State<AddEditSawahPage> createState() => _AddEditSawahPageState();
}

class _AddEditSawahPageState extends State<AddEditSawahPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isSaving = false;

  // Form controllers
  late final TextEditingController _nameController;
  late final TextEditingController _areaController;
  late final TextEditingController _locationController;
  late final TextEditingController _staffNameController;
  late final TextEditingController _notesController;

  // Form values
  String _selectedCropType = 'Padi';
  String _selectedStatus = 'Active';
  DateTime? _leaseStart;
  DateTime? _leaseEnd;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _estimatedHarvestDate;
  double _progressPercent = 0.0;
  String _selectedPhase = 'penyediaan_tanah';

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  void _initializeForm() {
    final sawah = widget.sawah;

    _nameController = TextEditingController(text: sawah?.name ?? '');
    _areaController = TextEditingController(
        text: sawah?.areaHectares?.toStringAsFixed(1) ?? '');
    _locationController = TextEditingController(text: sawah?.lokasi ?? '');
    _staffNameController = TextEditingController(text: sawah?.assignedStaffName ?? '');
    _notesController = TextEditingController(text: sawah?.cropType ?? '');

    // Set initial values if editing
    if (sawah != null) {
      _selectedCropType = sawah.cropType ?? 'Padi';
      _selectedStatus = sawah.lifecycleStatus ?? 'Active';
      _leaseStart = sawah.leaseStart;
      _leaseEnd = sawah.leaseEnd;
      _startDate = sawah.startDate;
      _endDate = sawah.endDate;
      _estimatedHarvestDate = sawah.estimatedHarvestDate;
      _progressPercent = sawah.progressPercent;
      _selectedPhase = sawah.currentPhase ?? 'penyediaan_tanah';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _locationController.dispose();
    _staffNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Text(
        widget.sawah == null ? 'Tambah Sawah' : 'Edit Sawah',
        style: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () => _handleBackNavigation(),
      ),
      actions: [
        if (widget.sawah != null)
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _showDeleteConfirmation,
          ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic Information Section
            _buildSectionCard(
              'Maklumat Asas',
              [
                _buildTextField(
                  'Nama Sawah',
                  _nameController,
                  'Masukkan nama sawah',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama sawah diperlukan';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildNumberField(
                  'Luas (Hektar)',
                  _areaController,
                  '0.0',
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Luas diperlukan';
                    }
                    final area = double.tryParse(value);
                    if (area == null || area <= 0) {
                      return 'Luas mesti lebih dari 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  'Lokasi',
                  _locationController,
                  'Masukkan lokasi sawah',
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Crop Information Section
            _buildSectionCard(
              'Maklumat Tanaman',
              [
                _buildDropdownField(
                  'Jenis Tanaman',
                  _selectedCropType,
                  ['Padi', 'Jagung', 'Sayuran', 'Lain-lain'],
                  (value) => setState(() => _selectedCropType = value),
                ),
                const SizedBox(height: 16),
                _buildDropdownField(
                  'Status',
                  _selectedStatus,
                  ['Active', 'Complete', 'Overdue'],
                  (value) => setState(() => _selectedStatus = value),
                ),
                const SizedBox(height: 16),
                _buildDateField(
                  'Tarikh Anggaran Tuai',
                  _estimatedHarvestDate,
                  (date) => setState(() => _estimatedHarvestDate = date),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Lifecycle Section
            _buildSectionCard(
              'Kitar Hayat',
              [
                _buildPhaseDropdown(),
                const SizedBox(height: 16),
                _buildProgressSlider(),
                const SizedBox(height: 16),
                _buildLifecycleDates(),
              ],
            ),

            const SizedBox(height: 16),

            // Lease Information Section
            _buildSectionCard(
              'Maklumat Sewa',
              [
                _buildLeaseDates(),
                const SizedBox(height: 16),
                _buildTextField(
                  'Staf Bertanggungjawab',
                  _staffNameController,
                  'Nama staf yang bertanggungjawab',
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveSawah,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        widget.sawah == null ? 'Tambah Sawah' : 'Kemaskini Sawah',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    String hintText, {
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.green),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField(
    String label,
    TextEditingController controller,
    String hintText, {
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
          ],
          decoration: InputDecoration(
            hintText: hintText,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.green),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField(
    String label,
    String value,
    List<String> items,
    Function(String) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              items: items.map((String item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  onChanged(newValue);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhaseDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fasa Semasa',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedPhase,
              items: [
                'penyediaan_tanah',
                'penanaman',
                'penjagaan',
                'penuaian',
                'pasca_penuaian',
              ].map((String phase) {
                String displayName = phase.replaceAll('_', ' ').toUpperCase();
                displayName = displayName.split(' ').map((word) =>
                  word[0].toUpperCase() + word.substring(1).toLowerCase()
                ).join(' ');

                return DropdownMenuItem<String>(
                  value: phase,
                  child: Text(displayName),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() => _selectedPhase = newValue);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kemajuan: ${_progressPercent.toStringAsFixed(1)}%',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Colors.green,
            inactiveTrackColor: Colors.grey[300],
            thumbColor: Colors.green,
            overlayColor: Colors.green.withValues(alpha: 0.2),
          ),
          child: Slider(
            value: _progressPercent,
            min: 0.0,
            max: 100.0,
            divisions: 20,
            onChanged: (double value) {
              setState(() => _progressPercent = value);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(
    String label,
    DateTime? selectedDate,
    Function(DateTime?) onDateSelected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(selectedDate, onDateSelected),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  selectedDate != null
                      ? '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'
                      : 'Pilih tarikh',
                  style: TextStyle(
                    color: selectedDate != null ? Colors.black87 : Colors.grey,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.arrow_drop_down, color: Colors.grey),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLifecycleDates() {
    return Column(
      children: [
        _buildDateField(
          'Tarikh Mula',
          _startDate,
          (date) => setState(() => _startDate = date),
        ),
        const SizedBox(height: 16),
        _buildDateField(
          'Tarikh Tamat',
          _endDate,
          (date) => setState(() => _endDate = date),
        ),
      ],
    );
  }

  Widget _buildLeaseDates() {
    return Column(
      children: [
        _buildDateField(
          'Tarikh Mula Sewa',
          _leaseStart,
          (date) => setState(() => _leaseStart = date),
        ),
        const SizedBox(height: 16),
        _buildDateField(
          'Tarikh Tamat Sewa',
          _leaseEnd,
          (date) => setState(() => _leaseEnd = date),
        ),
      ],
    );
  }

  Future<void> _selectDate(
    DateTime? currentDate,
    Function(DateTime?) onDateSelected,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: currentDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      onDateSelected(picked);
    }
  }

  Future<void> _saveSawah() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final sawahData = SimplifiedSawah(
        id: widget.sawah?.id ?? '',
        name: _nameController.text.trim(),
        areaHectares: double.tryParse(_areaController.text) ?? 0.0,
        locationJson: _locationController.text.trim().isNotEmpty
            ? _locationController.text.trim()
            : null,
        cropType: _selectedCropType,
        lifecycleStatus: _selectedStatus,
        currentPhase: _selectedPhase,
        progressPercent: _progressPercent,
        leaseStart: _leaseStart,
        leaseEnd: _leaseEnd,
        startDate: _startDate,
        endDate: _endDate,
        estimatedHarvestDate: _estimatedHarvestDate,
        assignedStaffName: _staffNameController.text.trim().isNotEmpty
            ? _staffNameController.text.trim()
            : null,
        createdAt: widget.sawah?.createdAt ?? DateTime.now(),
      );

      SimplifiedSawah savedSawah;

      if (widget.sawah == null) {
        // Create new
        savedSawah = await SimplifiedSawahRepository.create(sawahData);
        Logger.info('Created new sawah: ${savedSawah.name}');
      } else {
        // Update existing
        savedSawah = await SimplifiedSawahRepository.update(sawahData.copyWith(
          id: widget.sawah!.id,
        ));
        Logger.info('Updated sawah: ${savedSawah.name}');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.sawah == null
                ? 'Sawah berjaya ditambah!'
                : 'Sawah berjaya dikemaskini!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, savedSawah);
    } catch (e) {
      Logger.error('Error saving sawah: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _showDeleteConfirmation() async {
    if (widget.sawah == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Sawah'),
        content: Text(
            'Adakah anda pasti mahu memadam sawah "${widget.sawah!.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Padam'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _deleteSawah();
    }
  }

  Future<void> _deleteSawah() async {
    if (widget.sawah == null) return;

    setState(() => _isLoading = true);

    try {
      final success = await SimplifiedSawahRepository.delete(widget.sawah!.id);

      if (success) {
        Logger.info('Deleted sawah: ${widget.sawah!.name}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sawah berjaya dipadam'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate deletion
        }
      } else {
        throw Exception('Failed to delete sawah');
      }
    } catch (e) {
      Logger.error('Error deleting sawah: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memadam sawah: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleBackNavigation() {
    // Check if form has unsaved changes
    final hasChanges = _nameController.text.trim() != (widget.sawah?.name ?? '') ||
        _areaController.text.trim() != (widget.sawah?.areaHectares?.toString() ?? '');

    if (hasChanges) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Perubahan Tidak Disimpan'),
          content: const Text('Anda mempunyai perubahan yang belum disimpan. Terus keluar?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keluar'),
            ),
          ],
        ),
      ).then((_) {
        if (mounted) Navigator.pop(context);
      });
    } else {
      Navigator.pop(context);
    }
  }
}