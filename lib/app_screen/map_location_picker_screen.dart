import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';

/// Structured result from the map location picker
class MapLocationResult {
  final String address;
  final String state;
  final String city;
  final double latitude;
  final double longitude;

  const MapLocationResult({
    required this.address,
    required this.state,
    required this.city,
    required this.latitude,
    required this.longitude,
  });

  @override
  String toString() =>
      'MapLocationResult(address: $address, city: $city, state: $state)';
}

/// Interactive map picker that reverse geocodes on camera idle.
/// Returns [MapLocationResult] with address, city, and state.
class MapLocationPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final bool isPickup;

  const MapLocationPickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.isPickup = false,
  });

  @override
  State<MapLocationPickerScreen> createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  GoogleMapController? _mapController;
  LatLng _currentCenter = const LatLng(17.3850, 78.4867); // default Hyderabad

  String _address = '';
  String _city = '';
  String _state = '';
  bool _isLoading = true;
  bool _isGeocoding = false;

  // Search
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _predictions = [];
  Timer? _debounce;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    if (widget.initialLat != null && widget.initialLng != null) {
      _currentCenter = LatLng(widget.initialLat!, widget.initialLng!);
      setState(() => _isLoading = false);
      _reverseGeocode(_currentCenter);
      return;
    }

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() => _isLoading = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation);
      _currentCenter = LatLng(position.latitude, position.longitude);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_currentCenter, 16),
      );
    } catch (e) {
      debugPrint('Location error: $e');
    }
    if (mounted) setState(() => _isLoading = false);
    _reverseGeocode(_currentCenter);
  }

  Future<void> _reverseGeocode(LatLng pos) async {
    setState(() => _isGeocoding = true);
    try {
      final url =
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=${pos.latitude},${pos.longitude}&key=${Config.mapkey}';
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'OK' &&
            data['results'] != null &&
            (data['results'] as List).isNotEmpty) {
          final result = data['results'][0];

          String formattedAddress =
              result['formatted_address']?.toString() ?? '';
          // Clean Plus Codes and country suffix
          formattedAddress = formattedAddress
              .replaceAll(RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]+,?\s*'), '')
              .replaceAll(RegExp(r',?\s*India$'), '')
              .trim();

          String city = '';
          String state = '';

          final components = result['address_components'] as List? ?? [];
          for (var comp in components) {
            final types = comp['types'] as List;
            if (types.contains('locality')) {
              city = comp['long_name']?.toString() ?? '';
            } else if (types.contains('administrative_area_level_1')) {
              state = comp['long_name']?.toString() ?? '';
            }
          }

          if (mounted) {
            setState(() {
              _address = formattedAddress;
              _city = city;
              _state = state;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Reverse geocode error: $e');
    }
    if (mounted) setState(() => _isGeocoding = false);
  }

  // Google Places Autocomplete
  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() => _predictions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchPredictions(query);
    });
  }

  Future<void> _fetchPredictions(String query) async {
    final url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$query&key=${Config.mapkey}&components=country:in';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(
              () => _predictions = data['predictions'] as List? ?? []);
        }
      }
    } catch (_) {}
  }

  Future<void> _selectPrediction(dynamic prediction) async {
    final placeId = prediction['place_id'];
    _searchController.clear();
    setState(() {
      _predictions = [];
      _showSearch = false;
    });
    FocusScope.of(context).unfocus();

    // Get place details for lat/lng
    final url =
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=geometry&key=${Config.mapkey}';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final location = data['result']?['geometry']?['location'];
        if (location != null) {
          final lat = (location['lat'] as num).toDouble();
          final lng = (location['lng'] as num).toDouble();
          _currentCenter = LatLng(lat, lng);
          _mapController?.animateCamera(
            CameraUpdate.newLatLngZoom(_currentCenter, 16),
          );
          _reverseGeocode(_currentCenter);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _currentCenter,
              zoom: 16,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            onMapCreated: (controller) => _mapController = controller,
            onCameraMove: (pos) => _currentCenter = pos.target,
            onCameraIdle: () => _reverseGeocode(_currentCenter),
          ),

          // Center pin
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: Icon(
                widget.isPickup ? Icons.trip_origin : Icons.location_on,
                size: 44,
                color: widget.isPickup ? const Color(0xFF16A34A) : const Color(0xFFE7BA34),
              ),
            ),
          ),

          // Back + Search bar at top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Back button
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.arrow_back_rounded,
                                size: 22, color: Color(0xFF1A1A1A)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Search bar
                        Expanded(
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: _onSearchChanged,
                              onTap: () => setState(() => _showSearch = true),
                              decoration: InputDecoration(
                                hintText: 'Search location...',
                                hintStyle: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 14,
                                  color: Colors.grey.shade400,
                                ),
                                prefixIcon: Icon(Icons.search_rounded,
                                    size: 20, color: Colors.grey.shade400),
                                border: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 14,
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Search predictions
                    if (_predictions.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        constraints: const BoxConstraints(maxHeight: 250),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _predictions.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: Colors.grey.shade100),
                          itemBuilder: (_, i) {
                            final p = _predictions[i];
                            return ListTile(
                              dense: true,
                              leading: Icon(Icons.location_on_outlined,
                                  size: 18, color: Colors.grey.shade500),
                              title: Text(
                                p['description'] ?? '',
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 13,
                                  color: const Color(0xFF1A1A1A),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => _selectPrediction(p),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom card with address + confirm button
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.location_on_rounded,
                                size: 20, color: Color(0xFFE7BA34)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_isGeocoding)
                                  Text(
                                    'Finding address...',
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 14,
                                      color: Colors.grey.shade400,
                                    ),
                                  )
                                else ...[
                                  Text(
                                    _address.isNotEmpty
                                        ? _address
                                        : 'Move the map to select location',
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF1A1A1A),
                                      height: 1.3,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (_city.isNotEmpty || _state.isNotEmpty)
                                    Text(
                                      [_city, _state]
                                          .where((s) => s.isNotEmpty)
                                          .join(', '),
                                      style: TextStyle(
                                        fontFamily: AppFonts.fontFamily,
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _address.isEmpty || _isGeocoding
                              ? null
                              : () {
                                  Navigator.pop(
                                    context,
                                    MapLocationResult(
                                      address: _address,
                                      city: _city,
                                      state: _state,
                                      latitude: _currentCenter.latitude,
                                      longitude: _currentCenter.longitude,
                                    ),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A1A1A),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.grey.shade300,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'Confirm Location',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Loading overlay
          if (_isLoading)
            Container(
              color: Colors.white,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
