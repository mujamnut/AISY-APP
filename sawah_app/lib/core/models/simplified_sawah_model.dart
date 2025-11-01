/// Simplified Sawah (Field) Model for Clean Architecture
///
/// This model directly maps to the 'lands' table in database
/// Removed all backward compatibility and complexity
class SimplifiedSawah {
  // Primary fields from database
  final String id;
  final String name;
  final String? ownerId;
  final DateTime? createdAt;

  // Location information
  final String? location; // PostGIS geometry point
  final String? locationJson;
  final double? latitude;
  final double? longitude;

  // Area and lease information
  final double? areaHectares;
  final DateTime? leaseStart;
  final DateTime? leaseEnd;

  // Automation and lifecycle
  final DateTime? startDate;
  final DateTime? endDate;
  final String? currentPhase;
  final double progressPercent;
  final String? lifecycleStatus;
  final DateTime? lastPhaseUpdate;
  final DateTime? estimatedHarvestDate;
  final DateTime? forecastCompletionDate;

  // Additional information
  final String? cropType;
  final String? assignedStaffId;
  final String? assignedStaffName;
  final String? assignedStaffAvatarUrl;

  const SimplifiedSawah({
    required this.id,
    required this.name,
    this.ownerId,
    this.createdAt,
    this.location,
    this.locationJson,
    this.latitude,
    this.longitude,
    this.areaHectares,
    this.leaseStart,
    this.leaseEnd,
    this.startDate,
    this.endDate,
    this.currentPhase,
    this.progressPercent = 0.0,
    this.lifecycleStatus,
    this.lastPhaseUpdate,
    this.estimatedHarvestDate,
    this.forecastCompletionDate,
    this.cropType,
    this.assignedStaffId,
    this.assignedStaffName,
    this.assignedStaffAvatarUrl,
  });

  /// Create from database map
  factory SimplifiedSawah.fromMap(Map<String, dynamic> map) {
    return SimplifiedSawah(
      id: map['id'] as String,
      name: map['name'] as String,
      ownerId: map['owner_id'] as String?,
      createdAt: _parseDateTime(map['created_at']),
      location: _parseLocation(map['location']), // Handle geometry properly
      locationJson: map['location_json'] as String?,
      latitude: _parseDouble(map['latitude']),
      longitude: _parseDouble(map['longitude']),
      areaHectares: _parseDouble(map['area_hectares']),
      leaseStart: _parseDate(map['lease_start']),
      leaseEnd: _parseDate(map['lease_end']),
      startDate: _parseDate(map['start_date']),
      endDate: _parseDate(map['end_date']),
      currentPhase: map['current_phase'] as String?,
      progressPercent: _parseDouble(map['progress_percent']) ?? 0.0,
      lifecycleStatus: map['lifecycle_status'] as String?,
      lastPhaseUpdate: _parseDateTime(map['last_phase_update']),
      estimatedHarvestDate: _parseDate(map['estimated_harvest_date']),
      forecastCompletionDate: _parseDate(map['forecast_completion_date']),
      cropType: map['crop_type'] as String?,
      assignedStaffId: map['assigned_staff_id'] as String?,
      assignedStaffName: map['assigned_staff_name'] as String?,
      assignedStaffAvatarUrl: map['assigned_staff_avatar_url'] as String?,
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'owner_id': ownerId,
      'created_at': createdAt?.toIso8601String(),
      'location': location,
      'location_json': locationJson,
      'latitude': latitude,
      'longitude': longitude,
      'area_hectares': areaHectares,
      'lease_start': leaseStart?.toIso8601String(),
      'lease_end': leaseEnd?.toIso8601String(),
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'current_phase': currentPhase,
      'progress_percent': progressPercent,
      'lifecycle_status': lifecycleStatus,
      'last_phase_update': lastPhaseUpdate?.toIso8601String(),
      'estimated_harvest_date': estimatedHarvestDate?.toIso8601String(),
      'forecast_completion_date': forecastCompletionDate?.toIso8601String(),
      'crop_type': cropType,
      'assigned_staff_id': assignedStaffId,
      'assigned_staff_name': assignedStaffName,
      'assigned_staff_avatar_url': assignedStaffAvatarUrl,
    };
  }

  /// Create a copy with updated values
  SimplifiedSawah copyWith({
    String? id,
    String? name,
    String? ownerId,
    DateTime? createdAt,
    String? location,
    String? locationJson,
    double? latitude,
    double? longitude,
    double? areaHectares,
    DateTime? leaseStart,
    DateTime? leaseEnd,
    DateTime? startDate,
    DateTime? endDate,
    String? currentPhase,
    double? progressPercent,
    String? lifecycleStatus,
    DateTime? lastPhaseUpdate,
    DateTime? estimatedHarvestDate,
    DateTime? forecastCompletionDate,
    String? cropType,
    String? assignedStaffId,
    String? assignedStaffName,
    String? assignedStaffAvatarUrl,
  }) {
    return SimplifiedSawah(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt ?? this.createdAt,
      location: location ?? this.location,
      locationJson: locationJson ?? this.locationJson,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      areaHectares: areaHectares ?? this.areaHectares,
      leaseStart: leaseStart ?? this.leaseStart,
      leaseEnd: leaseEnd ?? this.leaseEnd,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      currentPhase: currentPhase ?? this.currentPhase,
      progressPercent: progressPercent ?? this.progressPercent,
      lifecycleStatus: lifecycleStatus ?? this.lifecycleStatus,
      lastPhaseUpdate: lastPhaseUpdate ?? this.lastPhaseUpdate,
      estimatedHarvestDate: estimatedHarvestDate ?? this.estimatedHarvestDate,
      forecastCompletionDate: forecastCompletionDate ?? this.forecastCompletionDate,
      cropType: cropType ?? this.cropType,
      assignedStaffId: assignedStaffId ?? this.assignedStaffId,
      assignedStaffName: assignedStaffName ?? this.assignedStaffName,
      assignedStaffAvatarUrl: assignedStaffAvatarUrl ?? this.assignedStaffAvatarUrl,
    );
  }

