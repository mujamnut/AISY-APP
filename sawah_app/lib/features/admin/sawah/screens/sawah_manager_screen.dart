import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';
import 'package:sawah_app/core/models/simplified_sawah_model.dart';
import 'package:sawah_app/data/repositories/season_repository.dart';
import 'package:sawah_app/data/repositories/simplified_sawah_repository.dart';
import 'package:sawah_app/core/utils/logger.dart';
import 'package:sawah_app/core/theme/app_theme.dart';
import '../screens/add_field_screen.dart';
import '../pages/sawah_detail_page.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sawah_app/services/supabase_service.dart';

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

  // Paging & scrolling
  final ScrollController _scrollController = ScrollController();
  int _currentLimit = 50;
  bool _isLoadingMore = false;

  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  RealtimeChannel? _landsChannel;

  // Filter states
  String _selectedCropFilter = 'All';
  String _selectedStatusFilter = 'All';
  double? _minArea;
  double? _maxArea;

  @override
  void initState() {
    super.initState();
    _loadSawahList();
    _searchController.addListener(() {
      _filterSawah();
    });
    _scrollController.addListener(_onScroll);
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterSawah);
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchDebounce?.cancel();
    try {
      _landsChannel?.unsubscribe();
    } catch (_) {}
    super.dispose();
  }

  void _subscribeRealtime() {
    try {
      final client = SupabaseService.client;
      _landsChannel = client
          .channel('lands_list_progress')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'lands',
            callback: (payload, [ref]) {
              final rec = payload.newRecord;
              if (rec == null) return;
              final id = rec['id']?.toString();
              if (id == null) return;
              final v = rec['progress_percent'];
              final p = v == null
                  ? 0.0
                  : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0.0);
              if (!mounted) return;
              setState(() {
                final i = _sawahList.indexWhere((s) => s.id == id);
                if (i != -1) {
                  _sawahList[i] = _sawahList[i].copyWith(progressPercent: p);
                }
                final fi = _filteredSawahList.indexWhere((s) => s.id == id);
                if (fi != -1) {
                  _filteredSawahList[fi] = _filteredSawahList[fi].copyWith(progressPercent: p);
                }
              });
            },
          )
          .subscribe();
    } catch (e) {
      Logger.error('Realtime subscribe (lands) failed: $e');
    }
  }

  Future<void> _loadSawahList() async {
    try {
      setState(() => _isLoading = true);
      final sawahList = await SimplifiedSawahRepository.getAll();

      setState(() {
        _sawahList = sawahList;
        _filteredSawahList = sawahList.take(_currentLimit).toList();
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

  Future<void> _filterSawah() async {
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
        limit: _currentLimit,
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

  void _onScroll() {
    if (_isLoading || _isLoadingMore) return;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels > position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);
    try {
      _currentLimit += 50;
      await _filterSawah();
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _showSearchSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Cari nama atau lokasi sawah',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _filterSawah();
                          },
                        )
                      : null,
                ),
                onChanged: (_) {
                  _searchDebounce?.cancel();
                  _searchDebounce = Timer(const Duration(milliseconds: 300), () {
                    _currentLimit = 50;
                    _filterSawah();
                  });
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _showFiltersSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        String tempCrop = _selectedCropFilter;
        String tempStatus = _selectedStatusFilter;
        double? tempMin = _minArea;
        double? tempMax = _maxArea;

        Widget chip(String label, String current, void Function(String) set) {
          final selected = current == label;
          return Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            child: ChoiceChip(
              label: Text(label),
              selected: selected,
              onSelected: (_) => set(label),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tapis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text('Tanaman'),
                  Wrap(children: [
                    chip('All', tempCrop, (v) => setSheetState(() => tempCrop = v)),
                    chip('Padi', tempCrop, (v) => setSheetState(() => tempCrop = v)),
                    chip('Jagung', tempCrop, (v) => setSheetState(() => tempCrop = v)),
                  ]),
                  const SizedBox(height: 8),
                  const Text('Status'),
                  Wrap(children: [
                    chip('All', tempStatus, (v) => setSheetState(() => tempStatus = v)),
                    chip('Active', tempStatus, (v) => setSheetState(() => tempStatus = v)),
                    chip('Rented', tempStatus, (v) => setSheetState(() => tempStatus = v)),
                    chip('Completed', tempStatus, (v) => setSheetState(() => tempStatus = v)),
                  ]),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Min Area'),
                          controller: TextEditingController(text: tempMin?.toString() ?? ''),
                          onChanged: (v) => tempMin = double.tryParse(v),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Max Area'),
                          controller: TextEditingController(text: tempMax?.toString() ?? ''),
                          onChanged: (v) => tempMax = double.tryParse(v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedCropFilter = 'All';
                            _selectedStatusFilter = 'All';
                            _minArea = null;
                            _maxArea = null;
                            _currentLimit = 50;
                          });
                          Navigator.pop(context);
                          _filterSawah();
                        },
                        child: const Text('Reset'),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedCropFilter = tempCrop;
                            _selectedStatusFilter = tempStatus;
                            _minArea = tempMin;
                            _maxArea = tempMax;
                            _currentLimit = 50;
                          });
                          Navigator.pop(context);
                          _filterSawah();
                        },
                        child: const Text('Guna'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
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
        controller: _scrollController,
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
              ] else ...[
                IconButton(
                  onPressed: _showSearchSheet,
                  icon: const Icon(Icons.search, color: Colors.black87, size: 22),
                  tooltip: 'Cari',
                ),
                IconButton(
                  onPressed: _showFiltersSheet,
                  icon: const Icon(Icons.filter_list, color: Colors.black87, size: 22),
                  tooltip: 'Tapis',
                ),
                const SizedBox(width: 8),
              ],
            ],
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

  // Legacy _buildSearchAndFilters and _buildFilterChip removed (replaced by bottom sheets)

  
  Widget _buildSawahCard(SimplifiedSawah sawah) {
    final isSelected = _selectedSawahIds.contains(sawah.id);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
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
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppTheme.accentColor : Colors.grey.shade200,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (_isSelectMode)
                    Checkbox(
                      value: isSelected,
                      onChanged: (_) => _toggleSawahSelection(sawah.id),
                      activeColor: AppTheme.accentColor,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  Expanded(
                    child: Text(
                      sawah.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(sawah.status),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'details':
                          _navigateToSawahDetail(sawah);
                          break;
                        case 'edit':
                          _navigateToEditSawah(sawah);
                          break;
                        case 'start':
                          _startSeasonFor(sawah);
                          break;
                        case 'delete':
                          _showDeleteConfirmation(sawah);
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'details', child: Text('Details')),
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      if (sawah.startDate == null)
                        const PopupMenuItem(value: 'start', child: Text('Mulakan Musim')),
                      if (!sawah.disewakan)
                        const PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      sawah.displayLocation,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
              Row(
                children: [
                  // Minimal progress
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: sawah.progressPercent / 100,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getProgressColor(sawah.progressColor),
                        ),
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${sawah.progressPercent.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 11, color: Colors.grey[700], fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  if (sawah.assignedStaffName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Text(
                        sawah.assignedStaffName!,
                        style: const TextStyle(fontSize: 11, color: Colors.black87, fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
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

  // _getStatusDotColor removed (unused)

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

  Future<void> _startSeasonFor(SimplifiedSawah sawah) async {
    try {
      setState(() => _isLoading = true);
      final ok = await SeasonRepository.startSeason(sawah.id);
      if (ok) {
        final refreshed = await SimplifiedSawahRepository.getById(sawah.id);
        if (refreshed != null && mounted) {
          final idx = _sawahList.indexWhere((s) => s.id == sawah.id);
          if (idx != -1) {
            setState(() {
              _sawahList[idx] = refreshed;
              _filterSawah();
            });
          } else {
            await _loadSawahList();
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Musim bermula dan tugasan dijana')),
          );
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memulakan musim')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ralat: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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

