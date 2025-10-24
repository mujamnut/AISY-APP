class Sawah {
  final String id;
  final DateTime createdAt;
  final String nama;
  final double luasHektar;
  final String lokasi;
  final bool disewakan;
  final String? penyewa;
  final DateTime? tarikhMulaSewa;
  final DateTime? tarikhTamatSewa;
  final double? hargaSewa;
  final String userId;
  // Optional extended fields from lands table
  final double? lat;
  final double? lng;
  final String? cropType;
  final String? status;
  final String? assignedStaffName;
  final String? assignedStaffAvatarUrl;

  Sawah({
    required this.id,
    required this.createdAt,
    required this.nama,
    required this.luasHektar,
    required this.lokasi,
    this.disewakan = false,
    this.penyewa,
    this.tarikhMulaSewa,
    this.tarikhTamatSewa,
    this.hargaSewa,
    required this.userId,
    this.lat,
    this.lng,
    this.cropType,
    this.status,
    this.assignedStaffName,
    this.assignedStaffAvatarUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'created_at': createdAt.toIso8601String(),
      'nama': nama,
      'luas_hektar': luasHektar,
      'lokasi': lokasi,
      'disewakan': disewakan,
      'penyewa': penyewa,
      'tarikh_mula_sewa': tarikhMulaSewa?.toIso8601String(),
      'tarikh_tamat_sewa': tarikhTamatSewa?.toIso8601String(),
      'harga_sewa': hargaSewa,
      'user_id': userId,
      'lat': lat,
      'lng': lng,
      'crop_type': cropType,
      'status': status,
      'assigned_staff_name': assignedStaffName,
      'assigned_staff_avatar_url': assignedStaffAvatarUrl,
    };
  }

  factory Sawah.fromMap(Map<String, dynamic> map) {
    return Sawah(
      id: map['id'],
      createdAt: DateTime.parse(map['created_at']),
      nama: map['nama'],
      luasHektar: map['luas_hektar'].toDouble(),
      lokasi: map['lokasi'],
      disewakan: map['disewakan'] ?? false,
      penyewa: map['penyewa'],
      tarikhMulaSewa: map['tarikh_mula_sewa'] != null
          ? DateTime.parse(map['tarikh_mula_sewa'])
          : null,
      tarikhTamatSewa: map['tarikh_tamat_sewa'] != null
          ? DateTime.parse(map['tarikh_tamat_sewa'])
          : null,
      hargaSewa: map['harga_sewa']?.toDouble(),
      userId: map['user_id'],
      lat: (map['lat'] ?? map['latitude'])?.toDouble(),
      lng: (map['lng'] ?? map['longitude'])?.toDouble(),
      cropType: map['crop_type'] ?? map['crop'],
      status: map['status'],
      assignedStaffName: map['assigned_staff_name'] ?? map['staff_name'],
      assignedStaffAvatarUrl: map['assigned_staff_avatar_url'] ?? map['staff_avatar_url'],
    );
  }
}
