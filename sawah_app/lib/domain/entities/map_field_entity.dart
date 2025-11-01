import 'dart:math' as math;
import '../entities/land_entity.dart';
import '../entities/enhanced_field_task_entity.dart';

/// Entity for map visualization of fields and tasks
class MapFieldEntity {
  final String id;
  final LandEntity land;
  final List<MapPoint> boundary;
  final List<MapTaskLocation> taskLocations;
  final MapCenter center;
  final MapBounds bounds;
  final MapFieldStyle style;
  final List<MapLayer> layers;
  final DateTime lastUpdated;

  const MapFieldEntity({
    required this.id,
    required this.land,
    required this.boundary,
    required this.taskLocations,
    required this.center,
    required this.bounds,
    required this.style,
    required this.layers,
    required this.lastUpdated,
  });

  /// Calculate field area from polygon
  double get areaHectares {
    if (boundary.length < 3) return 0.0;
    return _calculatePolygonArea(boundary);
  }

  /// Get field perimeter in meters
  double get perimeter {
    if (boundary.length < 2) return 0.0;
    double perimeter = 0.0;
    for (int i = 0; i < boundary.length; i++) {
      final current = boundary[i];
      final next = boundary[(i + 1) % boundary.length];
      perimeter += _calculateDistance(current, next);
    }
    return perimeter;
  }

  /// Get tasks by status for map clustering
  Map<TaskStatus, List<MapTaskLocation>> get tasksByStatus {
    final Map<TaskStatus, List<MapTaskLocation>> grouped = {};
    for (final taskLocation in taskLocations) {
      grouped.putIfAbsent(taskLocation.task.status, () => []).add(taskLocation);
    }
    return grouped;
  }

  /// Get task density (tasks per hectare)
  double get taskDensity {
    if (areaHectares == 0) return 0.0;
    return taskLocations.length / areaHectares;
  }

  /// Calculate polygon area using Shoelace formula
  double _calculatePolygonArea(List<MapPoint> points) {
    if (points.length < 3) return 0.0;

    double area = 0.0;
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      area += points[i].longitude * points[j].latitude;
      area -= points[j].longitude * points[i].latitude;
    }
    area = area.abs() / 2.0;

