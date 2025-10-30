import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:math';
import '../../../../../core/models/simplified_sawah_model.dart';
import '../../../../../data/repositories/simplified_sawah_repository.dart';

class AddFieldScreen extends StatefulWidget {
  const AddFieldScreen({super.key});

  static const routeName = '/add-field';

  @override
  State<AddFieldScreen> createState() => _AddFieldScreenState();
}

class _AddFieldScreenState extends State<AddFieldScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _sizeController = TextEditingController();

  bool _loadingSawah = false;

  String? _selectedStatus = 'Active'; // Match database constraint values
  final List<String> _statusOptions = ['Active', 'Complete', 'Overdue'];
  String? _selectedUnit = 'Hectare';
  final List<String> _unitOptions = ['Hectare', 'Acre', 'Ekar'];

  // Map related variables
  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  final Set<Marker> _markers = {};
  final Set<Polygon> _polygons = {};
  final List<LatLng> _polygonPoints = [];
  bool _showMap = true;
  bool _isDrawingPolygon = false;
  bool _showFullscreenMap = false;

  // Auto-naming variables
  List<String> _suggestedNames = [];
  bool _showNameSuggestions = false;

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _sizeController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  void _onMapTap(LatLng location) {
    setState(() {
      _selectedLocation = location;
      _markers.clear();
      _markers.add(
        Marker(
          markerId: MarkerId('selected_location'),
          position: location,
          infoWindow: InfoWindow(
            title: 'Lokasi Sawah',
            snippet: '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}',
          ),
        ),
      );

      // Update location text field
      _locationController.text = '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
    });

    // Generate suggested names when location is selected
    _generateSuggestedNames();
  }

  
  void _getCurrentLocation() async {
    // Placeholder for getting current location
    // In real implementation, you would use geolocator package
    final defaultLocation = LatLng(3.1390, 101.6869); // Kuala Lumpur coordinates
    _onMapTap(defaultLocation);

    if (_mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: defaultLocation,
            zoom: 15,
          ),
        ),
      );
    }
  }

  void _togglePolygonDrawing() {
    setState(() {
      _isDrawingPolygon = !_isDrawingPolygon;
      if (!_isDrawingPolygon) {
        _polygonPoints.clear();
        _polygons.clear();
      }
    });
  }

  void _onMapTapForPolygon(LatLng location) {
    if (!_isDrawingPolygon) {
      _onMapTap(location);
      return;
    }

    setState(() {
      _polygonPoints.add(location);

      // Add vertex marker
      _markers.add(
        Marker(
          markerId: MarkerId('vertex_${_polygonPoints.length}'),
          position: location,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          consumeTapEvents: true,
          onTap: () {
            if (_polygonPoints.length > 2) {
              _completePolygon();
            }
          },
        ),
      );

      // Draw polygon if we have at least 3 points
      if (_polygonPoints.length >= 3) {
        _polygons.clear();
        _polygons.add(
          Polygon(
            polygonId: const PolygonId('field_boundary'),
            points: List.from(_polygonPoints),
            fillColor: Colors.green.withValues(alpha: 0.3),
            strokeColor: Colors.green,
            strokeWidth: 2,
            geodesic: true,
          ),
        );

        // Auto-update area field in real-time
        final currentArea = _calculatePolygonArea();
        _sizeController.text = currentArea.toStringAsFixed(2);
      }
    });
  }

  void _completePolygon() {
    if (_polygonPoints.length < 3) return;

    final calculatedArea = _calculatePolygonArea();

    setState(() {
      _isDrawingPolygon = false;

      // Calculate center point
      double sumLat = 0;
      double sumLng = 0;
      for (final point in _polygonPoints) {
        sumLat += point.latitude;
        sumLng += point.longitude;
      }
      final center = LatLng(sumLat / _polygonPoints.length, sumLng / _polygonPoints.length);

      _selectedLocation = center;
      _locationController.text = '${center.latitude.toStringAsFixed(6)}, ${center.longitude.toStringAsFixed(6)}';

      // Auto-fill area field with calculated polygon area
      _sizeController.text = calculatedArea.toStringAsFixed(2);

      // Generate suggested names when polygon is completed
      _generateSuggestedNames();

      // Add center marker
      _markers.add(
        Marker(
          markerId: const MarkerId('center_location'),
          position: center,
          infoWindow: const InfoWindow(title: 'Pusat Sawah'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Poligon sawah berjaya dilukis! Luas: ${calculatedArea.toStringAsFixed(2)} hektar'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _clearPolygon() {
    setState(() {
      _polygonPoints.clear();
      _polygons.clear();
      _markers.removeWhere((marker) => marker.markerId.value.startsWith('vertex_'));
      _markers.removeWhere((marker) => marker.markerId.value == 'center_location');
      _isDrawingPolygon = false;

      // Clear the area field when polygon is deleted
      _sizeController.text = '';
    });
  }

  void _openFullscreenMap() {
    setState(() {
      _showFullscreenMap = true;
    });
  }

  void _closeFullscreenMap() {
    setState(() {
      _showFullscreenMap = false;
    });
  }

  double _calculatePolygonArea() {
    if (_polygonPoints.length < 3) return 0.0;

    double area = 0.0;
    for (int i = 0; i < _polygonPoints.length; i++) {
      final j = (i + 1) % _polygonPoints.length;
      area += _polygonPoints[i].latitude * _polygonPoints[j].longitude;
      area -= _polygonPoints[j].latitude * _polygonPoints[i].longitude;
    }
    area = area.abs() / 2.0;

    // More accurate conversion from degrees to hectares
    // 1 degree latitude ≈ 111.32 km (varies slightly)
    // 1 degree longitude ≈ 111.32 km * cos(latitude) at the equator
    final centerLat = _polygonPoints.map((p) => p.latitude).reduce((a, b) => a + b) / _polygonPoints.length;
    final kmPerDegreeLng = 111.32 * cos(centerLat * pi / 180);
    final kmPerDegreeLat = 111.32;

    // Convert from square degrees to square meters, then to hectares
    final areaSquareKm = area * kmPerDegreeLat * kmPerDegreeLng;
    final areaHectares = areaSquareKm * 100; // 1 km² = 100 hectares

    return areaHectares;
  }

  void _generateSuggestedNames() {
    final suggestions = <String>[];

    // Generate names based on different criteria
    suggestions.addAll(_generateLocationBasedNames());
    suggestions.addAll(_generateSequentialNames());
    suggestions.addAll(_generateAreaBasedNames());

    setState(() {
      _suggestedNames = suggestions.take(6).toList(); // Take top 6 suggestions
      _showNameSuggestions = _suggestedNames.isNotEmpty;
    });
  }

  List<String> _generateLocationBasedNames() {
    final names = <String>[];
    final locationText = _locationController.text.trim();

    if (locationText.isNotEmpty) {
      // Extract place names from coordinates or location text
      if (locationText.contains(',')) {
        // Coordinates format: lat,lng
        final coords = locationText.split(',');
        if (coords.length == 2) {
          final lat = double.tryParse(coords[0].trim());
          final lng = double.tryParse(coords[1].trim());

          if (lat != null && lng != null) {
            // Generate names based on coordinates
            names.add('Sawah K${lat.toStringAsFixed(2).replaceAll('.', '')}');
            names.add('Sawah L${lng.toStringAsFixed(2).replaceAll('.', '')}');
          }
        }
      } else {
        // Location name format
        final words = locationText.split(' ').where((w) => w.isNotEmpty).take(2);
        if (words.isNotEmpty) {
          final locationName = words.map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');
          names.add('Sawah $locationName');
          names.add('Kawasan $locationName');
        }
      }
    }

    return names;
  }

  List<String> _generateSequentialNames() {
    final names = <String>[];
    final now = DateTime.now();

    // Generate sequential names based on date and time
    names.add('Sawah ${now.day}${now.month}${now.year}');
    names.add('Lot ${now.hour}${now.minute}');
    names.add('Petak ${now.millisecondsSinceEpoch.toString().substring(7)}');

    return names;
  }

  List<String> _generateAreaBasedNames() {
    final names = <String>[];
    final area = double.tryParse(_sizeController.text) ?? 0.0;

    if (area > 0) {
      if (area < 1) {
        names.add('Sawah Kecil ${(area * 10000).toStringAsFixed(0)}m²');
      } else if (area < 5) {
        names.add('Sawah ${area.toStringAsFixed(1)} Ha');
      } else {
        names.add('Sawah Besar ${area.toStringAsFixed(1)} Ha');
      }
    }

    return names;
  }

  void _selectSuggestedName(String name) {
    setState(() {
      _nameController.text = name;
      _showNameSuggestions = false;
    });
  }

  void _clearSuggestions() {
    setState(() {
      _showNameSuggestions = false;
      _suggestedNames.clear();
    });
  }


  Future<void> _saveField() async {
    if (_formKey.currentState!.validate()) {
      try {
        setState(() => _loadingSawah = true);

        // Parse size
        final size = double.tryParse(_sizeController.text) ?? 0.0;

        // Calculate area from polygon if available
        final polygonArea = _calculatePolygonArea();
        final finalArea = polygonArea > 0 ? polygonArea : size;

        // Create polygon JSON for storage (proper format)
        String polygonJson = '';
        if (_polygonPoints.length >= 3) {
          // Create proper JSON array format: [[lat,lng],[lat,lng],...]
          final polygonArray = _polygonPoints.map((point) =>
            [point.latitude, point.longitude]
          ).toList();
          polygonArray.add([_polygonPoints.first.latitude, _polygonPoints.first.longitude]); // Close the polygon
          polygonJson = polygonArray.toString();
        }

        // Create geometry polygon for location (PostGIS POLYGON format)
        String locationGeometry = '';
        if (_polygonPoints.length >= 3) {
          // Use user-drawn polygon as location geometry
          final polygonCoords = _polygonPoints.map((point) =>
            '${point.longitude} ${point.latitude}'
          ).toList();
          // Close the polygon by adding the first point again
          polygonCoords.add('${_polygonPoints.first.longitude} ${_polygonPoints.first.latitude}');

          locationGeometry = 'SRID=4326;POLYGON((${polygonCoords.join(', ')}))';
        } else if (_selectedLocation != null) {
          // Create a small polygon around the selected point
          // Using approximately 100m buffer around the point
          final lat = _selectedLocation!.latitude;
          final lng = _selectedLocation!.longitude;
          final buffer = 0.0005; // ~50m buffer

          // Format coordinates properly with spacing between lng and lat
          final polygonCoords = [
            '${lng - buffer} ${lat - buffer}',  // Bottom left
            '${lng + buffer} ${lat - buffer}',  // Bottom right
            '${lng + buffer} ${lat + buffer}',  // Top right
            '${lng - buffer} ${lat + buffer}',  // Top left
            '${lng - buffer} ${lat - buffer}',  // Close polygon
          ];

          // PostGIS POLYGON format: 'SRID=4326;POLYGON((lng1 lat1, lng2 lat2, ...))'
          locationGeometry = 'SRID=4326;POLYGON((${polygonCoords.join(', ')}))';
        } else {
          // Default to Kuala Lumpur with small polygon (proper format)
          locationGeometry = 'SRID=4326;POLYGON((101.6864 3.1385, 101.6874 3.1385, 101.6874 3.1395, 101.6864 3.1395, 101.6864 3.1385))';
        }

        // Create new SimplifiedSawah with geometry location
        final newSawah = SimplifiedSawah(
          id: '', // Will be generated by Supabase
          name: _nameController.text.trim(),
          createdAt: DateTime.now(),
          areaHectares: finalArea,
          latitude: _selectedLocation?.latitude ?? 0.0,
          longitude: _selectedLocation?.longitude ?? 0.0,
          locationJson: polygonJson.isNotEmpty ? polygonJson : _locationController.text.trim(),
          lifecycleStatus: 'Active', // New sawah are always Active
          // Add geometry location
          location: locationGeometry,
        );

        // Save to database
        await SimplifiedSawahRepository.create(newSawah);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sawah berjaya ditambah!')),
        );

        Navigator.of(context).pop();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menambah sawah: $e')),
        );
      } finally {
        if (mounted) setState(() => _loadingSawah = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showFullscreenMap) {
      return _buildFullscreenMap();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Tambah Sawah Baru',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNameFieldWithSuggestions(),
              const SizedBox(height: 16),
              _buildTextField(
                label: 'Lokasi',
                controller: _locationController,
                hint: 'Masukkan alamat atau koordinat GPS',
              ),
              const SizedBox(height: 16),
              _buildMapSection(),
              const SizedBox(height: 16),
              _buildSizeAndUnit(),
              const SizedBox(height: 16),
              _buildStatusDropdown(),
              const SizedBox(height: 16),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildActionButtons(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF00BF6D)),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Sila masukkan $label';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextFieldWithPolygonIndicator({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    final isFromPolygon = _polygonPoints.length >= 3 && !_isDrawingPolygon;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionTitle(label),
            if (isFromPolygon) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_graph,
                      size: 12,
                      color: Colors.green[700],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Auto',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.green[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: isFromPolygon ? Colors.green[50] : Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isFromPolygon ? Colors.green[300]! : Colors.grey[200]!,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isFromPolygon ? Colors.green : const Color(0xFF00BF6D),
              ),
            ),
            suffixIcon: isFromPolygon
                ? Tooltip(
                    message: 'Dikira dari poligon sawah',
                    child: Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Colors.green[600],
                    ),
                  )
                : null,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Sila masukkan $label';
            }
            return null;
          },
          readOnly: isFromPolygon, // Make field read-only if auto-calculated
        ),
        if (isFromPolygon) ...[
          const SizedBox(height: 4),
          Text(
            'Luas dikira dari poligon yang dilukis',
            style: TextStyle(
              fontSize: 11,
              color: Colors.green[600],
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNameFieldWithSuggestions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionTitle('Nama Sawah'),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Nama akan auto-generate berdasarkan lokasi dan saiz',
              child: Icon(
                Icons.lightbulb_outline,
                size: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _nameController,
          decoration: InputDecoration(
            hintText: 'Contoh: Sawah Padi Bukit Jalil',
            filled: true,
            fillColor: _showNameSuggestions ? Colors.blue[50] : Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: _showNameSuggestions ? Colors.blue[300]! : Colors.grey[200]!,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: _showNameSuggestions ? Colors.blue : const Color(0xFF00BF6D),
              ),
            ),
            prefixIcon: Icon(
              Icons.agriculture,
              color: _showNameSuggestions ? Colors.blue[600] : Colors.grey[600],
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_nameController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      _nameController.clear();
                      _clearSuggestions();
                    },
                  ),
                if (_suggestedNames.isNotEmpty)
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.auto_awesome,
                      color: Colors.blue[600],
                    ),
                    tooltip: 'Saranan nama auto',
                    onSelected: _selectSuggestedName,
                    itemBuilder: (context) => _suggestedNames.map((name) {
                      return PopupMenuItem<String>(
                        value: name,
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              size: 16,
                              color: Colors.blue[600],
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(name)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Sila masukkan nama sawah';
            }
            return null;
          },
          onChanged: (value) {
            // Clear suggestions when user types manually
            if (_showNameSuggestions) {
              _clearSuggestions();
            }
          },
        ),
        if (_showNameSuggestions) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue[200]!),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: Colors.blue[600],
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'SarananNama Auto:',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _clearSuggestions,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Tutup',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: _suggestedNames.take(4).map((name) {
                    return ActionChip(
                      label: Text(
                        name,
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _selectSuggestedName(name),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: Colors.blue[300]!),
                      pressElevation: 2,
                    );
                  }).toList(),
                ),
                if (_suggestedNames.length > 4)
                  TextButton(
                    onPressed: () {
                      // Show more suggestions in a dialog
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Semua Saranan Nama'),
                          content: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _suggestedNames.map((name) {
                              return ActionChip(
                                label: Text(name),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  _selectSuggestedName(name);
                                },
                                backgroundColor: Colors.blue[50],
                                side: BorderSide(color: Colors.blue[300]!),
                              );
                            }).toList(),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Tutup'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: const Text(
                      'Lihat semua...',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMapSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _buildSectionTitle('Peta Lokasi'),
            const Spacer(),
            if (_showMap)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      'Tekan peta untuk lukis',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_showMap) ...[
          GestureDetector(
            onTap: _openFullscreenMap,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    GoogleMap(
                      onMapCreated: _onMapCreated,
                      // Remove onTap functionality - make it preview only
                      initialCameraPosition: CameraPosition(
                        target: _selectedLocation ?? const LatLng(3.1390, 101.6869), // Kuala Lumpur
                        zoom: 13,
                      ),
                      markers: _markers,
                      polygons: _polygons,
                      mapType: MapType.hybrid,
                      myLocationButtonEnabled: false, // Disable controls for preview
                      myLocationEnabled: true,
                      zoomControlsEnabled: false,
                      compassEnabled: false,
                      // Disable all gestures for preview
                      scrollGesturesEnabled: false,
                      zoomGesturesEnabled: false,
                      tiltGesturesEnabled: false,
                      rotateGesturesEnabled: false,
                    ),
                    // Overlay to show it's clickable
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.touch_app,
                              color: Colors.white,
                              size: 48,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tekan untuk buka peta penuh',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                shadows: [
                                  Shadow(
                                    color: Colors.black54,
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'Lukis kawasan sawah di sini',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                shadows: [
                                  Shadow(
                                    color: Colors.black54,
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _getCurrentLocation,
                  icon: const Icon(Icons.my_location, size: 18),
                  label: const Text('Lokasi Semasa'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              if (_isDrawingPolygon) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _polygonPoints.length >= 3 ? _completePolygon : null,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Siap'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _clearPolygon,
                    icon: const Icon(Icons.clear, size: 18),
                    label: const Text('Hapus'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ] else if (_selectedLocation != null) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.green[600],
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Lokasi dipilih',
                            style: TextStyle(
                              color: Colors.green[700],
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_isDrawingPolygon) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.edit,
                        size: 16,
                        color: Colors.orange[600],
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Mode Lukis Poligon',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.orange,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_polygonPoints.length} titik',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.orange[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Klik pada peta untuk menambah titik. Klik pada marker biru untuk siapkan.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange,
                    ),
                  ),
                  if (_polygonPoints.length >= 3) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Anggaran luas: ${_calculatePolygonArea().toStringAsFixed(2)} hektar',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ] else if (_selectedLocation != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Koordinat: ${_selectedLocation!.latitude.toStringAsFixed(6)}, ${_selectedLocation!.longitude.toStringAsFixed(6)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_polygonPoints.length >= 3 && !_isDrawingPolygon) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.area_chart,
                    size: 16,
                    color: Colors.green[600],
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Luas Poligon:',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${_calculatePolygonArea().toStringAsFixed(2)} hektar',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _clearPolygon,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Hapus',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ] else ...[
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 40,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tekan "Pilih Lokasi" untuk buka peta',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Klik untuk pilih lokasi atau guna "Lukis Poligon" untuk bentuk sawah',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSizeAndUnit() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildTextFieldWithPolygonIndicator(
            label: 'Luas',
            controller: _sizeController,
            hint: 'Contoh: 1.5',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Unit'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedUnit,
                items: _unitOptions
                    .map((label) => DropdownMenuItem(
                          value: label,
                          child: Text(label),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedUnit = value;
                  });
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[50],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey[200]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF00BF6D)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Status Sawah'),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedStatus,
          items: _statusOptions
              .map((status) => DropdownMenuItem(
                    value: status,
                    child: Text(status),
                  ))
              .toList(),
          onChanged: (value) {
            setState(() {
              _selectedStatus = value;
            });
          },
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey[50],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF00BF6D)),
            ),
          ),
        ),
      ],
    );
  }

  
  Widget _buildActionButtons() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12).copyWith(bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: BorderSide(color: Colors.grey[300]!),
                foregroundColor: Colors.grey[700],
              ),
              child: const Text('Batal'),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _loadingSawah ? null : _saveField,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00BF6D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _loadingSawah
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullscreenMap() {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Peta Sawah Penuh'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _closeFullscreenMap,
        ),
        actions: [
          if (_isDrawingPolygon)
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _polygonPoints.length >= 3 ? _completePolygon : null,
              tooltip: 'Selesai Lukis',
            ),
          if (_isDrawingPolygon)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _clearPolygon,
              tooltip: 'Hapus Poligon',
            ),
          IconButton(
            icon: Icon(_isDrawingPolygon ? Icons.pan_tool : Icons.edit),
            onPressed: _togglePolygonDrawing,
            tooltip: _isDrawingPolygon ? 'Mode Papar' : 'Mode Lukis',
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: (controller) => _mapController = controller,
            onTap: _onMapTapForPolygon,
            initialCameraPosition: CameraPosition(
              target: _selectedLocation ?? const LatLng(3.1390, 101.6869),
              zoom: 15,
            ),
            markers: _markers,
            polygons: _polygons,
            mapType: MapType.hybrid,
            myLocationButtonEnabled: true,
            myLocationEnabled: true,
            zoomControlsEnabled: true,
            compassEnabled: true,
          ),
          // Drawing instructions overlay
          if (_isDrawingPolygon)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.edit, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Mode Lukis Poligon',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${_polygonPoints.length} titik',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Klik pada peta untuk menambah titik. Klik pada marker biru untuk siapkan poligon.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    if (_polygonPoints.length >= 3)
                      const SizedBox(height: 8),
                    if (_polygonPoints.length >= 3)
                      Text(
                        'Anggaran luas: ${_calculatePolygonArea().toStringAsFixed(2)} hektar',
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          // Polygon area display
          if (!_isDrawingPolygon && _polygonPoints.length >= 3)
            Positioned(
              bottom: 100,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.area_chart, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Luas Poligon: ${_calculatePolygonArea().toStringAsFixed(2)} hektar',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}