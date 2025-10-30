import 'package:flutter/foundation.dart';
import '../../domain/entities/land_entity.dart';

/// Land model (data layer)
/// Handles database serialization/deserialization
class LandModel extends LandEntity {
  const LandModel({
    required super.id,
    required super.createdAt,
    required super.name,
    required super.areaHectares,
    required super.location,
    super.isRented = false,
    super.tenant,
    super.rentalStartDate,
    super.rentalEndDate,
    super.rentalPrice,
    required super.userId,
    super.latitude,
    super.longitude,
    super.polygon,
    super.cropType,
    super.status,
    super.assignedStaffName,
    super.assignedStaffAvatarUrl,
  });

  /// Create model from entity
  factory LandModel.fromEntity(LandEntity entity) {
    return LandModel(
      id: entity.id,
      createdAt: entity.createdAt,
      name: entity.name,
      areaHectares: entity.areaHectares,
      location: entity.location,
      isRented: entity.isRented,
      tenant: entity.tenant,
      rentalStartDate: entity.rentalStartDate,
      rentalEndDate: entity.rentalEndDate,
      rentalPrice: entity.rentalPrice,
      userId: entity.userId,
      latitude: entity.latitude,
      longitude: entity.longitude,
      polygon: entity.polygon,
      cropType: entity.cropType,
      status: entity.status,
      assignedStaffName: entity.assignedStaffName,
      assignedStaffAvatarUrl: entity.assignedStaffAvatarUrl,
    );
  }

  /// Create model from database map
  factory LandModel.fromMap(Map<String, dynamic> map) {
    // Handle location - prioritize GeoJSON polygon data, fallback to name, then default
    String locationText = map['name'] as String? ?? 'Unknown Location';

    // Extract coordinates if we have them
    double? lat = map['lat'] != null
        ? (map['lat'] as num?)?.toDouble()
        : null;
    double? lng = map['lng'] != null
        ? (map['lng'] as num?)?.toDouble()
        : null;

    // Extract polygon data (priority: location_json > location_wkt)
    String? polygon = map['location_json'] as String?;
    String? locationWkt = map['location_wkt'] as String?;

    if (polygon != null) {
      final displayPolygon = polygon.length > 100 ? '${polygon.substring(0, 100)}...' : polygon;
      debugPrint('Database polygon (GeoJSON): $displayPolygon');
    } else if (locationWkt != null) {
      final displayWkt = locationWkt.length > 100 ? '${locationWkt.substring(0, 100)}...' : locationWkt;
      debugPrint('Database location (WKT): $displayWkt');
      // Convert WKT to GeoJSON for consistency
      polygon = locationWkt;
    } else {
      debugPrint('No polygon data found in database');
    }

    // Parse area_hectares from database (calculated by PostGIS)
    double areaHectares = 0.0;
    if (map['area_hectares'] != null) {
      areaHectares = (map['area_hectares'] as num).toDouble();
      debugPrint('Database area_hectares: $areaHectares');
    } else {
      debugPrint('No area_hectares found in database, using 0.0');
    }

    return LandModel(
      id: map['id'] as String,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'].toString())
          : DateTime.now(),
      name: map['name'] as String? ?? 'Unknown',
      areaHectares: areaHectares,
      location: locationText,
      isRented: false, // Default since not in table
      tenant: null,
      rentalStartDate: map['lease_start'] != null
          ? DateTime.parse(map['lease_start'].toString())
          : null,
      rentalEndDate: map['lease_end'] != null
          ? DateTime.parse(map['lease_end'].toString())
          : null,
      rentalPrice: null,
      userId: map['owner_id'] as String? ?? '',
      latitude: lat,
      longitude: lng,
      polygon: polygon,
      cropType: null,
      status: 'active',
      assignedStaffName: null,
      assignedStaffAvatarUrl: null,
    );
  }

  /// Convert model to database map (for INSERT/UPDATE)
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'owner_id': userId,
      'lease_start': rentalStartDate?.toIso8601String(),
      'lease_end': rentalEndDate?.toIso8601String(),
      'area_hectares': areaHectares,
    };

    // Only include id if it's not empty (for updates)
    if (id.isNotEmpty && id != '') {
      map['id'] = id;
    }

    // createdAt is always non-null, include it
    map['created_at'] = createdAt.toIso8601String();

    // Handle location data - prioritize location field (WKT), fallback to polygon field (GeoJSON)
    if (location.isNotEmpty && location.startsWith('POLYGON')) {
      // Use WKT location field directly (from map screen)
      map['location'] = location;
      debugPrint('Using WKT location field for database update');
    } else if (polygon != null && polygon!.isNotEmpty) {
      // Store GeoJSON polygon in location_json field
      map['location_json'] = polygon;
      debugPrint('Using GeoJSON polygon data for database update');
    } else if (latitude != null && longitude != null) {
      // Only create default polygon if we have coordinates but no polygon
      debugPrint('WARNING: Creating default small polygon for land with no polygon data');
      // Create a small polygon (approximately 10m x 10m square)
      final offset = 0.0001;
      final x1 = longitude! - offset;
      final y1 = latitude! - offset;
      final x2 = longitude! + offset;
      final y2 = latitude! - offset;
      final x3 = longitude! + offset;
      final y3 = latitude! + offset;
      final x4 = longitude! - offset;
      final y4 = latitude! + offset;
      map['location'] = 'POLYGON(($x1 $y1, $x2 $y2, $x3 $y3, $x4 $y4, $x1 $y1))';
      debugPrint('Created default WKT polygon for database update');
    }

    // Add latitude and longitude coordinates if available
    if (latitude != null) {
      map['latitude'] = latitude;
    }
    if (longitude != null) {
      map['longitude'] = longitude;
    }

    return map;
  }

  /// Convert to entity
  LandEntity toEntity() {
    return LandEntity(
      id: id,
      createdAt: createdAt,
      name: name,
      areaHectares: areaHectares,
      location: location,
      isRented: isRented,
      tenant: tenant,
      rentalStartDate: rentalStartDate,
      rentalEndDate: rentalEndDate,
      rentalPrice: rentalPrice,
      userId: userId,
      latitude: latitude,
      longitude: longitude,
      polygon: polygon,
      cropType: cropType,
      status: status,
      assignedStaffName: assignedStaffName,
      assignedStaffAvatarUrl: assignedStaffAvatarUrl,
    );
  }
}