    // Convert to hectares (approximate conversion for Malaysia coordinates)
    return area * 111.32 * 111.32; // km² to ha conversion factor
  }

  /// Calculate distance between two points in meters
  double _calculateDistance(MapPoint point1, MapPoint point2) {
    const double earthRadius = 6371000; // Earth's radius in meters

    final double lat1Rad = point1.latitude * (3.14159265359 / 180);
    final double lat2Rad = point2.latitude * (3.14159265359 / 180);
    final double deltaLatRad = (point2.latitude - point1.latitude) * (3.14159265359 / 180);
    final double deltaLonRad = (point2.longitude - point1.longitude) * (3.14159265359 / 180);

    final double a = math.sin(deltaLatRad / 2) * math.sin(deltaLatRad / 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) *
        math.sin(deltaLonRad / 2) * math.sin(deltaLonRad / 2);
    final double c = 2 * math.asin(math.sqrt(a));

    return earthRadius * c;
  }

  MapFieldEntity copyWith({
    String? id,
    LandEntity? land,
    List<MapPoint>? boundary,
    List<MapTaskLocation>? taskLocations,
    MapCenter? center,
    MapBounds? bounds,
    MapFieldStyle? style,
    List<MapLayer>? layers,
    DateTime? lastUpdated,
  }) {
    return MapFieldEntity(
      id: id ?? this.id,
      land: land ?? this.land,
      boundary: boundary ?? this.boundary,
      taskLocations: taskLocations ?? this.taskLocations,
      center: center ?? this.center,
      bounds: bounds ?? this.bounds,
      style: style ?? this.style,
      layers: layers ?? this.layers,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Map point with coordinates and metadata
class MapPoint {
  final double latitude;
  final double longitude;
  final double? elevation; // in meters
  final Map<String, dynamic>? metadata;
  final DateTime? timestamp;

  const MapPoint({
    required this.latitude,
    required this.longitude,
    this.elevation,
    this.metadata,
    this.timestamp,
  });

  /// Convert to GeoJSON format
  Map<String, dynamic> toGeoJson() {
    return {
      'type': 'Feature',
      'geometry': {
        'type': 'Point',
        'coordinates': [longitude, latitude, elevation],
      },
      'properties': {
        'timestamp': timestamp?.toIso8601String(),
        ...?metadata,
      },
    };
  }

  /// Calculate distance to another point
  double distanceTo(MapPoint other) {
    const double earthRadius = 6371000; // meters

    final double lat1Rad = latitude * (3.14159265359 / 180);
    final double lat2Rad = other.latitude * (3.14159265359 / 180);
    final double deltaLatRad = (other.latitude - latitude) * (3.14159265359 / 180);
    final double deltaLonRad = (other.longitude - longitude) * (3.14159265359 / 180);

    final double a = math.sin(deltaLatRad / 2) * math.sin(deltaLatRad / 2) +
        math.cos(lat1Rad) * math.cos(lat2Rad) *
        math.sin(deltaLonRad / 2) * math.sin(deltaLonRad / 2);
    final double c = 2 * math.asin(math.sqrt(a));

    return earthRadius * c;
  }
}

/// Task location on the map with visualization details
class MapTaskLocation {
  final String id;
  final EnhancedFieldTaskEntity task;
  final MapPoint location;
  final MapTaskStyle style;
  final Map<String, dynamic>? metadata;
  final bool isVisible;
  final int zIndex;

  const MapTaskLocation({
    required this.id,
    required this.task,
    required this.location,
    required this.style,
    this.metadata,
    this.isVisible = true,
    this.zIndex = 1,
  });

  /// Get display priority for map clustering
  int get priority {
    switch (task.priorityLevel) {
      case 1:
        return 100; // Highest priority
      case 2:
        return 80;
      case 3:
        return 60;
      case 4:
        return 40;
      case 5:
        return 20; // Lowest priority
      default:
        return 50;
    }
  }

  /// Get icon for map display (based on domain TaskStatus)
  String get mapIcon {
    switch (task.status) {
      case TaskStatus.completed:
        return 'completed_task';
      case TaskStatus.inProgress:
        return 'in_progress_task';
      case TaskStatus.assigned:
        return 'assigned_task';
      case TaskStatus.review:
        return 'review_task';
      case TaskStatus.rejected:
        return 'rejected_task';
      case TaskStatus.cancelled:
        return 'cancelled_task';
      case TaskStatus.onHold:
        return 'on_hold_task';
      case TaskStatus.draft:
        return 'draft_task';
    }
  }

  /// Check if task is within radius of a point
  bool isWithinRadius(MapPoint center, double radiusMeters) {
    return location.distanceTo(center) <= radiusMeters;
  }
}

/// Map center point and zoom level
class MapCenter {
  final double latitude;
  final double longitude;
  final double zoom;
  final double bearing; // in degrees, 0 = north
  final double tilt; // in degrees, 0 = top-down

  const MapCenter({
    required this.latitude,
    required this.longitude,
    this.zoom = 15.0,
    this.bearing = 0.0,
    this.tilt = 0.0,
  });

  /// Create center from list of points
  factory MapCenter.fromPoints(List<MapPoint> points, {double zoom = 15.0}) {
    if (points.isEmpty) {
      return MapCenter(latitude: 3.1390, longitude: 101.6869, zoom: zoom); // KL center
    }

    final double avgLat = points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length;
    final double avgLng = points.map((p) => p.longitude).reduce((a, b) => a + b) / points.length;

    return MapCenter(
      latitude: avgLat,
      longitude: avgLng,
      zoom: zoom,
    );
  }
}

/// Map bounds (viewport) with NE and SW corners
class MapBounds {
  final MapPoint northEast;
  final MapPoint southWest;

  const MapBounds({
    required this.northEast,
    required this.southWest,
  });

  /// Create bounds from list of points
  factory MapBounds.fromPoints(List<MapPoint> points) {
    if (points.isEmpty) {
      return MapBounds(
        northEast: const MapPoint(latitude: 4.0, longitude: 104.0),
        southWest: const MapPoint(latitude: 1.0, longitude: 99.0),
      );
    }

    final double minLat = points.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
    final double maxLat = points.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
    final double minLng = points.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
    final double maxLng = points.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);

    return MapBounds(
      northEast: MapPoint(latitude: maxLat, longitude: maxLng),
      southWest: MapPoint(latitude: minLat, longitude: minLng),
    );
  }

  /// Get center point of bounds
  MapCenter get center {
    return MapCenter(
      latitude: (northEast.latitude + southWest.latitude) / 2,
      longitude: (northEast.longitude + southWest.longitude) / 2,
    );
  }

  /// Check if a point is within bounds
  bool contains(MapPoint point) {
    return point.latitude >= southWest.latitude &&
           point.latitude <= northEast.latitude &&
           point.longitude >= southWest.longitude &&
           point.longitude <= northEast.longitude;
  }
}

/// Styling for field visualization on map
class MapFieldStyle {
  final String fillColor;
  final String strokeColor;
  final double strokeOpacity;
  final double fillOpacity;
  final double strokeWidth;
  final bool isVisible;
  final Map<String, dynamic>? customProperties;

  const MapFieldStyle({
    this.fillColor = '#00BF6D',
    this.strokeColor = '#004D2D',
    this.strokeOpacity = 0.8,
    this.fillOpacity = 0.3,
    this.strokeWidth = 2.0,
    this.isVisible = true,
    this.customProperties,
  });

  /// Get style based on field status
  factory MapFieldStyle.fromStatus(String fieldStatus) {
    switch (fieldStatus.toLowerCase()) {
      case 'active':
        return const MapFieldStyle(
          fillColor: '#00BF6D',
          strokeColor: '#004D2D',
        );
      case 'preparing':
        return const MapFieldStyle(
          fillColor: '#F59E0B',
          strokeColor: '#92400E',
        );
      case 'harvested':
        return const MapFieldStyle(
          fillColor: '#6B7280',
          strokeColor: '#374151',
        );
      case 'fallow':
        return const MapFieldStyle(
          fillColor: '#FBBF24',
          strokeColor: '#A16207',
        );
      default:
        return const MapFieldStyle();
    }
  }
}

/// Styling for task markers on map
class MapTaskStyle {
  final String iconUrl;
  final String iconColor;
  final double iconSize;
  final String label;
  final String labelColor;
  final bool showLabel;
  final double scale;
  final double opacity;

  const MapTaskStyle({
    required this.iconUrl,
    this.iconColor = '#00BF6D',
    this.iconSize = 24.0,
    this.label = '',
    this.labelColor = '#000000',
    this.showLabel = false,
    this.scale = 1.0,
    this.opacity = 1.0,
  });

  /// Get style based on domain TaskStatus
  factory MapTaskStyle.fromTaskStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.completed:
        return const MapTaskStyle(
          iconUrl: 'check_circle',
          iconColor: '#00BF6D',
          iconSize: 24.0,
        );
      case TaskStatus.inProgress:
        return const MapTaskStyle(
          iconUrl: 'hourglass_top',
          iconColor: '#3B82F6',
          iconSize: 24.0,
        );
      case TaskStatus.assigned:
        return const MapTaskStyle(
          iconUrl: 'schedule',
          iconColor: '#F59E0B',
          iconSize: 20.0,
        );
      case TaskStatus.review:
        return const MapTaskStyle(
          iconUrl: 'rate_review',
          iconColor: '#8B5CF6',
          iconSize: 20.0,
        );
      case TaskStatus.rejected:
        return const MapTaskStyle(
          iconUrl: 'report',
          iconColor: '#EF4444',
          iconSize: 20.0,
        );
      case TaskStatus.cancelled:
        return const MapTaskStyle(
          iconUrl: 'cancel',
          iconColor: '#6B7280',
          iconSize: 20.0,
        );
      case TaskStatus.onHold:
        return const MapTaskStyle(
          iconUrl: 'pause',
          iconColor: '#8B5CF6',
          iconSize: 20.0,
        );
      case TaskStatus.draft:
        return const MapTaskStyle(
          iconUrl: 'edit',
          iconColor: '#9CA3AF',
          iconSize: 20.0,
        );
    }
  }
}

