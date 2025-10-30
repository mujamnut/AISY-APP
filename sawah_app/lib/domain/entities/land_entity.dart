import 'package:equatable/equatable.dart';

/// Land (Sawah) entity (domain layer)
/// Business logic representation of a rice field
class LandEntity extends Equatable {
  final String id;
  final DateTime createdAt;
  final String name;
  final double areaHectares;
  final String location;
  final bool isRented;
  final String? tenant;
  final DateTime? rentalStartDate;
  final DateTime? rentalEndDate;
  final double? rentalPrice;
  final String userId;
  final double? latitude;
  final double? longitude;
  final String? polygon; // GeoJSON polygon data
  final String? cropType;
  final String? status;
  final String? assignedStaffName;
  final String? assignedStaffAvatarUrl;

  const LandEntity({
    required this.id,
    required this.createdAt,
    required this.name,
    required this.areaHectares,
    required this.location,
    this.isRented = false,
    this.tenant,
    this.rentalStartDate,
    this.rentalEndDate,
    this.rentalPrice,
    required this.userId,
    this.latitude,
    this.longitude,
    this.polygon,
    this.cropType,
    this.status,
    this.assignedStaffName,
    this.assignedStaffAvatarUrl,
  });

  /// Check if land has coordinates
  bool get hasCoordinates => latitude != null && longitude != null;

  /// Check if land has polygon data
  bool get hasPolygon => polygon != null && polygon!.isNotEmpty;

  /// Check if land is active
  bool get isActive => status?.toLowerCase() == 'active';

  /// Check if land is currently rented
  bool get isCurrentlyRented {
    if (!isRented) return false;
    if (rentalEndDate == null) return true;
    return DateTime.now().isBefore(rentalEndDate!);
  }

  /// Get rental status text
  String get rentalStatus {
    if (!isRented) return 'Tidak disewakan';
    if (isCurrentlyRented) return 'Disewakan';
    return 'Sewa tamat';
  }

  /// Get formatted area
  String get formattedArea {
    if (areaHectares == 0.0) {
      return '0.00 hektar';
    }
    return '${areaHectares.toStringAsFixed(2)} hektar';
  }

  /// Get formatted created date
  String get formattedCreatedDate {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 365) {
      return '${difference.inDays ~/ 365} tahun lalu';
    } else if (difference.inDays > 30) {
      return '${difference.inDays ~/ 30} bulan lalu';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} hari lalu';
    } else {
      return 'Hari ini';
    }
  }

  @override
  List<Object?> get props => [
        id,
        createdAt,
        name,
        areaHectares,
        location,
        isRented,
        tenant,
        rentalStartDate,
        rentalEndDate,
        rentalPrice,
        userId,
        latitude,
        longitude,
        polygon,
        cropType,
        status,
        assignedStaffName,
        assignedStaffAvatarUrl,
      ];

  /// Copy with method
  LandEntity copyWith({
    String? id,
    DateTime? createdAt,
    String? name,
    double? areaHectares,
    String? location,
    bool? isRented,
    String? tenant,
    DateTime? rentalStartDate,
    DateTime? rentalEndDate,
    double? rentalPrice,
    String? userId,
    double? latitude,
    double? longitude,
    String? polygon,
    String? cropType,
    String? status,
    String? assignedStaffName,
    String? assignedStaffAvatarUrl,
  }) {
    return LandEntity(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      name: name ?? this.name,
      areaHectares: areaHectares ?? this.areaHectares,
      location: location ?? this.location,
      isRented: isRented ?? this.isRented,
      tenant: tenant ?? this.tenant,
      rentalStartDate: rentalStartDate ?? this.rentalStartDate,
      rentalEndDate: rentalEndDate ?? this.rentalEndDate,
      rentalPrice: rentalPrice ?? this.rentalPrice,
      userId: userId ?? this.userId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      polygon: polygon ?? this.polygon,
      cropType: cropType ?? this.cropType,
      status: status ?? this.status,
      assignedStaffName: assignedStaffName ?? this.assignedStaffName,
      assignedStaffAvatarUrl:
          assignedStaffAvatarUrl ?? this.assignedStaffAvatarUrl,
    );
  }
}
