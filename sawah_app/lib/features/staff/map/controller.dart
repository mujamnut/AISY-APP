import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../../models/sawah.dart';
import '../../../core/models/simplified_sawah_model.dart';
import '../../../data/repositories/simplified_sawah_repository.dart';

class StaffMapController extends ChangeNotifier {
  final MapController mapController = MapController();
  LatLng _center = const LatLng(3.1390, 101.6869); // KL
  double _zoom = 13.0;
  bool _locating = false;
  List<SimplifiedSawah> _lands = [];
  bool _isLoadingLands = true;
  String _selectedFilter = 'All'; // All, Leased, Available

  // Getters
  LatLng get center => _center;
  double get zoom => _zoom;
  bool get locating => _locating;
  List<SimplifiedSawah> get lands => _lands;
  bool get isLoadingLands => _isLoadingLands;
  String get selectedFilter => _selectedFilter;

  List<SimplifiedSawah> get filteredLands {
    switch (_selectedFilter) {
      case 'Leased':
        return _lands.where((land) => land.disewakan).toList();
      case 'Available':
        return _lands.where((land) => !land.disewakan).toList();
      default:
        return _lands;
    }
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }

  // Load lands from database
  Future<void> loadLands() async {
    try {
      _isLoadingLands = true;
      notifyListeners();

      final lands = await SimplifiedSawahRepository.getAll();
      _lands = lands;

      // Center map to show all lands if available
      if (lands.isNotEmpty) {
        centerMapToLands();
      }
    } catch (e) {
      print('Error loading lands: $e');
    } finally {
      _isLoadingLands = false;
      notifyListeners();
    }
  }

  // Center map to show all lands
  void centerMapToLands() {
    if (_lands.isEmpty) return;

    // Calculate bounds of all lands
    double minLat = double.infinity;
    double maxLat = -double.infinity;
    double minLng = double.infinity;
    double maxLng = -double.infinity;

    for (final land in _lands) {
      final coords = extractCoordinatesFromLand(land);
      if (coords != null) {
        minLat = min(minLat, coords.latitude);
        maxLat = max(maxLat, coords.latitude);
        minLng = min(minLng, coords.longitude);
        maxLng = max(maxLng, coords.longitude);
      }
    }

    if (minLat != double.infinity) {
      final centerLat = (minLat + maxLat) / 2;
      final centerLng = (minLng + maxLng) / 2;
      _center = LatLng(centerLat, centerLng);
      _zoom = 12.0;
      mapController.move(_center, _zoom);
      notifyListeners();
    }
  }

  // Extract coordinates from land data
  // TODO: Update this when geometry data is available
  LatLng? extractCoordinatesFromLand(SimplifiedSawah land) {
    try {
      // Generate pseudo-coordinates based on land ID hash
      // In real implementation, this should extract from geometry column
      final hash = land.id.hashCode;
      final lat = 3.1390 + (hash % 100) * 0.001; // Small offset from KL center
      final lng = 101.6869 + (hash % 100) * 0.001;
      return LatLng(lat, lng);
    } catch (e) {
      print('Error extracting coordinates for land ${land.id}: $e');
      return null;
    }
  }

  // Update filter
  void updateFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  // Zoom in
  void zoomIn() {
    _zoom += 1;
    mapController.move(_center, _zoom);
    notifyListeners();
  }

  // Zoom out
  void zoomOut() {
    _zoom -= 1;
    mapController.move(_center, _zoom);
    notifyListeners();
  }

  // Go to current location
  Future<void> goToMyLocation() async {
    try {
      _locating = true;
      notifyListeners();

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.deniedForever ||
          perm == LocationPermission.denied) {
        _locating = false;
        notifyListeners();
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      _center = LatLng(pos.latitude, pos.longitude);
      _zoom = 16;
      mapController.move(_center, _zoom);
      notifyListeners();
    } catch (e) {
      print('Error getting location: $e');
    } finally {
      _locating = false;
      notifyListeners();
    }
  }

  // Build land polygons for map
  List<Polygon> buildLandPolygons() {
    final List<Polygon> polygons = [];

    for (final land in filteredLands) {
      final coords = extractCoordinatesFromLand(land);
      if (coords != null) {
        // Create a simple polygon around the land coordinates
        // TODO: Replace with actual geometry data from database
        final List<LatLng> points = [
          LatLng(coords.latitude - 0.0005, coords.longitude - 0.0005),
          LatLng(coords.latitude + 0.0005, coords.longitude - 0.0005),
          LatLng(coords.latitude + 0.0005, coords.longitude + 0.0005),
          LatLng(coords.latitude - 0.0005, coords.longitude + 0.0005),
        ];

        polygons.add(
          Polygon(
            points: points,
            color: land.disewakan
                ? Colors.red.withOpacity(0.3) // Leased - Red
                : Colors.green.withOpacity(0.3), // Available - Green
            borderColor: land.disewakan ? Colors.red : Colors.green,
            borderStrokeWidth: 2,
          ),
        );
      }
    }

    return polygons;
  }

  // Build land markers for map
  List<Marker> buildLandMarkers() {
    final List<Marker> markers = [];

    for (final land in filteredLands) {
      final coords = extractCoordinatesFromLand(land);
      if (coords != null) {
        markers.add(
          Marker(
            width: 40,
            height: 40,
            point: coords,
            child: GestureDetector(
              onTap: () => onLandMarkerTapped(land),
              child: Container(
                decoration: BoxDecoration(
                  color: land.disewakan ? Colors.red : Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  land.disewakan ? Icons.home : Icons.agriculture,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        );
      }
    }

    return markers;
  }

  // Callback for land marker tap
  void onLandMarkerTapped(SimplifiedSawah land) {
    // This will be handled by the UI layer
    // The controller just notifies that a marker was tapped
    notifyListeners();
  }
}
