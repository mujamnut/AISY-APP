import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class LocationCodeService {
  static const Map<String, String> _locationCodes = {
    // Kedah
    'Alor Setar': 'AS',
    'Sungai Petani': 'SP',
    'Kulim': 'KLM', // Different from Kuala Lumpur 'KL'
    'Baling': 'BG',
    'Yan': 'YN',
    'Sik': 'SK',
    'Kubang Pasu': 'KP',
    'Kota Setar': 'KS',
    'Pokok Sena': 'PS',
    'Padang Terap': 'PT',
    'Langkawi': 'LK',
    'Bukit Kayu Hitam': 'BKH',
    'Bukit Merah': 'BM',
    'Tanjung Karang': 'TK',
    'Kampung Bujang': 'KB',

    // Perlis
    'Kangar': 'KG',
    'Arau': 'AR',
    'Padang Besar': 'PB',
    'Kuala Perlis': 'KPRL',

    // Pulau Pinang
    'George Town': 'GT',
    'Butterworth': 'BW',
    'Bukit Mertajam': 'BMJ',
    'Nibong Tebal': 'NT',
    'Seberang Jaya': 'SJ',
    'Batu Maung': 'BMG',
    'Tanjung Bungah': 'TB',
    'Bayan Lepas': 'BL',
    'Balik Pulau': 'BP',

    // Perak
    'Ipoh': 'IP',
    'Taiping': 'TP',
    'Teluk Intan': 'TI',
 'Kampar': 'KPR',
    'Batu Gajah': 'BGJ',
    'Lumut': 'LMT',
    'Sitiawan': 'STW',
    'Parit Buntar': 'PBT',
    // Removed duplicate - Taiping already defined above as 'TP'
    'Kuala Kangsar': 'KKS',
    'Slim River': 'SR',
    'Tapah': 'TPH',
    'Bidor': 'BDR',
    'Proton City': 'PC',

    // Selangor
    'Shah Alam': 'SA',
    'Petaling Jaya': 'PJ',
    'Subang Jaya': 'SJY',
    'Klang': 'KLG',
    'Kajang': 'KJG',
    'Bangi': 'BGH',
    'Rawang': 'RWG',
    'Semenyih': 'SMY',
    'Seremban': 'SBG', // Actually Negeri Sembilan but included
    'Port Dickson': 'PD',
    'Sepang': 'SPG',
    'Cyberjaya': 'CYB',
    'Putrajaya': 'PTJ',
    'Hulu Langat': 'HLT',
    'Sabak Bernam': 'SBB',
    'Kuala Selangor': 'KLS',
    'Hulu Selangor': 'HLS',

    // Negeri Sembilan
    // Removed duplicate - Seremban already defined above as 'SBG'
    // Removed duplicate - Port Dickson already defined above as 'PD'
    'Nilai': 'NL',
    'Rembau': 'RMB',
    'Kuala Pilah': 'KLP',
    'Tampin': 'TPN',
    'Jempol': 'JPL',

    // Melaka
    'Melaka': 'MLK',
    'Alor Gajah': 'AGJ',
    'Jasin': 'JSN',
    'Bandar Melaka': 'BML',
    'Ayer Keroh': 'AKH',

    // Johor
    'Johor Bahru': 'JB',
    'Batu Pahat': 'BP',
    'Kluang': 'KLG2', // Different from Klang 'KLG'
    'Muar': 'MU',
    'Segamat': 'SGT',
    'Kota Tinggi': 'KT',
    'Pontian': 'PTN',
    'Mersing': 'MSG',
    'Kulai': 'KLI',
    'Skudai': 'SKD',
    'Senai': 'SNI',
    'Pasir Gudang': 'PGD',
    'Tangkak': 'TGK',
    'Iskandar Puteri': 'IPU',

    // Pahang
    'Kuantan': 'KTN',
    'Temerloh': 'TMH',
    'Bentong': 'BTG',
    'Raub': 'RB',
    'Jerantut': 'JRT',
    'Pekan': 'PKN',
    'Maran': 'MRN',
    'Lipis': 'LPS',
    'Cameron Highlands': 'CH',
    'Bera': 'BERA',
    'Rompin': 'RPN',

    // Terengganu
    'Kuala Terengganu': 'KTG',
    'Kemaman': 'KMN',
    'Dungun': 'DGN',
    'Kuala Besut': 'KLB',
    'Marang': 'MRG',
    'Hulu Terengganu': 'HTG',
    'Besut': 'BST',
    'Setiu': 'STU',

    // Kelantan
    'Kota Bharu': 'KBH',
    'Pasir Mas': 'PMAS',
    'Tanah Merah': 'TMH2', // Different from Temerloh 'TMH'
    'Tumpat': 'TPT',
    'Kuala Krai': 'KKRI',
    'Machang': 'MCH',
    'Gua Musang': 'GMS',
    'Bachok': 'BCK',
    'Jeli': 'JLI',
    'Pasir Puteh': 'PPT',

    // Sabah
    'Kota Kinabalu': 'KK',
    'Sandakan': 'SDK',
    'Tawau': 'TWU',
    'Lahad Datu': 'LD',
    'Keningau': 'KNG',
    'Kota Belud': 'KBD',
    'Kota Kinabatangan': 'KKTN',
    'Papar': 'PPR',
    'Beaufort': 'BFR',
    'Kunak': 'KNK',
    'Semporna': 'SPN',
    'Kudat': 'KDT',
    'Ranau': 'RNU',
    'Tenom': 'TNM',
    'Pitas': 'PTS',

    // Sarawak
    'Kuching': 'KCG',
    'Miri': 'MRI',
    'Sibu': 'SB',
    'Bintulu': 'BTU',
    'Sri Aman': 'SRA',
    'Kapit': 'KPT',
    'Sarikei': 'SRK',
    'Limbang': 'LBG',
    'Mukah': 'MKH',
    'Betong': 'BTG',
    'Marudi': 'MRD',
    'Kota Samarahan': 'KSM',
    'Serian': 'SRN',
    'Lundu': 'LDU',

    // WP Kuala Lumpur
    'Kuala Lumpur': 'KL',
    'Bandar Tun Razak': 'BTR',
    'Batu': 'BTU2', // Different from Bintulu 'BTU'
    'Cheras': 'CRS',
    'Kepong': 'KPG',
    'Lembah Pantai': 'LP',
    'Seputeh': 'SPH',
    'Titiwangsa': 'TWG',
    'Wangsa Maju': 'WMJ',
    'Setiawangsa': 'STW2', // Different from Sitiawan 'STW'
    'Bukit Bintang': 'BB',
    'Bandar Tasik Selatan': 'BTS',

    // WP Labuan
    'Labuan': 'LB',
    'Victoria': 'VTR',

    // WP Putrajaya
    // Removed duplicate - Putrajaya already defined above as 'PTJ'
    'Precinct 1': 'P1',
    'Precinct 2': 'P2',
    'Precinct 3': 'P3',
    'Precinct 4': 'P4',
    'Precinct 5': 'P5',
    'Precinct 6': 'P6',
    'Precinct 7': 'P7',
    'Precinct 8': 'P8',
    'Precinct 9': 'P9',
    'Precinct 10': 'P10',
    'Precinct 11': 'P11',
    'Precinct 12': 'P12',
    'Precinct 13': 'P13',
    'Precinct 14': 'P14',
    'Precinct 15': 'P15',
    'Precinct 16': 'P16',
    'Precinct 17': 'P17',
    'Precinct 18': 'P18',
    'Precinct 19': 'P19',
    'Precinct 20': 'P20',
  };

  /// Dapatkan kod lokasi berdasarkan coordinates
  static Future<String> getLocationCode(LatLng position) async {
    try {
      // Guna Nominatim API untuk reverse geocode
      final String url = 'https://nominatim.openstreetmap.org/reverse?format=json&lat=${position.latitude}&lon=${position.longitude}&zoom=13&addressdetails=1';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent': 'SawahApp/1.0',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final address = data['address'] as Map<String, dynamic>? ?? {};

        // Cuba dapatkan bandar/district
        String? locationName;

        // Priority: city > town > village > district > state
        locationName = address['city'] as String? ??
                     address['town'] as String? ??
                     address['village'] as String? ??
                     address['suburb'] as String? ??
                     address['county'] as String? ??
                     address['district'] as String? ??
                     address['state'] as String?;

        if (locationName != null) {
          return _getLocationCodeFromName(locationName);
        }
      }
    } catch (e) {
      print('Error getting location code: $e');
    }

    // Fallback: beri kod default
    return 'LOC';
  }

  /// Dapatkan kod dari nama lokasi
  static String _getLocationCodeFromName(String locationName) {
    // Bersihkan nama location
    String cleanName = locationName.trim();

    // Cari dalam dictionary
    for (final entry in _locationCodes.entries) {
      if (cleanName.toLowerCase().contains(entry.key.toLowerCase()) ||
          entry.key.toLowerCase().contains(cleanName.toLowerCase())) {
        return entry.value;
      }
    }

    // Generate kod dari huruf pertama jika tidak jumpa
    if (cleanName.isNotEmpty) {
      final words = cleanName.split(' ');
      if (words.length >= 2) {
        // Ambil huruf pertama setiap perkataan
        return words.map((word) => word.isNotEmpty ? word[0].toUpperCase() : '').take(2).join('');
      } else {
        // Ambil 2 huruf pertama
        return cleanName.length >= 2
            ? cleanName.substring(0, 2).toUpperCase()
            : cleanName.toUpperCase();
      }
    }

    return 'LOC'; // Default fallback
  }

  /// Dapatkan nama location yang mesra pengguna
  static String getDisplayName(String locationCode) {
    for (final entry in _locationCodes.entries) {
      if (entry.value == locationCode) {
        return entry.key;
      }
    }
    return locationCode; // Return code if not found
  }

  /// Generate nama sawah auto berdasarkan lokasi dan nombor urut
  static Future<String> generateSawahName({
    required LatLng position,
    required int sequenceNumber,
    int? season,
  }) async {
    final locationCode = await getLocationCode(position);
    final seasonNumber = season ?? 1;

    // Format: [Kod Lokasi]-[NoUrut]-[Musim]
    // Contoh: BM-01-M1, TK-02-M2
    return '$locationCode-${sequenceNumber.toString().padLeft(2, '0')}-M$seasonNumber';
  }

  /// Dapatkan senarai semua kod lokasi yang tersedia
  static Map<String, String> getAllLocationCodes() {
    return Map.from(_locationCodes);
  }

  /// Cari lokasi berdasarkan kod
  static String? findLocationByCode(String code) {
    for (final entry in _locationCodes.entries) {
      if (entry.value == code.toUpperCase()) {
        return entry.key;
      }
    }
    return null;
  }
}