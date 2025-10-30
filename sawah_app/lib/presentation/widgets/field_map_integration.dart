import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/map_field_entity.dart';
import '../../../domain/entities/enhanced_field_task_entity.dart';
import '../../../domain/entities/land_entity.dart';

/// Advanced Map Integration for Field and Task Visualization
class FieldMapIntegration extends StatefulWidget {
  const FieldMapIntegration({super.key});

  @override
  State<FieldMapIntegration> createState() => _FieldMapIntegrationState();
}

class _FieldMapIntegrationState extends State<FieldMapIntegration>
    with TickerProviderStateMixin {
  late AnimationController _mapController;
  late AnimationController _layerController;
  MapViewMode _viewMode = MapViewMode.overview;
  MapLayerType _selectedLayer = MapLayerType.fields;
  bool _isLoading = true;
  bool _showClusters = true;
  List<MapFieldEntity> _fields = [];
  List<MapCluster> _clusters = [];
  MapCenter _mapCenter = const MapCenter(latitude: 3.1390, longitude: 101.6869);

  @override
  void initState() {
    super.initState();
    _mapController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _layerController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _loadMapData();
  }

  @override
  void dispose() {
    _mapController.dispose();
    _layerController.dispose();
    super.dispose();
  }

  Future<void> _loadMapData() async {
    setState(() => _isLoading = true);

    // Simulate loading field data
    await Future.delayed(const Duration(seconds: 1));

    // Mock data for demonstration
    _fields = _getMockFields();
    _clusters = _generateClusters(_fields);

    setState(() {
      _isLoading = false;
    });

    _mapController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedArrowLeft01,
            color: AppTheme.textPrimaryColor,
            size: 24,
          ),
        ),
        title: Text(
          'Peta Sawah Interaktif',
          style: TextStyle(
            color: AppTheme.textPrimaryColor,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _showLayerPanel,
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedStack02,
              color: AppTheme.textPrimaryColor,
              size: 20,
            ),
          ),
          IconButton(
            onPressed: _refreshMap,
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedRefreshCw01,
              color: AppTheme.textPrimaryColor,
              size: 20,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Map Mode Selector
          _buildViewModeSelector(),

          // Map View Area
          Expanded(
            child: Stack(
              children: [
                // Map Container
                _buildMapContainer(),

                // Map Controls
                _buildMapControls(),

                // Legend
                _buildMapLegend(),

                // Loading Overlay
                if (_isLoading) _buildLoadingOverlay(),
              ],
            ),
          ),

          // Bottom Sheet with Field Details
          _buildFieldDetailsSheet(),
        ],
      ),
    );
  }

  Widget _buildViewModeSelector() {
    final modes = [
      {'mode': MapViewMode.overview, 'icon': HugeIcons.strokeRoundedMapLocation02, 'label': 'Ringkasan'},
      {'mode': MapViewMode.satellite, 'icon': HugeIcons.strokeRoundedSatellite, 'label': 'Satelit'},
      {'mode': MapViewMode.tasks, 'icon': HugeIcons.strokeRoundedCheckSquare02, 'label': 'Tugasan'},
      {'mode': MapViewMode.weather, 'icon': HugeIcons.strokeRoundedCloudRain, 'label': 'Cuaca'},
    ];

    return Container(
      margin: const EdgeInsets.all(16),
      child: Row(
        children: modes.map((modeData) {
          final mode = modeData['mode'] as MapViewMode;
          final icon = modeData['icon'] as dynamic;
          final label = modeData['label'] as String;
          final isSelected = _viewMode == mode;

          return Expanded(
            child: GestureDetector(
              onTap: () => _changeViewMode(mode),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.accentColor
                      : AppTheme.cardColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    HugeIcon(
                      icon: icon,
                      color: isSelected
                          ? Colors.white
                          : AppTheme.textSecondaryColor,
                      size: 20,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMapContainer() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Map Background (mock implementation)
            _buildMapBackground(),

            // Field Polygons
            ..._fields.map((field) => _buildFieldPolygon(field)),

            // Task Markers
            ..._buildTaskMarkers(),

            // Clusters (if enabled)
            if (_showClusters) ..._buildClusterMarkers(),

            // Selected Field Highlight
            _buildSelectedFieldHighlight(),
          ],
        ),
      ),
    );
  }

  Widget _buildMapBackground() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.cardColor,
            AppTheme.backgroundColor,
          ],
        ),
      ),
      child: CustomPaint(
        painter: MapGridPainter(),
        child: const Center(
          child: Text(
            'Peta Interaktif\n(Loading...)',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldPolygon(MapFieldEntity field) {
    return Positioned.fill(
      child: CustomPaint(
        painter: FieldPolygonPainter(
          points: field.boundary,
          style: field.style,
          isSelected: false,
        ),
      ),
    );
  }

  List<Widget> _buildTaskMarkers() {
    final markers = <Widget>[];

    for (final field in _fields) {
      for (final taskLocation in field.taskLocations) {
        markers.add(
          Positioned(
            left: _mapXToScreen(taskLocation.location.longitude),
            top: _mapYToScreen(taskLocation.location.latitude),
            child: GestureDetector(
              onTap: () => _showTaskDetails(taskLocation),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Color(int.parse(taskLocation.style.iconColor.replaceFirst('#', '0xFF')))
                      .withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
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
                child: Center(
                  child: HugeIcon(
                    icon: _getTaskStatusIcon(taskLocation.task.status),
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ).animate().scale().fadeIn(),
            ),
          ),
        );
      }
    }

    return markers;
  }

  List<Widget> _buildClusterMarkers() {
    return _clusters.map((cluster) {
      return Positioned(
        left: _mapXToScreen(cluster.center.longitude),
        top: _mapYToScreen(cluster.center.latitude),
        child: GestureDetector(
          onTap: () => _showClusterDetails(cluster),
          child: Container(
            width: cluster.radius * 2,
            height: cluster.radius * 2,
            decoration: BoxDecoration(
              color: Color(int.parse(cluster.clusterColor.replaceFirst('#', '0xFF')))
                  .withValues(alpha: 0.8),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Text(
                cluster.count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ).animate().scale().fadeIn(),
        ),
      );
    }).toList();
  }

  Widget _buildSelectedFieldHighlight() {
    return const Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: SelectedFieldPainter(),
        ),
      ),
    );
  }

  Widget _buildMapControls() {
    return Positioned(
      right: 24,
      top: 24,
      child: Column(
        children: [
          // Zoom In
          _buildMapControlButton(
            icon: HugeIcons.strokeRoundedAdd01,
            onPressed: _zoomIn,
          ),
          const SizedBox(height: 8),

          // Zoom Out
          _buildMapControlButton(
            icon: HugeIcons.strokeRoundedMinus,
            onPressed: _zoomOut,
          ),
          const SizedBox(height: 8),

          // Current Location
          _buildMapControlButton(
            icon: HugeIcons.strokeRoundedNavigation01,
            onPressed: _goToCurrentLocation,
          ),
          const SizedBox(height: 8),

          // Toggle Clusters
          _buildMapControlButton(
            icon: HugeIcons.strokeRoundedGroup02,
            onPressed: _toggleClusters,
            isActive: _showClusters,
          ),
        ],
      ),
    );
  }

  Widget _buildMapControlButton({
    required dynamic icon,
    required VoidCallback onPressed,
    bool isActive = false,
  }) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isActive ? AppTheme.accentColor : Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: HugeIcon(
          icon: icon,
          color: isActive ? Colors.white : AppTheme.textPrimaryColor,
          size: 20,
        ),
        padding: EdgeInsets.zero,
      ),
    ).animate().fadeIn().slideX(begin: 0.3);
  }

  Widget _buildMapLegend() {
    return Positioned(
      left: 24,
      bottom: 24,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Status Tugasan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            _buildLegendItem('Selesai', '#00BF6D'),
            _buildLegendItem('Dalam Proses', '#3B82F6'),
            _buildLegendItem('Menunggu', '#F59E0B'),
            _buildLegendItem('Lewat Masa', '#EF4444'),
          ],
        ),
      ).animate().fadeIn().slideY(begin: 0.3),
    );
  }

  Widget _buildLegendItem(String label, String color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: Color(int.parse(color.replaceFirst('#', '0xFF'))),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.white.withValues(alpha: 0.8),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Memuatkan peta...',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldDetailsSheet() {
    return Container(
      height: 200,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Field Summary
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan Sawah',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimaryColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Jumlah Sawah',
                          '${_fields.length}',
                          AppTheme.accentColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Tugasan Aktif',
                          '${_getTotalActiveTasks()}',
                          AppTheme.infoColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Selesai',
                          '${_getCompletedTasks()}',
                          AppTheme.successColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Lewat Masa',
                          '${_getOverdueTasks()}',
                          AppTheme.warningColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // Helper methods
  List<MapFieldEntity> _getMockFields() {
    return [
      MapFieldEntity(
        id: 'field-1',
        land: LandEntity(
          id: 'land-1',
          name: 'Sawah A',
          location: 'Kedah',
          areaHectares: 2.5,
          cropType: 'padi',
          polygon: '[[6.1184, 100.3675], [6.1194, 100.3685], [6.1184, 100.3695], [6.1174, 100.3685]]',
          status: 'active',
          userId: 'user-1',
          createdAt: DateTime.now(),
        ),
        boundary: [
          const MapPoint(latitude: 6.1184, longitude: 100.3675),
          const MapPoint(latitude: 6.1194, longitude: 100.3685),
          const MapPoint(latitude: 6.1184, longitude: 100.3695),
          const MapPoint(latitude: 6.1174, longitude: 100.3685),
        ],
        taskLocations: [],
        center: const MapCenter(latitude: 6.1184, longitude: 100.3685),
        bounds: const MapBounds(
          northEast: MapPoint(latitude: 6.1194, longitude: 100.3695),
          southWest: MapPoint(latitude: 6.1174, longitude: 100.3675),
        ),
        style: const MapFieldStyle(),
        layers: [],
        lastUpdated: DateTime.now(),
      ),
    ];
  }

  List<MapCluster> _generateClusters(List<MapFieldEntity> fields) {
    // Mock cluster generation
    return [
      MapCluster(
        id: 'cluster-1',
        center: const MapPoint(latitude: 6.1184, longitude: 100.3685),
        tasks: [],
        count: 5,
        style: const MapClusterStyle(),
      ),
    ];
  }

  double _mapXToScreen(double longitude) {
    // Mock coordinate conversion
    return 100 + (longitude - 100.3675) * 10000;
  }

  double _mapYToScreen(double latitude) {
    // Mock coordinate conversion
    return 100 + (6.1194 - latitude) * 10000;
  }

  dynamic _getTaskStatusIcon(TaskStatus status) {
    switch (status) {
      case TaskStatus.completed:
        return HugeIcons.strokeRoundedCheckmarkCircle02;
      case TaskStatus.inProgress:
        return HugeIcons.strokeRoundedLoading01;
      case TaskStatus.pending:
        return HugeIcons.strokeRoundedClock01;
      case TaskStatus.overdue:
        return HugeIcons.strokeRoundedAlertCircle;
      case TaskStatus.cancelled:
        return HugeIcons.strokeRoundedSquare02;
      case TaskStatus.onHold:
        return HugeIcons.strokeRoundedPause;
    }
  }

  int _getTotalActiveTasks() {
    return _fields.fold(0, (sum, field) => sum + field.taskLocations.length);
  }

  int _getCompletedTasks() {
    return _fields.fold(0, (sum, field) =>
        sum + field.taskLocations.where((t) => t.task.status == TaskStatus.completed).length);
  }

  int _getOverdueTasks() {
    return _fields.fold(0, (sum, field) =>
        sum + field.taskLocations.where((t) => t.task.status == TaskStatus.overdue).length);
  }

  // Event handlers
  void _changeViewMode(MapViewMode mode) {
    setState(() => _viewMode = mode);
    _layerController.reset();
    _layerController.forward();
  }

  void _showLayerPanel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildLayerPanel(),
    );
  }

  Widget _buildLayerPanel() {
    return Container(
      height: 300,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Layer Options
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lapisan Peta',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                ...MapLayerType.values.map((layerType) {
                  return CheckboxListTile(
                    title: Text(layerType.displayName),
                    value: _selectedLayer == layerType,
                    onChanged: (value) {
                      setState(() => _selectedLayer = layerType);
                      Navigator.pop(context);
                    },
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _refreshMap() async {
    setState(() => _isLoading = true);
    await _loadMapData();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Peta dikemas kini'),
        backgroundColor: AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _zoomIn() {
    setState(() {
      _mapCenter = MapCenter(
        latitude: _mapCenter.latitude,
        longitude: _mapCenter.longitude,
        zoom: (_mapCenter.zoom + 1).clamp(10.0, 20.0),
      );
    });
  }

  void _zoomOut() {
    setState(() {
      _mapCenter = MapCenter(
        latitude: _mapCenter.latitude,
        longitude: _mapCenter.longitude,
        zoom: (_mapCenter.zoom - 1).clamp(10.0, 20.0),
      );
    });
  }

  void _goToCurrentLocation() {
    setState(() {
      _mapCenter = const MapCenter(
        latitude: 3.1390,
        longitude: 101.6869,
        zoom: 15.0,
      );
    });
  }

  void _toggleClusters() {
    setState(() => _showClusters = !_showClusters);
  }

  void _showTaskDetails(MapTaskLocation taskLocation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(taskLocation.task.taskName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status: ${taskLocation.task.status.displayName}'),
            Text('Prioriti: ${taskLocation.task.priorityLevel}'),
            if (taskLocation.task.taskDescription?.isNotEmpty == true)
              Text('Deskripsi: ${taskLocation.task.taskDescription}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showClusterDetails(MapCluster cluster) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cluster dengan ${cluster.count} tugasan'),
        backgroundColor: AppTheme.infoColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

// Map view modes
enum MapViewMode {
  overview('Ringkasan'),
  satellite('Satelit'),
  tasks('Tugasan'),
  weather('Cuaca');

  const MapViewMode(this.displayName);
  final String displayName;
}

// Custom painters for map rendering
class MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.1)
      ..strokeWidth = 1.0;

    // Draw grid lines
    const gridSize = 50.0;
    for (double x = 0; x < size.width; x += gridSize) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        paint,
      );
    }
    for (double y = 0; y < size.height; y += gridSize) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FieldPolygonPainter extends CustomPainter {
  final List<MapPoint> points;
  final MapFieldStyle style;
  final bool isSelected;

  FieldPolygonPainter({
    required this.points,
    required this.style,
    this.isSelected = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 3) return;

    final fillPaint = Paint()
      ..color = Color(int.parse(style.fillColor.replaceFirst('#', '0xFF')))
          .withValues(alpha: style.fillOpacity)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Color(int.parse(style.strokeColor.replaceFirst('#', '0xFF')))
          .withValues(alpha: style.strokeOpacity)
      ..strokeWidth = style.strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(points[0].latitude, points[0].longitude);
    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].latitude, points[i].longitude);
    }
    path.close();

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    if (isSelected) {
      final selectedPaint = Paint()
        ..color = AppTheme.accentColor
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke;
      canvas.drawPath(path, selectedPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class SelectedFieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Mock selection highlight
    final paint = Paint()
      ..color = AppTheme.accentColor.withValues(alpha: 0.3)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      50,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}