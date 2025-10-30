import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:flutter/material.dart';

/// Location Service for GPS functionality
class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Check location permissions
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Request location permissions
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Get current location
  Future<gmap.LatLng?> getCurrentLocation({bool showSettingsDialog = true}) async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (showSettingsDialog) {
          // You might want to show a dialog here to ask user to enable location
          debugPrint('Location services are disabled.');
        }
        return null;
      }

      // Check permissions
      LocationPermission permission = await checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('Location permissions are denied');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('Location permissions are permanently denied');
        return null;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      return gmap.LatLng(position.latitude, position.longitude);
    } catch (e) {
      debugPrint('Error getting location: $e');
      return null;
    }
  }

  /// Get current location with detailed error handling
  Future<LocationResult> getCurrentLocationWithDetails() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        return LocationResult(
          success: false,
          error: LocationError.servicesDisabled,
          message: 'Location services are disabled. Please enable them in settings.',
        );
      }

      // Check permissions
      LocationPermission permission = await checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await requestPermission();
        if (permission == LocationPermission.denied) {
          return LocationResult(
            success: false,
            error: LocationError.permissionDenied,
            message: 'Location permissions are denied.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return LocationResult(
          success: false,
          error: LocationError.permissionPermanentlyDenied,
          message: 'Location permissions are permanently denied. Please enable them in settings.',
        );
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      return LocationResult(
        success: true,
        position: gmap.LatLng(position.latitude, position.longitude),
        accuracy: position.accuracy,
      );
    } catch (e) {
      return LocationResult(
        success: false,
        error: LocationError.unknown,
        message: 'Failed to get location: $e',
      );
    }
  }

  /// Open app settings
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }

  /// Open location settings
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }
}

/// Location result class
class LocationResult {
  final bool success;
  final gmap.LatLng? position;
  final double? accuracy;
  final LocationError? error;
  final String? message;

  LocationResult({
    required this.success,
    this.position,
    this.accuracy,
    this.error,
    this.message,
  });
}

/// Location error types
enum LocationError {
  servicesDisabled,
  permissionDenied,
  permissionPermanentlyDenied,
  timeout,
  unknown,
}