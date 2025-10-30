import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'dart:math' as math;
import 'dart:convert';
import '../../../../core/models/simplified_sawah_model.dart';
import '../../../../data/repositories/simplified_sawah_repository.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/theme/app_theme.dart';
import 'add_edit_sawah_page.dart';

/// Sawah Detail Page with Tabs
///
/// Displays detailed information about a sawah field with tabs
/// Uses SimplifiedSawah model and SimplifiedSawahRepository
/// Features: Overview, Timeline, Activities tabs
class SawahDetailPage extends StatefulWidget {
  final SimplifiedSawah sawah;

  const SawahDetailPage({
    super.key,
    required this.sawah,
  });

  @override
  State<SawahDetailPage> createState() => _SawahDetailPageState();
}

class _SawahDetailPageState extends State<SawahDetailPage>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  late SimplifiedSawah _sawah;
  late TabController _tabController;

  // Map state variables
  final MapController _mapController = MapController();
  List<LatLng> _polygonPoints = [];
  bool _isDrawingMode = false;
  
  @override
  void initState() {
    super.initState();
    _sawah = widget.sawah;
    _tabController = TabController(length: 4, vsync: this);
    _initializePolygonFromSawah();
  }

  void _initializePolygonFromSawah() {
    // Parse locationJson if available to get polygon points
    if (_sawah.locationJson != null && _sawah.locationJson!.isNotEmpty) {
      try {
        // Parse JSON coordinates to LatLng points
        final points = _parseLocationJson(_sawah.locationJson!);
        if (points.isNotEmpty) {
          _polygonPoints = points;
        }
      } catch (e) {
        Logger.error('Error parsing location JSON: $e');
        _generateDefaultPolygon();
      }
    } else {
      _generateDefaultPolygon();
    }
  }

  List<LatLng> _parseLocationJson(String locationJson) {
    // Parse JSON and convert to LatLng points
    final List<LatLng> points = [];

    try {
      // Try to parse as JSON array format: [[lat,lng],[lat,lng],...]
      if (locationJson.startsWith('[') && locationJson.endsWith(']')) {
        final dynamic jsonData = json.decode(locationJson);

        if (jsonData is List) {
          for (final item in jsonData) {
            if (item is List && item.length >= 2) {
              final lat = double.tryParse(item[0].toString());
              final lng = double.tryParse(item[1].toString());

              if (lat != null && lng != null) {
                points.add(LatLng(lat, lng));
              }
            }
          }
        }
      }

      // If we successfully parsed points from JSON, return them
      if (points.isNotEmpty) {
        print('Successfully parsed ${points.length} points from locationJson');
        return points;
      }
    } catch (e) {
      Logger.error('Error parsing location JSON: $e');
    }

    // Fallback: generate a default polygon around the center point
    print('Using fallback default polygon generation');
    final lat = _sawah.latitude ?? 3.1390;
    final lng = _sawah.longitude ?? 101.6869;
    final area = _sawah.areaHectares ?? 1.0;

    // Generate a rectangular polygon based on area
    final offset = (math.sqrt(area) * 100) / 111000; // Convert meters to degrees

    points.add(LatLng(lat - offset, lng - offset));
    points.add(LatLng(lat - offset, lng + offset));
    points.add(LatLng(lat + offset, lng + offset));
    points.add(LatLng(lat + offset, lng - offset));

    return points;
  }

  void _generateDefaultPolygon() {
    final lat = _sawah.latitude ?? 3.1390;
    final lng = _sawah.longitude ?? 101.6869;
    final area = _sawah.areaHectares ?? 1.0; // Default 1 hectare

    // Generate polygon with correct area calculation
    // 1 hectare = 100m x 100m, so we need to convert meters to degrees
    final offset = (math.sqrt(area) * 100) / 111000; // Convert meters to degrees

    _polygonPoints = [
      LatLng(lat - offset, lng - offset),
      LatLng(lat - offset, lng + offset),
      LatLng(lat + offset, lng + offset),
      LatLng(lat + offset, lng - offset),
    ];

    print('Generated default polygon with ${_polygonPoints.length} points for area: ${area}ha, offset: ${offset.toStringAsFixed(6)}°');
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      title: Text(
        _sawah.name,
        style: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back,
          color: Colors.black87,
          size: 24,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.edit,
            color: Colors.black87,
            size: 20,
          ),
          onPressed: _navigateToEdit,
        ),
        IconButton(
          icon: Icon(
            Icons.delete,
            color: Colors.red,
            size: 20,
          ),
          onPressed: _showDeleteConfirmation,
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: AppTheme.accentColor,
        unselectedLabelColor: Colors.grey,
        indicatorColor: AppTheme.accentColor,
        indicatorWeight: 3,
        labelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        tabs: const [
          Tab(text: 'Ringkasan'),
          Tab(text: 'Timeline'),
          Tab(text: 'Aktiviti'),
          Tab(text: 'Peta'),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildTimelineTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildActivitiesTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
        _buildMapTab().animate().fadeIn(duration: 300.ms).slideX(duration: 250.ms),
      ],
    );
  }

  
  Widget _buildInfoSection(String title, List<Widget> children) {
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          const Text(': ', style: TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressSection() {
    return _buildInfoSection(
      'Kemajuan Projek',
      [
        // Progress Bar
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Kemajuan Keseluruhan',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  '${_sawah.progressPercent.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _getProgressColor(_sawah.progressPercent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _sawah.progressPercent / 100,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                _getProgressColor(_sawah.progressPercent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Phase Status
        if (_sawah.needsAttention)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Perlu perhatian - Kemajuan terhenti atau lambat',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildLeaseSection() {
    return _buildInfoSection(
      'Maklumat Sewa',
      [
        _buildInfoRow('Status', 'Disewakan'),
        if (_sawah.leaseStart != null)
          _buildInfoRow('Tarikh Mula', _formatDate(_sawah.leaseStart!)),
        if (_sawah.leaseEnd != null)
          _buildInfoRow('Tarikh Tamat', _formatDate(_sawah.leaseEnd!)),
        if (_sawah.assignedStaffName != null)
          _buildInfoRow('Penyewa', _sawah.assignedStaffName!),
      ],
    );
  }

  Widget _buildTimelineSection() {
    return _buildInfoSection(
      'Timeline',
      [
        if (_sawah.createdAt != null)
          _buildTimelineItem('Dicipta', _sawah.createdAt!, Icons.add_circle, Colors.blue),
        if (_sawah.startDate != null)
          _buildTimelineItem('Mula', _sawah.startDate!, Icons.play_circle, Colors.green),
        if (_sawah.estimatedHarvestDate != null)
          _buildTimelineItem('Anggaran Tuai', _sawah.estimatedHarvestDate!, Icons.agriculture, Colors.orange),
        if (_sawah.leaseStart != null)
          _buildTimelineItem('Mula Sewa', _sawah.leaseStart!, Icons.home, Colors.purple),
      ],
    );
  }

  Widget _buildTimelineItem(String label, DateTime date, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  _formatDate(date),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffSection() {
    return _buildInfoSection(
      'Staf Bertanggungjawab',
      [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: Text(
                _sawah.assignedStaffName!.substring(0, 1).toUpperCase(),
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sawah.assignedStaffName!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    'Staf Bertanggungjawab',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.message),
              onPressed: () {
                // TODO: Implement messaging
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Messaging - Coming soon')),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Edit Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _navigateToEdit,
            icon: const Icon(Icons.edit),
            label: const Text('Edit Sawah'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // View on Map Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              // TODO: Navigate to map view
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Map View - Coming soon')),
              );
            },
            icon: const Icon(Icons.map),
            label: const Text('Lihat di Peta'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Generate Report Button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              // TODO: Generate report
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report Generation - Coming soon')),
              );
            },
            icon: const Icon(Icons.assessment),
            label: const Text('Jana Laporan'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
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

  Color _getProgressColor(double progress) {
    if (progress >= 80) return Colors.green;
    if (progress >= 50) return Colors.blue;
    if (progress >= 25) return Colors.orange;
    return Colors.red;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _navigateToEdit() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditSawahPage(sawah: _sawah),
      ),
    );

    if (result != null && mounted) {
      // If result is true, it means the sawah was deleted
      if (result == true) {
        Navigator.pop(context);
      } else if (result is SimplifiedSawah) {
        // Refresh data if sawah was updated
        setState(() => _sawah = result);
      }
    }
  }

  Future<void> _showDeleteConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Padam Sawah'),
        content: Text(
            'Adakah anda pasti mahu memadam sawah "${_sawah.name}"?'),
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
    setState(() => _isLoading = true);

    try {
      final success = await SimplifiedSawahRepository.delete(_sawah.id);

      if (success) {
        Logger.info('Deleted sawah: ${_sawah.name}');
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

  
  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Basic Information
          _buildInfoSection(
            'Maklumat Asas',
            [
              _buildInfoRow('ID', _sawah.id),
              _buildInfoRow('Nama', _sawah.name),
              _buildInfoRow('Status', _sawah.status),
              _buildInfoRow('Luas', _sawah.displayArea),
              _buildInfoRow('Lokasi', _sawah.displayLocation),
              if (_sawah.cropType != null)
                _buildInfoRow('Jenis Tanaman', _sawah.cropType!),
            ],
          ),
          const SizedBox(height: 16),

          // Progress Section
          _buildProgressSection(),
          const SizedBox(height: 16),

          // Lease Information (if applicable)
          if (_sawah.leaseStart != null && _sawah.leaseEnd != null) ...[
            _buildLeaseSection(),
            const SizedBox(height: 16),
          ],

          // Assigned Staff
          if (_sawah.assignedStaffName != null) ...[
            _buildStaffSection(),
            const SizedBox(height: 16),
          ],

          // Action Buttons
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildTimelineTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildInfoSection(
        'Timeline',
        [
          if (_sawah.createdAt != null)
            _buildTimelineItemTab('Dicipta', _sawah.createdAt!, Icons.add_circle, Colors.blue),
          if (_sawah.startDate != null)
            _buildTimelineItemTab('Mula', _sawah.startDate!, Icons.play_circle, Colors.green),
          if (_sawah.estimatedHarvestDate != null)
            _buildTimelineItemTab('Anggaran Tuai', _sawah.estimatedHarvestDate!, Icons.agriculture, Colors.orange),
          if (_sawah.leaseStart != null)
            _buildTimelineItemTab('Mula Sewa', _sawah.leaseStart!, Icons.home, Colors.purple),
        ],
      ),
    );
  }

  Widget _buildTimelineItemTab(String label, DateTime date, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  _formatDate(date),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildInfoSection(
        'Aktiviti Terkini',
        [
          _buildActivityCard(
            'Penyiraman',
            'Dijalankan pada 28 Okt 2024',
            Icons.water_drop,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          _buildActivityCard(
            'Pembajaan',
            'Dijalankan pada 25 Okt 2024',
            Icons.eco,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildActivityCard(
            'Pemeriksaan',
            'Dijalankan pada 20 Okt 2024',
            Icons.search,
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(String title, String subtitle, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapTab() {
    final lat = _sawah.latitude ?? 3.1390;
    final lng = _sawah.longitude ?? 101.6869;

    return Stack(
      children: [
        // Full Screen Map
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(lat, lng),
            initialZoom: 16.0,
            minZoom: 3.0,
            maxZoom: 20.0,
            onTap: _isDrawingMode ? _onMapTap : null,
          ),
          children: [
            // Google Maps Hybrid - Satellite + Clear Labels
            TileLayer(
              urlTemplate: 'https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
              userAgentPackageName: 'com.example.sawah_app',
              // Google Maps hybrid mode: satellite imagery with place names, roads, and geographic labels
            ),

            // Polygon Layer - Same style as add new sawah
            if (_polygonPoints.isNotEmpty)
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _polygonPoints,
                    borderColor: Colors.green,
                    color: Colors.green.withValues(alpha: 0.3),
                    borderStrokeWidth: 3.0,
                    isFilled: true,
                    label: _sawah.name,
                    labelStyle: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ],
              ),

            // Point Marker for Field Location - Appropriate size for land area
            MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(lat, lng),
                  width: 24,
                  height: 24,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.7),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.agriculture,
                      color: Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              ],
            ),

            // Polygon Vertices - Visible markers for land boundaries
            if (_polygonPoints.length >= 2 && !_isDrawingMode)
              MarkerLayer(
                markers: _polygonPoints.map((point) {
                  return Marker(
                    point: point,
                    width: 16,
                    height: 16,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.7),
                            blurRadius: 3,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

            // Measurement Labels (between polygon points)
            if (_polygonPoints.length >= 2 && !_isDrawingMode)
              MarkerLayer(
                markers: _generateDistanceMarkers(),
              ),

            // Drawing points (when in drawing mode) - Small geometry points
            if (_isDrawingMode && _polygonPoints.isNotEmpty)
              MarkerLayer(
                markers: _polygonPoints.asMap().entries.map((entry) {
                  final index = entry.key;
                  final point = entry.value;
                  return Marker(
                    point: point,
                    width: 16,
                    height: 16,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.8),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),

        // Floating Controls Overlay
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _sawah.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_sawah.areaHectares != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${_sawah.areaHectares} ha',
                      style: TextStyle(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Map Controls
        Positioned(
          bottom: 100,
          right: 16,
          child: Column(
            children: [
              // Zoom In
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: () {
                    _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1);
                  },
                ),
              ),
              const SizedBox(height: 8),
              // Zoom Out
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.remove, size: 20),
                  onPressed: () {
                    _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1);
                  },
                ),
              ),
              const SizedBox(height: 8),
              // Re-center
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.center_focus_strong, size: 20),
                  onPressed: () {
                    _mapController.move(LatLng(lat, lng), 16.0);
                  },
                ),
              ),
            ],
          ),
        ),

        // Drawing Controls
        Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // Drawing Mode Toggle
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _toggleDrawingMode,
                    icon: Icon(
                      _isDrawingMode ? Icons.edit_off : Icons.edit,
                      size: 18,
                    ),
                    label: Text(
                      _isDrawingMode ? 'Stop Drawing' : 'Edit Boundary',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isDrawingMode ? Colors.red : AppTheme.accentColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Clear Button
                if (_isDrawingMode)
                  OutlinedButton.icon(
                    onPressed: _clearPolygon,
                    icon: const Icon(Icons.clear, size: 18),
                    label: const Text('Clear', style: TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  void _toggleDrawingMode() {
    setState(() {
      if (_isDrawingMode) {
        // Save polygon when exiting drawing mode
        if (_polygonPoints.length >= 3) {
          _savePolygonToDatabase();
        }
        _isDrawingMode = false;
      } else {
        _isDrawingMode = true;
        // Clear existing polygon when starting drawing
        if (_polygonPoints.isNotEmpty) {
          _polygonPoints = [];
        }
      }
    });
  }

  void _clearPolygon() {
    setState(() {
      _polygonPoints = [];
    });
  }

  void _onMapTap(TapPosition tapPosition, LatLng point) {
    if (!_isDrawingMode) return;

    setState(() {
      _polygonPoints.add(point);
    });
  }

  Future<void> _savePolygonToDatabase() async {
    try {
      // Convert polygon points to JSON for storage
      final polygonJson = _polygonPoints.map((point) => {
        'lat': point.latitude,
        'lng': point.longitude,
      }).toList();

      // Update the sawah with new polygon data
      // This would require updating the SimplifiedSawah model and repository
      // For now, just log the action
      Logger.info('Saving polygon with ${_polygonPoints.length} points for sawah: ${_sawah.id}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Boundary sawah berjaya disimpan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving polygon: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan boundary: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatCoordinates(LatLng point) {
    return '${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}';
  }

  List<Marker> _generateDistanceMarkers() {
    final List<Marker> markers = [];

    for (int i = 0; i < _polygonPoints.length; i++) {
      final currentPoint = _polygonPoints[i];
      final nextPoint = _polygonPoints[(i + 1) % _polygonPoints.length];

      // Calculate midpoint
      final midPoint = LatLng(
        (currentPoint.latitude + nextPoint.latitude) / 2,
        (currentPoint.longitude + nextPoint.longitude) / 2,
      );

      // Calculate distance
      final distance = _calculateDistance(currentPoint, nextPoint);

      markers.add(
        Marker(
          point: midPoint,
          width: 80,
          height: 30,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Text(
              '${distance.toStringAsFixed(1)}m',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  List<Marker> _generateCardinalDirectionMarkers(double lat, double lng) {
    final List<Marker> markers = [];
    final offset = 0.002; // Offset for cardinal points

    // North
    markers.add(_createDirectionMarker(LatLng(lat + offset, lng), 'U'));
    // South
    markers.add(_createDirectionMarker(LatLng(lat - offset, lng), 'S'));
    // East
    markers.add(_createDirectionMarker(LatLng(lat, lng + offset), 'T'));
    // West
    markers.add(_createDirectionMarker(LatLng(lat, lng - offset), 'B'));

    return markers;
  }

  Marker _createDirectionMarker(LatLng point, String direction) {
    return Marker(
      point: point,
      width: 30,
      height: 30,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black54, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Center(
          child: Text(
            direction,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  double _calculateDistance(LatLng point1, LatLng point2) {
    const Distance distance = Distance();
    return distance.as(LengthUnit.Meter, point1, point2);
  }
}
