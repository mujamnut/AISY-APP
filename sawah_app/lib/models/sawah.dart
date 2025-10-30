class Sawah {
  final String id;
  final String name; // Matches database 'name' field
  final String? ownerId; // Matches database 'owner_id' field
  final DateTime createdAt; // Matches database 'created_at'
  final double? areaHectares; // Matches database 'area_hectares'
  final String? locationJson; // Matches database 'location_json'
  final double? latitude; // Matches database 'latitude'
  final double? longitude; // Matches database 'longitude'

  // Lease information
  final DateTime? leaseStart; // Matches database 'lease_start'
  final DateTime? leaseEnd; // Matches database 'lease_end'

  // Automation fields (already in database)
  final DateTime? startDate; // Matches database 'start_date'
  final DateTime? endDate; // Matches database 'end_date'
  final String? currentPhase; // Matches database 'current_phase'
  final double progressPercent; // Matches database 'progress_percent'
  final String? lifecycleStatus; // Matches database 'lifecycle_status'
  final DateTime? lastPhaseUpdate; // Matches database 'last_phase_update'
  final DateTime? estimatedHarvestDate; // Matches database 'estimated_harvest_date'

  // Legacy fields for backward compatibility
  final String? lokasi; // Will be mapped from locationJson
  final bool disewakan; // Derived from lease information
  final String? penyewa; // Additional field for client info
  final double? hargaSewa; // Additional field for rent price
  final String? userId; // Mapped from ownerId for compatibility
  final double? lat; // Mapped from latitude for compatibility
  final double? lng; // Mapped from longitude for compatibility
  final String? polygon; // Will be mapped from location geometry
  final String? cropType; // Additional field for crop type
  final String? status; // Mapped from lifecycleStatus
  final String? assignedStaffName;
  final String? assignedStaffAvatarUrl;

  Sawah({
    required this.id,
    required this.name,
    this.ownerId,
    required this.createdAt,
    this.areaHectares,
    this.locationJson,
    this.latitude,
    this.longitude,
    this.leaseStart,
    this.leaseEnd,
    this.startDate,
    this.endDate,
    this.currentPhase,
    this.progressPercent = 0.0,
    this.lifecycleStatus = 'Active',
    this.lastPhaseUpdate,
    this.estimatedHarvestDate,
    // Legacy compatibility fields
    this.lokasi,
    this.disewakan = false,
    this.penyewa,
    this.hargaSewa,
    this.userId,
    this.lat,
    this.lng,
    this.polygon,
    this.cropType,
    this.status,
    this.assignedStaffName,
    this.assignedStaffAvatarUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      // Database fields
      'id': id,
      'name': name,
      'owner_id': ownerId,
      'created_at': createdAt.toIso8601String(),
      'area_hectares': areaHectares,
      'location_json': locationJson,
      'latitude': latitude,
      'longitude': longitude,
      'lease_start': leaseStart?.toIso8601String(),
      'lease_end': leaseEnd?.toIso8601String(),
      // Automation fields
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'current_phase': currentPhase,
      'progress_percent': progressPercent,
      'lifecycle_status': lifecycleStatus,
      'last_phase_update': lastPhaseUpdate?.toIso8601String(),
      'estimated_harvest_date': estimatedHarvestDate?.toIso8601String(),
      // Legacy fields (for backward compatibility)
      'nama': name, // Alias for name
      'luas_hektar': areaHectares, // Alias for areaHectares
      'lokasi': lokasi ?? locationJson,
      'disewakan': disewakan,
      'penyewa': penyewa,
      'tarikh_mula_sewa': leaseStart?.toIso8601String(), // Map to lease_start
      'tarikh_tamat_sewa': leaseEnd?.toIso8601String(), // Map to lease_end
      'harga_sewa': hargaSewa,
      'user_id': userId ?? ownerId,
      'lat': lat ?? latitude,
      'lng': lng ?? longitude,
      'polygon': polygon,
      'crop_type': cropType,
      'status': status ?? lifecycleStatus,
      'assigned_staff_name': assignedStaffName,
      'assigned_staff_avatar_url': assignedStaffAvatarUrl,
    };
  }

  factory Sawah.fromMap(Map<String, dynamic> map) {
    // Parse dates safely
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      final str = v.toString();
      return DateTime.tryParse(str);
    }

    // Parse numbers safely
    double? parseNumber(dynamic v) {
      if (v == null) return null;
      return v is num ? v.toDouble() : double.tryParse(v.toString());
    }

    return Sawah(
      // Database fields
      id: map['id'] as String,
      name: map['name'] as String? ?? map['nama'] as String? ?? '',
      ownerId: map['owner_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      areaHectares: parseNumber(map['area_hectares']) ?? parseNumber(map['luas_hektar']),
      locationJson: map['location_json'] as String?,
      latitude: parseNumber(map['latitude']) ?? parseNumber(map['lat']),
      longitude: parseNumber(map['longitude']) ?? parseNumber(map['lng']),
      leaseStart: parseDate(map['lease_start'] ?? map['tarikh_mula_sewa']),
      leaseEnd: parseDate(map['lease_end'] ?? map['tarikh_tamat_sewa']),

      // Automation fields
      startDate: parseDate(map['start_date']),
      endDate: parseDate(map['end_date']),
      currentPhase: map['current_phase'] as String?,
      progressPercent: parseNumber(map['progress_percent']) ?? 0.0,
      lifecycleStatus: map['lifecycle_status'] as String? ?? 'Active',
      lastPhaseUpdate: parseDate(map['last_phase_update']),
      estimatedHarvestDate: parseDate(map['estimated_harvest_date']),

      // Legacy compatibility fields
      lokasi: map['lokasi'] as String? ?? map['location_json'] as String?,
      disewakan: map['disewakan'] as bool? ?? false,
      penyewa: map['penyewa'] as String?,
      hargaSewa: parseNumber(map['harga_sewa']),
      userId: map['user_id'] as String? ?? map['owner_id'] as String?,
      lat: parseNumber(map['lat']),
      lng: parseNumber(map['lng']),
      polygon: map['polygon'] as String?,
      cropType: map['crop_type'] as String? ?? map['crop'] as String?,
      status: map['status'] as String? ?? map['lifecycle_status'] as String?,
      assignedStaffName: map['assigned_staff_name'] as String? ?? map['staff_name'] as String?,
      assignedStaffAvatarUrl: map['assigned_staff_avatar_url'] as String? ?? map['staff_avatar_url'] as String?,
    );
  }

  /// Copy with method for automation updates
  Sawah copyWith({
    String? id,
    String? name,
    String? ownerId,
    DateTime? createdAt,
    double? areaHectares,
    String? locationJson,
    double? latitude,
    double? longitude,
    DateTime? leaseStart,
    DateTime? leaseEnd,
    DateTime? startDate,
    DateTime? endDate,
    String? currentPhase,
    double? progressPercent,
    String? lifecycleStatus,
    DateTime? lastPhaseUpdate,
    DateTime? estimatedHarvestDate,
    // Legacy compatibility fields
    String? lokasi,
    bool? disewakan,
    String? penyewa,
    double? hargaSewa,
    String? userId,
    double? lat,
    double? lng,
    String? polygon,
    String? cropType,
    String? status,
    String? assignedStaffName,
    String? assignedStaffAvatarUrl,
  }) {
    return Sawah(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      createdAt: createdAt ?? this.createdAt,
      areaHectares: areaHectares ?? this.areaHectares,
      locationJson: locationJson ?? this.locationJson,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      leaseStart: leaseStart ?? this.leaseStart,
      leaseEnd: leaseEnd ?? this.leaseEnd,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      currentPhase: currentPhase ?? this.currentPhase,
      progressPercent: progressPercent ?? this.progressPercent,
      lifecycleStatus: lifecycleStatus ?? this.lifecycleStatus,
      lastPhaseUpdate: lastPhaseUpdate ?? this.lastPhaseUpdate,
      estimatedHarvestDate: estimatedHarvestDate ?? this.estimatedHarvestDate,
      // Legacy compatibility fields
      lokasi: lokasi ?? this.lokasi,
      disewakan: disewakan ?? this.disewakan,
      penyewa: penyewa ?? this.penyewa,
      hargaSewa: hargaSewa ?? this.hargaSewa,
      userId: userId ?? this.userId,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      polygon: polygon ?? this.polygon,
      cropType: cropType ?? this.cropType,
      status: status ?? this.status,
      assignedStaffName: assignedStaffName ?? this.assignedStaffName,
      assignedStaffAvatarUrl: assignedStaffAvatarUrl ?? this.assignedStaffAvatarUrl,
    );
  }

  // Backward compatibility getters
  String get nama => name;
  double get luasHektar => areaHectares ?? 0.0;
  DateTime? get tarikhMulaSewa => leaseStart;
  DateTime? get tarikhTamatSewa => leaseEnd;

  /// Get phase display name in Malay
  String get phaseDisplayName {
    switch (currentPhase?.toLowerCase()) {
      case 'penyediaan_tanah':
        return 'Penyediaan Tanah';
      case 'penanaman':
        return 'Penanaman';
      case 'pertumbuhan':
        return 'Pertumbuhan';
      case 'pembajaan_dan_penjagaan':
        return 'Pembajaan & Penjagaan';
      case 'persediaan_tuaian':
        return 'Persediaan Tuaian';
      case 'siap_dituai':
        return 'Siap Dituai';
      default:
        return currentPhase ?? 'Belum Dimulakan';
    }
  }

  /// Check if harvest is approaching (within 7 days)
  bool get isHarvestApproaching {
    if (estimatedHarvestDate == null) return false;
    final daysUntilHarvest = estimatedHarvestDate!.difference(DateTime.now()).inDays;
    return daysUntilHarvest <= 7 && daysUntilHarvest > 0;
  }

  /// Check if harvest is overdue
  bool get isHarvestOverdue {
    if (estimatedHarvestDate == null) return false;
    return DateTime.now().isAfter(estimatedHarvestDate!);
  }

  /// Get harvest status text
  String get harvestStatus {
    if (estimatedHarvestDate == null) return 'Tidak ditetapkan';

    if (isHarvestOverdue) {
      return 'Tuaian Lewat';
    } else if (isHarvestApproaching) {
      return 'Hampir Tuai';
    } else {
      final days = estimatedHarvestDate!.difference(DateTime.now()).inDays;
      if (days > 30) {
        return '$days hari lagi';
      } else if (days > 7) {
        return '${(days / 7).floor()} minggu lagi';
      } else {
        return '$days hari lagi';
      }
    }
  }

  /// Check if field needs attention
  bool get needsAttention {
    return isHarvestOverdue ||
           (progressPercent > 50 && (lastPhaseUpdate != null &&
               DateTime.now().difference(lastPhaseUpdate!).inDays > 30));
  }

  /// Get status color for UI
  String get statusColor {
    switch (lifecycleStatus?.toLowerCase()) {
      case 'active':
        return '#10B981'; // Green
      case 'complete':
        return '#3B82F6'; // Blue
      case 'overdue':
        return '#EF4444'; // Red
      default:
        return '#6B7280'; // Gray
    }
  }

  /// Get progress color based on percentage
  String get progressColor {
    if (progressPercent >= 80) {
      return '#10B981'; // Green
    } else if (progressPercent >= 50) {
      return '#3B82F6'; // Blue
    } else if (progressPercent >= 25) {
      return '#F59E0B'; // Orange
    } else {
      return '#6B7280'; // Gray
    }
  }
}
