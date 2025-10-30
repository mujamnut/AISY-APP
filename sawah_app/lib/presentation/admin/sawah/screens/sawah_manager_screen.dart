import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/models/simplified_sawah_model.dart';
import '../../../../data/repositories/simplified_sawah_repository.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/theme/app_theme.dart';
import '../screens/add_field_screen.dart';
import '../pages/sawah_detail_page.dart';

/// Simplified Field Manager Screen using Clean Architecture
///
/// This screen uses SimplifiedSawah model and SimplifiedSawahRepository
/// for better maintainability and less complexity
class SawahManagerScreen extends StatefulWidget {
  const SawahManagerScreen({super.key});

  @override
  State<SawahManagerScreen> createState() => _SawahManagerScreenState();
}

class _SawahManagerScreenState extends State<SawahManagerScreen> {
  List<SimplifiedSawah> _sawahList = [];
  List<SimplifiedSawah> _filteredSawahList = [];
  bool _isLoading = true;
  bool _isSelectMode = false;
  final Set<String> _selectedSawahIds = {};
  bool _isSelectAll = false;

  final TextEditingController _searchController = TextEditingController();

  // Filter states
  String _selectedCropFilter = 'All';
  String _selectedStatusFilter = 'All';
  double? _minArea;
  double? _maxArea;