/// Map layer for additional data visualization
class MapLayer {
  final String id;
  final String name;
  final MapLayerType type;
  final bool isVisible;
  final double opacity;
  final int zIndex;
  final Map<String, dynamic>? data;
  final MapLayerStyle? style;

  const MapLayer({
    required this.id,
    required this.name,
    required this.type,
    this.isVisible = true,
    this.opacity = 1.0,
    this.zIndex = 0,
    this.data,
    this.style,
  });
}

/// Types of map layers
enum MapLayerType {
  fields('Fields'),
  tasks('Tasks'),
  weather('Weather'),
  soil('Soil Data'),
  irrigation('Irrigation'),
  satellite('Satellite Imagery'),
  elevation('Elevation');

  const MapLayerType(this.displayName);
  final String displayName;
}

/// Styling for map layers
class MapLayerStyle {
  final String? color;
  final double? strokeWidth;
  final double? fillOpacity;
  final Map<String, dynamic>? customStyle;

  const MapLayerStyle({
    this.color,
    this.strokeWidth,
    this.fillOpacity,
    this.customStyle,
  });
}

/// Map clustering for task visualization
class MapCluster {
  final String id;
  final MapPoint center;
  final List<MapTaskLocation> tasks;
  final int count;
  final MapClusterStyle style;

  const MapCluster({
    required this.id,
    required this.center,
    required this.tasks,
    required this.count,
    required this.style,
  });

  /// Get cluster radius based on task count
  double get radius {
    if (count <= 5) return 20.0;
    if (count <= 10) return 25.0;
    if (count <= 20) return 30.0;
    return 35.0;
  }

  /// Get cluster color based on task distribution and overdue state
  String get clusterColor {
    if (tasks.any((t) => t.task.isOverdue)) {
      return '#EF4444'; // Red for overdue tasks
    }
    if (tasks.any((t) => t.task.status == TaskStatus.inProgress || t.task.status == TaskStatus.assigned)) {
      return '#3B82F6'; // Blue for active/assigned tasks
    }
    return '#00BF6D'; // Green for completed/others
  }
}

/// Styling for map clusters
class MapClusterStyle {
  final String color;
  final String textColor;
  final double fontSize;
  final String fontFamily;
  final double borderWidth;
  final String borderColor;

  const MapClusterStyle({
    this.color = '#00BF6D',
    this.textColor = '#FFFFFF',
    this.fontSize = 14.0,
    this.fontFamily = 'Arial',
    this.borderWidth = 2.0,
    this.borderColor = '#FFFFFF',
  });
}
