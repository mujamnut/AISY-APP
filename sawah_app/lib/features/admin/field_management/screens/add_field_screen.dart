import 'package:flutter/material.dart';
import '../../../../models/user.dart';
import '../../../../services/repositories.dart';

class AddFieldScreen extends StatefulWidget {
  const AddFieldScreen({super.key});

  static const routeName = '/add-field';

  @override
  State<AddFieldScreen> createState() => _AddFieldScreenState();
}

class _AddFieldScreenState extends State<AddFieldScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fieldCodeController = TextEditingController();
  final _locationController = TextEditingController();
  final _sizeController = TextEditingController();
  final _clientSearchController = TextEditingController();

  final _userRepo = UserRepository();
  List<AppUser> _allClients = [];
  List<AppUser> _filteredClients = [];
  AppUser? _selectedClient;
  bool _loadingClients = false;
  bool _showClientSuggestions = false;

  String? _selectedStatus = 'Active';
  final List<String> _statusOptions = ['Active', 'Inactive', 'Scheduled', 'Harvested'];
  String? _selectedUnit = 'Hectare';
  final List<String> _unitOptions = ['Hectare', 'Acre', 'Ekar'];


  @override
  void dispose() {
    _fieldCodeController.dispose();
    _locationController.dispose();
    _sizeController.dispose();
    _clientSearchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  Future<void> _loadClients() async {
    setState(() => _loadingClients = true);
    try {
      final clients = await _userRepo.listClients();
      setState(() {
        _allClients = clients;
        _filteredClients = clients;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat senarai client: $e')),
      );
    } finally {
      if (mounted) setState(() => _loadingClients = false);
    }
  }

  void _filterClients(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredClients = _allClients;
      });
      return;
    }
    final q = query.toLowerCase();
    setState(() {
      _filteredClients = _allClients
          .where((u) =>
              u.name.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q))
          .toList();
    });
  }

  void _saveField() {
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sila pilih client terlebih dahulu.')),
      );
      return;
    }
    if (_formKey.currentState!.validate()) {
      // TODO: Implement save logic
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Field saved for ${_selectedClient!.name}! (stub)')),
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Add New Field'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Client'),
              const SizedBox(height: 8),
              _buildClientSearch(),
              if (_showClientSuggestions) _buildClientSuggestions(),
              const SizedBox(height: 16),
              if (_selectedClient != null) _buildSelectedClientCard(_selectedClient!),
              const SizedBox(height: 24),
              _buildTextField(
                  label: 'Field Code',
                  controller: _fieldCodeController,
                  hint: 'F-12345-001'),
              const SizedBox(height: 16),
              _buildTextField(
                  label: 'Location',
                  controller: _locationController,
                  hint: 'Enter address or GPS coordinates'),
              const SizedBox(height: 8),
              _buildMapPlaceholder(),
              const SizedBox(height: 16),
              _buildSizeAndUnit(),
              const SizedBox(height: 16),
              _buildStatusDropdown(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildActionButtons(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
  }

  Widget _buildClientSearch() {
    return TextFormField(
      controller: _clientSearchController,
      onTap: () => setState(() => _showClientSuggestions = true),
      onChanged: (v) {
        setState(() => _showClientSuggestions = true);
        _filterClients(v);
      },
      decoration: InputDecoration(
        hintText: _loadingClients ? 'Loading clients…' : 'Search Client (ID - Name)',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: _clientSearchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _clientSearchController.clear();
                  _filterClients('');
                  setState(() => _showClientSuggestions = false);
                },
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildSelectedClientCard(AppUser user) {
    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green[100],
          child: Text(
            (user.name.isNotEmpty ? user.name[0] : '?').toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(user.name),
        subtitle: Text(user.email),
        trailing: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => setState(() => _selectedClient = null),
        ),
      ),
    );
  }

  Widget _buildClientSuggestions() {
    if (_loadingClients) {
      return const Padding(
        padding: EdgeInsets.only(top: 8.0),
        child: LinearProgressIndicator(minHeight: 2),
      );
    }
    final items = _filteredClients.take(8).toList();
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 8.0),
        child: Text('No clients found', style: TextStyle(color: Colors.grey)),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      constraints: const BoxConstraints(maxHeight: 240),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final user = items[index];
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.green[100],
              child: Text(
                (user.name.isNotEmpty ? user.name[0] : '?').toUpperCase(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(user.email, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () {
              setState(() {
                _selectedClient = user;
                _clientSearchController.text = user.name;
                _showClientSuggestions = false;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter a $label';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildMapPlaceholder() {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
        image: const DecorationImage(
          image: AssetImage('assets/images/rice_field_background.png'),
          fit: BoxFit.cover,
          opacity: 0.3,
        )
      ),
      child: const Center(
        child: Text('Map Preview', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSizeAndUnit() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildTextField(
            label: 'Size',
            controller: _sizeController,
            hint: 'e.g., 1.5',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Unit'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedUnit,
                items: _unitOptions
                    .map((label) => DropdownMenuItem(
                          value: label,
                          child: Text(label),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedUnit = value;
                  });
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Field Status'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _selectedStatus,
          items: _statusOptions
              .map((status) => DropdownMenuItem(
                    value: status,
                    child: Text(status),
                  ))
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedStatus = value;
            });
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12).copyWith(bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _saveField,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Save Field'),
            ),
          ),
        ],
      ),
    );
  }
}