  @override
  void initState() {
    super.initState();
    _loadSawahList();
    _searchController.addListener(_filterSawah);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterSawah);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSawahList() async {
    try {
      setState(() => _isLoading = true);
      final sawahList = await SimplifiedSawahRepository.getAll();

      setState(() {
        _sawahList = sawahList;
        _filteredSawahList = sawahList;
        _isLoading = false;
      });

      Logger.info('Loaded ${sawahList.length} sawah records');
    } catch (e) {
      Logger.error('Error loading sawah list: $e');
      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading sawah: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _filterSawah() async {
    try {
      setState(() => _isLoading = true);

      final searchQuery = _searchController.text.trim();
      final cropType = _selectedCropFilter == 'All' ? null : _selectedCropFilter;
      final lifecycleStatus = _selectedStatusFilter == 'All' ? null : _selectedStatusFilter;

      final filteredList = await SimplifiedSawahRepository.search(
        query: searchQuery.isNotEmpty ? searchQuery : null,
        cropType: cropType,
        lifecycleStatus: lifecycleStatus,
        minArea: _minArea,
        maxArea: _maxArea,
        limit: 100,
      );

      setState(() {
        _filteredSawahList = filteredList;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error filtering sawah: $e');
      setState(() {
        _isLoading = false;
        _filteredSawahList = _sawahList; // Fallback to original list
      });
    }
  }

  // Selection mode methods
  void _enterSelectMode() {
    setState(() => _isSelectMode = true);
  }

  void _exitSelectMode() {
    setState(() {
      _isSelectMode = false;
      _selectedSawahIds.clear();
      _isSelectAll = false;
    });
  }

  void _toggleSawahSelection(String sawahId) {
    setState(() {
      if (_selectedSawahIds.contains(sawahId)) {
        _selectedSawahIds.remove(sawahId);
      } else {
        _selectedSawahIds.add(sawahId);
      }

      // Update select all state
      _isSelectAll = _selectedSawahIds.length == _filteredSawahList.length;
    });
  }

  void _toggleSelectAll() {
    setState(() {
      if (_isSelectAll) {
        // Deselect all
        _selectedSawahIds.clear();
        _isSelectAll = false;
      } else {
        // Select all
        _selectedSawahIds.clear();
        _selectedSawahIds.addAll(_filteredSawahList.map((sawah) => sawah.id));
        _isSelectAll = true;
      }
    });
  }

  // Bulk operations
  Future<void> _bulkDelete() async {
    if (_selectedSawahIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Padam ${_selectedSawahIds.length} Sawah'),
        content: Text('Adakah anda pasti mahu memadam ${_selectedSawahIds.length} sawah yang dipilih?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Padam'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      setState(() => _isLoading = true);

      int successCount = 0;
      int failureCount = 0;

      for (final sawahId in _selectedSawahIds) {
        final success = await SimplifiedSawahRepository.delete(sawahId);
        if (success) {
          successCount++;
        } else {
          failureCount++;
        }
      }

      // Show result
      String message;
      Color bgColor;

      if (successCount > 0 && failureCount == 0) {
        message = '$successCount sawah berjaya dipadam';
        bgColor = Colors.green;
      } else if (successCount > 0 && failureCount > 0) {
        message = '$successCount berjaya, $failureCount gagal dipadam';
        bgColor = Colors.orange;
      } else {
        message = 'Tiada sawah berjaya dipadam';
        bgColor = Colors.red;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: bgColor),
        );
      }

      // Exit selection mode and refresh
      _exitSelectMode();
      _loadSawahList();
    } catch (e) {
      Logger.error('Error in bulk delete: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ralat semasa memadam: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // App Bar with search and filters
          SliverAppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            pinned: true,
            floating: false,
            automaticallyImplyLeading: false,
            title: Text(
              _isSelectMode ? '${_selectedSawahIds.length} dipilih' : 'Pengurusan Sawah',
              style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              if (_isSelectMode) ...[
                // Close button for select mode
                IconButton(
                  onPressed: _exitSelectMode,
                  icon: Icon(
                    Icons.close,
                    color: Colors.black87,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                // Select All/Deselect All
                TextButton.icon(
                  onPressed: _toggleSelectAll,
                  icon: Icon(
                    _isSelectAll ? Icons.deselect : Icons.select_all,
                    color: Colors.black87,
                    size: 18,
                  ),
                  label: Text(
                    _isSelectAll ? 'Nyahpilih' : 'Pilih Semua',
                    style: const TextStyle(color: Colors.black87, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                // Bulk Delete
                IconButton(
                  onPressed: _selectedSawahIds.isNotEmpty ? _bulkDelete : null,
                  icon: Icon(
                    Icons.delete_outlined,
                    color: Colors.red,
                    size: 20,
                  ),
                  tooltip: 'Padam Dipilih',
                ),
                const SizedBox(width: 16),
              ],
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(120),
              child: Container(
                color: Colors.white,
                child: _buildSearchAndFilters(),
              ),
            ),
          ),
          // Main content
          if (_isLoading)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: AppTheme.accentColor,
                      strokeWidth: 3,
                    ).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 16),
                    Text(
                      'Loading fields...',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ).animate().fadeIn(duration: 350.ms, delay: 100.ms),
                  ],
                ),
              ),
            )
          else if (_filteredSawahList.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search,
                      size: 64,
                      color: Colors.grey.shade400,
                    ).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 16),
                    Text(
                      'No fields found',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ).animate().fadeIn(duration: 350.ms, delay: 100.ms),
                    const SizedBox(height: 8),
                    Text(
                      'Try adjusting your filters',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade500,
                      ),
                    ).animate().fadeIn(duration: 400.ms, delay: 150.ms),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), // Extra bottom padding for FAB
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final sawah = _filteredSawahList[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildSawahCard(sawah).animate().fadeIn(
                        duration: 500.ms,
                        delay: Duration(milliseconds: index * 50),
                      ),
                    );
                  },
                  childCount: _filteredSawahList.length,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: !_isSelectMode
          ? Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: FloatingActionButton(
                onPressed: _navigateToAddSawah,
                backgroundColor: AppTheme.accentColor,
                elevation: 0,
                child: Icon(
                  Icons.add,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            )
          : null,
    );
  }

  
  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _filterSawah(),
              decoration: InputDecoration(
                hintText: 'Search by field name or location',
                prefixIcon: Icon(
                  Icons.search,
                  color: Colors.grey.shade600,
                  size: 20,
                ),
                hintStyle: TextStyle(color: Colors.grey.shade500),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: Colors.grey.shade600,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _filterSawah();
                        },
                      )
                    : null,
              ),
            ).animate().fadeIn(duration: 300.ms),
          ),
          const SizedBox(height: 12),

          // Filter Buttons (compact)
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('All', _selectedCropFilter == 'All', (value) {
                        setState(() => _selectedCropFilter = value);
                        _filterSawah();
                      }),
                      _buildFilterChip('Padi', _selectedCropFilter == 'Padi', (value) {
                        setState(() => _selectedCropFilter = value);
                        _filterSawah();
                      }),
                      _buildFilterChip('Jagung', _selectedCropFilter == 'Jagung', (value) {
                        setState(() => _selectedCropFilter = value);
                        _filterSawah();
                      }),
                      _buildFilterChip('Active', _selectedStatusFilter == 'Active', (value) {
                        setState(() => _selectedStatusFilter = value);
                        _filterSawah();
                      }),
                      _buildFilterChip('Rented', _selectedStatusFilter == 'Rented', (value) {
                        setState(() => _selectedStatusFilter = value);
                        _filterSawah();
                      }),
                      _buildFilterChip('Completed', _selectedStatusFilter == 'Completed', (value) {
                        setState(() => _selectedStatusFilter = value);
                        _filterSawah();
                      }),
                    ],
                  ).animate().fadeIn(duration: 350.ms),
                ),
              ),
              if (_selectedCropFilter != 'All' || _selectedStatusFilter != 'All') ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _selectedCropFilter = 'All';
                      _selectedStatusFilter = 'All';
                      _filterSawah();
                    });
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      color: Colors.red.shade600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  
  Widget _buildFilterChip(String label, bool isSelected, Function(String) onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => onTap(label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.accentColor : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppTheme.accentColor : Colors.grey.shade300,
              width: 1.5,
            ),
            boxShadow: [
              if (isSelected)
                BoxShadow(
                  color: AppTheme.accentColor.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              if (!isSelected)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey.shade700,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  
  Widget _buildSawahCard(SimplifiedSawah sawah) {
    final isSelected = _selectedSawahIds.contains(sawah.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isSelected
            ? Border.all(color: AppTheme.accentColor, width: 2)
            : Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color: AppTheme.accentColor.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          if (!isSelected)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onLongPress: () {
            if (!_isSelectMode) {
              _enterSelectMode();
              _toggleSawahSelection(sawah.id);
            } else {
              _toggleSawahSelection(sawah.id);
            }
          },
          onTap: () {
            if (_isSelectMode) {
              _toggleSawahSelection(sawah.id);
            } else {
              _navigateToSawahDetail(sawah);
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with image and selection
              SizedBox(
                height: 120,
                child: Stack(
                  children: [
                    // Background image/gradient
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.green[300]!,
                            Colors.green[600]!,
                          ],
                        ),
                      ),
                    ),
                    // Icon in center
                    const Center(
                      child: Icon(
                        Icons.agriculture,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                    // Status badge
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getStatusColor(sawah.status).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          sawah.status,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    // Staff avatar
                    if (sawah.assignedStaffName != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.white,
                          child: Text(
                            (sawah.assignedStaffName?.isNotEmpty == true)
                                ? sawah.assignedStaffName![0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                    // Selection checkbox
                    if (_isSelectMode)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isSelected ? AppTheme.accentColor : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected ? AppTheme.accentColor : Colors.grey.shade400,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: isSelected
                              ? Icon(Icons.check, color: Colors.white, size: 18)
                              : null,
                        ),
                      ),
                  ],
                ),
              ),

              // Content (old style - more compact)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Field name
                    Text(
                      sawah.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // Location and area
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            sawah.displayLocation,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          sawah.displayArea,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Status row with dot and crop info
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _getStatusDotColor(sawah.status),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            sawah.status,
                            style: TextStyle(
                              fontSize: 12,
                              color: _getStatusColor(sawah.status),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (sawah.cropType != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green[200]!),
                            ),
                            child: Text(
                              sawah.cropType!,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.green[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Progress and assignment
                    Row(
                      children: [
                        // Progress indicator
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Progress',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              LinearProgressIndicator(
                                value: sawah.progressPercent / 100,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _getProgressColor(sawah.progressColor),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${sawah.progressPercent.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[700],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Staff assignment
                        if (sawah.assignedStaffName != null) ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Staff',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                sawah.assignedStaffName!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ] else ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Status',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Available',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.orange[700],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Action buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _navigateToSawahDetail(sawah),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppTheme.accentColor),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              'Details',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.accentColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Edit button
                        IconButton(
                          onPressed: () => _navigateToEditSawah(sawah),
                          icon: Icon(
                            Icons.edit_outlined,
                            color: Colors.grey[600],
                            size: 18,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.grey[100],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        if (!sawah.disewakan) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: () => _showDeleteConfirmation(sawah),
                            icon: Icon(
                              Icons.delete_outlined,
                              color: Colors.red[400],
                              size: 18,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.red[50],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green[700]!;
      case 'rented':
        return Colors.blue[700]!;
      case 'completed':
        return Colors.purple[700]!;
      case 'overdue':
        return Colors.orange[700]!;
      default:
        return Colors.grey[700]!;
    }
  }

  Color _getStatusDotColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'rented':
        return Colors.blue;
      case 'completed':
        return Colors.purple;
      case 'overdue':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Color _getProgressColor(String progressColor) {
    switch (progressColor) {
      case 'green':
        return Colors.green;
      case 'blue':
        return Colors.blue;
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _showDeleteConfirmation(SimplifiedSawah sawah) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Sawah'),
        content: Text('Adakah anda pasti mahu memadam sawah "${sawah.name}"?'),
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
      final success = await SimplifiedSawahRepository.delete(sawah.id);
      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sawah berjaya dipadam'),
              backgroundColor: Colors.green,
            ),
          );
        }
        _loadSawahList();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal memadam sawah'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _navigateToAddSawah() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddFieldScreen(),
      ),
    ).then((_) => _loadSawahList());
  }

  void _navigateToEditSawah(SimplifiedSawah sawah) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddFieldScreen(),
      ),
    ).then((_) => _loadSawahList());
  }

  void _navigateToSawahDetail(SimplifiedSawah sawah) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SawahDetailPage(sawah: sawah),
      ),
    ).then((_) => _loadSawahList()); // Refresh when coming back
  }
}

