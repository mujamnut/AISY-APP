import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import '../../../../models/sawah.dart';
import '../../../../core/models/simplified_sawah_model.dart';
import '../controller.dart';
import '../widgets/map_legend.dart';
import '../widgets/land_details_modal.dart';
import '../widgets/map_controls.dart';
import '../widgets/search_box.dart';

class StaffMapScreen extends StatefulWidget {
  const StaffMapScreen({super.key});

  @override
  State<StaffMapScreen> createState() => _StaffMapScreenState();
}

class _StaffMapScreenState extends State<StaffMapScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final StaffMapController _mapController;
  gmap.GoogleMapController? _gmController;
  String _searchQuery = '';

  gmap.LatLng _toG(LatLng p) => gmap.LatLng(p.latitude, p.longitude);

  @override
  void initState() {
    super.initState();
    _mapController = StaffMapController();
    _mapController.addListener(() {
      if (!mounted) return;
      setState(() {});
      if (_gmController != null) {
        _gmController!.animateCamera(
          gmap.CameraUpdate.newCameraPosition(
            gmap.CameraPosition(
              target: _toG(_mapController.center),
              zoom: _mapController.zoom,
            ),
          ),
        );
      }
    });
    _mapController.loadLands();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  List<SimplifiedSawah> get _searchResults {
    if (_searchQuery.trim().isEmpty) return const [];
    final q = _searchQuery.toLowerCase();
    // Search within the currently filtered lands list
    return _mapController.filteredLands.where((land) {
      return land.name.toLowerCase().contains(q) ||
          ((land.latitude?.toString() ?? '').contains(q) ||
           (land.longitude?.toString() ?? '').contains(q));
    }).toList();
  }

  void _goToLand(SimplifiedSawah land) {
    final coords = _mapController.extractCoordinatesFromLand(land);
    if (coords != null) {
      _gmController?.animateCamera(
        gmap.CameraUpdate.newLatLngZoom(_toG(coords), 17),
      );
    }
  }

  Set<gmap.Polygon> _buildGPolygons() {
    final Set<gmap.Polygon> polys = {};
    for (final land in _mapController.filteredLands) {
      final coords = _mapController.extractCoordinatesFromLand(land);
      if (coords == null) continue;
      final points = [
        LatLng(coords.latitude - 0.0005, coords.longitude - 0.0005),
        LatLng(coords.latitude + 0.0005, coords.longitude - 0.0005),
        LatLng(coords.latitude + 0.0005, coords.longitude + 0.0005),
        LatLng(coords.latitude - 0.0005, coords.longitude + 0.0005),
      ];
      polys.add(
        gmap.Polygon(
          polygonId: gmap.PolygonId('poly_${land.id}'),
          points: points.map(_toG).toList(),
          fillColor: (land.disewakan ? Colors.red : Colors.green).withOpacity(0.3),
          strokeColor: land.disewakan ? Colors.red : Colors.green,
          strokeWidth: 2,
        ),
      );
    }
    return polys;
  }

  Set<gmap.Marker> _buildGMarkers() {
    final Set<gmap.Marker> markers = {};
    for (final land in _mapController.filteredLands) {
      final coords = _mapController.extractCoordinatesFromLand(land);
      if (coords == null) continue;
      final hue = land.disewakan
          ? gmap.BitmapDescriptor.hueRed
          : gmap.BitmapDescriptor.hueGreen;
      markers.add(
        gmap.Marker(
          markerId: gmap.MarkerId('land_${land.id}'),
          position: _toG(coords),
          icon: gmap.BitmapDescriptor.defaultMarkerWithHue(hue),
          onTap: () => _showLandDetails(land),
        ),
      );
    }
    return markers;
  }

  void _showLandDetails(SimplifiedSawah land) {
    showModalBottomSheet(
      context: context,
      builder: (context) => LandDetailsModal(land: land),
    );
  }

  void _openLandsList() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final lands = _mapController.filteredLands;
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.6,
            child: Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Senarai Sawah',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    itemCount: lands.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final land = lands[index];
                      return ListTile(
                        title: Text(land.nama),
                        subtitle: Text(
                          land.lokasi ?? 'Unknown location',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Icon(
                          land.disewakan ? Icons.circle : Icons.circle_outlined,
                          size: 12,
                          color: land.disewakan ? Colors.red : Colors.green,
                        ),
                        onTap: () {
                          final coords = _mapController.extractCoordinatesFromLand(land);
                          if (coords != null) {
                            _gmController?.animateCamera(
                              gmap.CameraUpdate.newLatLngZoom(_toG(coords), 17),
                            );
                          }
                          Navigator.of(context).pop();
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            gmap.GoogleMap(
              mapType: gmap.MapType.hybrid,
              initialCameraPosition: gmap.CameraPosition(
                target: _toG(_mapController.center),
                zoom: _mapController.zoom,
              ),
              onMapCreated: (c) => _gmController = c,
              myLocationButtonEnabled: false,
              myLocationEnabled: false,
              zoomControlsEnabled: false,
              rotateGesturesEnabled: true,
              tiltGesturesEnabled: true,
              polygons: _buildGPolygons(),
              markers: _buildGMarkers(),
            ),
            Positioned(
              left: 12,
              right: 12,
              top: 72,
              child: MapSearchBox(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                onSubmitted: (value) {
                  // Optionally jump to first match
                  final results = _searchResults;
                  if (results.isNotEmpty) {
                    _goToLand(results.first);
                  }
                  // Keep text; hide keyboard
                  FocusScope.of(context).unfocus();
                },
              ),
            ),
            // Suggestions list overlay
            if (_searchQuery.isNotEmpty)
              Positioned(
                left: 12,
                right: 12,
                top: 128, // below the search box
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.4,
                    ),
                    child: _searchResults.isEmpty
                        ? Container(
                            color: Colors.white,
                            padding: const EdgeInsets.all(12),
                            child: const Text('Tiada hasil'),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final land = _searchResults[index];
                              return ListTile(
                                leading: Icon(
                                  land.disewakan ? Icons.circle : Icons.circle_outlined,
                                  size: 14,
                                  color: land.disewakan ? Colors.red : Colors.green,
                                ),
                                title: Text(land.nama),
                                subtitle: Text(
                                  land.lokasi ?? 'Unknown location',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  _goToLand(land);
                                  FocusScope.of(context).unfocus();
                                  setState(() {
                                    // Keep the typed text but hide suggestions
                                    _searchQuery = _searchController.text;
                                  });
                                },
                              );
                            },
                          ),
                  ),
                ),
              ),
            Positioned(
              right: 12,
              top: 132,
              child: MapControlColumn(
                onZoomIn: () {
                  _gmController?.animateCamera(
                    gmap.CameraUpdate.zoomIn(),
                  );
                },
                onZoomOut: () {
                  _gmController?.animateCamera(
                    gmap.CameraUpdate.zoomOut(),
                  );
                },
                onLocate: () async {
                  await _mapController.goToMyLocation();
                  if (_gmController != null) {
                    _gmController!.animateCamera(
                      gmap.CameraUpdate.newCameraPosition(
                        gmap.CameraPosition(
                          target: _toG(_mapController.center),
                          zoom: _mapController.zoom,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
            Positioned(
              right: 16,
              bottom: 24,
              child: ActionFabColumn(
                locating: _mapController.locating,
                onAdd: () {},
                onFilter: () {},
                onList: _openLandsList,
              ),
            ),
            Positioned(left: 16, bottom: 24, child: const MapLegend()),
          ],
        ),
      ),
    );
  }
}