  // Computed properties for backward compatibility with existing UI

  /// Get field name (legacy support)
  String get nama => name;

  /// Get location string (legacy support)
  String? get lokasi => locationJson ?? (latitude != null && longitude != null
      ? '$latitude, $longitude'
      : null);

  /// Get area in hectares (legacy support)
  String get luasHektar => areaHectares != null
      ? '${areaHectares!.toStringAsFixed(2)} ha'
      : '0.00 ha';

  /// Check if field is rented (based on lease information)
  bool get disewakan {
    if (leaseStart == null || leaseEnd == null) return false;
    final now = DateTime.now();
    return now.isAfter(leaseStart!) && now.isBefore(leaseEnd!);
  }

  /// Get display status
  String get status {
    if (lifecycleStatus != null) {
      switch (lifecycleStatus!.toLowerCase()) {
        case 'active':
          return disewakan ? 'Rented' : 'Active';
        case 'complete':
          return 'Completed';
        case 'overdue':
          return 'Overdue';
        default:
          return lifecycleStatus!;
      }
    }
    return disewakan ? 'Rented' : 'Active';
  }

  /// Get user-friendly location
  String get displayLocation {
    if (lokasi != null && lokasi!.isNotEmpty) return lokasi!;
    return 'Location not set';
  }

  /// Get display area
  String get displayArea {
    if (areaHectares != null) {
      return '${areaHectares!.toStringAsFixed(1)} ha';
    }
    return 'Area not specified';
  }

  /// Get phase display name
  String get displayPhase {
    if (currentPhase == null) return 'No phase';

    switch (currentPhase!.toLowerCase()) {
      case 'penyediaan_tanah':
        return 'Penyediaan Tanah';
      case 'penanaman':
        return 'Penanaman';
      case 'penjagaan':
        return 'Penjagaan Tanaman';
      case 'penuaian':
        return 'Penuaian';
      case 'pasca_penuaian':
        return 'Pasca Penuaian';
      default:
        return currentPhase!;
    }
  }

  /// Get progress color based on percentage
  String get progressColor {
    if (progressPercent >= 80) return 'green';
    if (progressPercent >= 50) return 'blue';
    if (progressPercent >= 25) return 'orange';
    return 'red';
  }

  /// Check if field needs attention
  bool get needsAttention {
    // If progress is stuck for too long
    if (lastPhaseUpdate != null) {
      final daysSinceLastUpdate = DateTime.now().difference(lastPhaseUpdate!).inDays;
      if (daysSinceLastUpdate > 14 && progressPercent < 100) return true;
    }

    // If nearing or past harvest date
    if (estimatedHarvestDate != null) {
      final daysToHarvest = estimatedHarvestDate!.difference(DateTime.now()).inDays;
      if (daysToHarvest <= 7 && daysToHarvest >= 0) return true;
      if (daysToHarvest < 0) return true;
    }

    return false;
  }

  @override
  String toString() {
    return 'SimplifiedSawah(id: $id, name: $name, status: $status, progress: ${progressPercent.toStringAsFixed(1)}%)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SimplifiedSawah && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  // Private helper methods for safe parsing
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    if (value is DateTime) return value;
    return null;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String) return DateTime.tryParse(value);
    if (value is DateTime) return value;
    return null;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static String? _parseLocation(dynamic value) {
    if (value == null) return null;

    // Handle PostGIS geometry object (Map)
    if (value is Map<String, dynamic>) {
      // Try to extract WKT format from geometry object
      final wkt = value['wkt'] as String?;
      if (wkt != null) return wkt;

      // Fallback: try other common keys
      if (value.containsKey('coordinates')) {
        return value['coordinates'].toString();
      }

      // Last resort: convert map to string
      return value.toString();
    }

    // Handle WKT string directly
    if (value is String) {
      // Check if it's already in proper format
      if (value.contains('POLYGON') || value.contains('POINT')) {
        return value;
      }
      return value; // Return as-is for other string formats
    }

    return null;
  }
}

// Extension methods for easier usage
extension SimplifiedSawahExtensions on SimplifiedSawah {
  /// Convert to legacy Sawah format for compatibility with existing UI
  Map<String, dynamic> toLegacyFormat() {
    return {
      'id': id,
      'nama': name, // Legacy field name
      'name': name, // New field name
      'ownerId': ownerId,
      'userId': ownerId, // Legacy compatibility
      'createdAt': createdAt,
      'areaHectares': areaHectares,
      'luasHektar': areaHectares, // Legacy compatibility
      'lokasi': lokasi,
      'disewakan': disewakan,
      'penyewa': assignedStaffName,
      'currentPhase': currentPhase,
      'progressPercent': progressPercent,
      'lifecycleStatus': lifecycleStatus,
      'cropType': cropType,
      'assignedStaffId': assignedStaffId,
      'assignedStaffName': assignedStaffName,
    };
  }
}
