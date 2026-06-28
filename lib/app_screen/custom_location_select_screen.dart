// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/utills/app_fonts.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:poolpal/app_screen/pickup_drop_point_screen.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/common_code/common_button.dart';
import '../api_code/calculate_api_controller.dart';
import '../api_code/modual_calculate_api_controller.dart';
import '../api_code/map_api_get.dart';
import '../api_model/map_api_model.dart';
import 'choose_ride_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'my_ride_screen.dart';

var lat;
var long;
var address;
var addressSubtitle = "";

class CustomLocationSelectScreen extends StatefulWidget {
  final String bidding;
  final bool pagestate;
  final String?
      locationType; // "pickup" or "drop" - null means determine from picanddrop
  const CustomLocationSelectScreen({
    super.key,
    required this.bidding,
    required this.pagestate,
    this.locationType,
  });

  @override
  State<CustomLocationSelectScreen> createState() =>
      _CustomLocationSelectScreenState();
}

class _CustomLocationSelectScreenState
    extends State<CustomLocationSelectScreen> {
  String themeForMap = "";
  final TextEditingController _searchController = TextEditingController();
  final MapSuggestGetApiController _mapController =
      Get.put(MapSuggestGetApiController());
  Timer? _debounce;
  bool _showSearchResults = false;
  Set<Marker> _terminalMarkers = {};
  List<Map<String, dynamic>> _terminalList = [];
  bool _showTerminalPicker = false;
  int _selectedTerminalIndex = -1; // currently highlighted terminal
  String? _stationName; // parent station name for terminal labels

  // Determine if this is for pickup or drop.
  // Always prefer explicit locationType; fall back to coordinates:
  // if pickup is already set, this must be for drop.
  bool get isPickup {
    if (widget.locationType != null) {
      return widget.locationType == "pickup";
    }
    // Coordinate-based fallback — more reliable than picanddrop UI toggle
    if (latitudepick != 0.0 && longitudepick != 0.0) return false;
    return true;
  }

  mapThemeStyle({required context}) {
    if (darkMode == true) {
      setState(() {
        DefaultAssetBundle.of(context)
            .loadString("assets/dark_mode_style.json")
            .then(
          (value) {
            setState(() {
              themeForMap = value;
            });
          },
        );
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // Do NOT clear destinationlat/destinationlong here — they hold the
    // current route polyline. They are reset in _triggerRideSearch when a
    // new route is calculated.
    mapThemeStyle(context: context);
    _searchController.addListener(_onSearchChanged);

    final bool hasPickup = latitudepick != 0.0 && longitudepick != 0.0;
    final bool hasDrop = latitudedrop != 0.0 && longitudedrop != 0.0;

    if (widget.locationType == "pickup" && hasPickup) {
      lat = latitudepick;
      long = longitudepick;
      _initialPosition = LatLng(lat, long);
      address = pickupcontroller.text.isNotEmpty ? pickupcontroller.text : null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (address == null) getCurrentLatAndLong(lat, long);
        if (mounted) setState(() {});
      });
    } else if (widget.locationType == "drop" && hasDrop) {
      lat = latitudedrop;
      long = longitudedrop;
      _initialPosition = LatLng(lat, long);
      address = dropcontroller.text.isNotEmpty ? dropcontroller.text : null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (address == null) getCurrentLatAndLong(lat, long);
        if (mounted) setState(() {});
      });
    } else {
      // No existing location — go to user's current GPS position
      fun().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  _onSearchChanged() {
    if (_suppressSearchListener) return;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_searchController.text.isNotEmpty) {
        _mapController.mapApi(suggestkey: _searchController.text);
        setState(() {
          _showSearchResults = true;
        });
      } else {
        setState(() {
          _showSearchResults = false;
        });
      }
    });
  }

  /// Transit type keywords in the Google Places `types` array
  static const _transitTypes = {
    'transit_station',
    'subway_station',
    'train_station',
    'bus_station',
    'light_rail_station',
  };

  /// Name-based keywords to detect stations (Text Search often doesn't
  /// return transit-specific types)
  static final _transitNamePattern = RegExp(
    r'metro|bus\s*stand|bus\s*station|bus\s*terminal|bus\s*stop|'
    r'railway\s*station|rail\s*station|train\s*station|'
    r'terminal|junction|depot|majestic|mgbs|'
    r'jbs|rgia|airport',
    caseSensitive: false,
  );

  bool _isTransitStation(Result result) {
    // 1. Check types array
    if (result.types != null &&
        result.types!.any((t) => _transitTypes.contains(t))) {
      return true;
    }
    // 2. Check name for transit keywords
    final name = result.name ?? '';
    return _transitNamePattern.hasMatch(name);
  }

  bool _suppressSearchListener = false;

  void _onLocationSelected(Result result) {
    final selectedLat = result.geometry?.location?.lat ?? 0.0;
    final selectedLng = result.geometry?.location?.lng ?? 0.0;
    if (selectedLat == 0.0 && selectedLng == 0.0) return;

    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    lat = selectedLat;
    long = selectedLng;
    address = result.name ?? result.formattedAddress ?? "";
    // Build subtitle: extract area/city from formattedAddress, excluding the place name itself
    if (result.name != null && result.formattedAddress != null) {
      String fa = result.formattedAddress!
          .replaceAll(RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]+,?\s*'), '')
          .replaceAll(RegExp(r',?\s*India$'), '')
          .trim();
      // Remove the place name prefix if it's at the start
      if (fa.startsWith(result.name!)) {
        fa = fa.substring(result.name!.length).replaceFirst(RegExp(r'^,?\s*'), '');
      }
      addressSubtitle = fa;
    } else {
      addressSubtitle = "";
    }
    _skipNextGeocode = true;

    // Hide search results — suppress listener so clear() doesn't re-trigger search
    _suppressSearchListener = true;
    _searchController.clear();
    _suppressSearchListener = false;

    setState(() {
      _showSearchResults = false;
    });

    // Move camera to selected location
    mapController1.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(selectedLat, selectedLng),
        16.0,
      ),
    );

    // If transit station → fetch terminals / entrances nearby
    print("📍 Selected: ${result.name}, types: ${result.types}");
    if (_isTransitStation(result)) {
      _stationName = result.name ?? "Station";
      _fetchTerminals(selectedLat, selectedLng, result.name ?? "Station");
    } else {
      // Clear any previous terminal markers
      setState(() {
        _terminalMarkers = {};
        _terminalList = [];
        _showTerminalPicker = false;
      });
    }
  }

  /// Fetch gates / entrances / terminals for a transit station.
  /// Uses Text Search with the station name + "gate entrance" to find the
  /// actual A/B/C/D entrances, not just other nearby stations.
  Future<void> _fetchTerminals(
      double stLat, double stLng, String stationName) async {
    try {
      // 1. Text Search — "<station> gate entrance" biased to station location
      final query = Uri.encodeQueryComponent('$stationName gate entrance');
      final url =
          'https://maps.googleapis.com/maps/api/place/textsearch/json'
          '?query=$query'
          '&location=$stLat,$stLng'
          '&radius=500'
          '&key=${Config.mapkey}';

      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return;

      final data = jsonDecode(response.body);
      print("📍 Terminal search status: ${data['status']}");

      List allResults = [];

      if (data['status'] == 'OK') {
        allResults = data['results'] as List? ?? [];
      }

      // 2. If text search didn't return enough, also try Nearby Search
      if (allResults.length < 2) {
        final nearbyUrl =
            'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
            '?location=$stLat,$stLng'
            '&radius=300'
            '&keyword=${Uri.encodeQueryComponent('$stationName')}'
            '&key=${Config.mapkey}';

        final nearbyResp = await http.get(Uri.parse(nearbyUrl));
        if (nearbyResp.statusCode == 200) {
          final nearbyData = jsonDecode(nearbyResp.body);
          if (nearbyData['status'] == 'OK') {
            final nearbyResults = nearbyData['results'] as List? ?? [];
            // Merge, avoiding duplicates by place_id
            final existingIds =
                allResults.map((r) => r['place_id']).toSet();
            for (final r in nearbyResults) {
              if (!existingIds.contains(r['place_id'])) {
                allResults.add(r);
              }
            }
          }
        }
      }

      print("📍 Total terminals found: ${allResults.length}");
      if (allResults.isEmpty) return;

      final List<Map<String, dynamic>> terminals = [];
      final Set<Marker> markers = {};

      for (int i = 0; i < allResults.length; i++) {
        final place = allResults[i];
        final name = place['name'] as String? ?? 'Terminal ${i + 1}';
        final placeLat =
            (place['geometry']?['location']?['lat'] as num?)?.toDouble();
        final placeLng =
            (place['geometry']?['location']?['lng'] as num?)?.toDouble();
        final vicinity = place['vicinity'] as String? ??
            place['formatted_address'] as String? ??
            '';

        if (placeLat == null || placeLng == null) continue;

        terminals.add({
          'name': name,
          'lat': placeLat,
          'lng': placeLng,
          'vicinity': vicinity,
          'index': i,
        });

        markers.add(
          Marker(
            markerId: MarkerId('terminal_$i'),
            position: LatLng(placeLat, placeLng),
            infoWindow: InfoWindow(title: name, snippet: vicinity),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueViolet,
            ),
            onTap: () => _selectTerminal(i),
          ),
        );
      }

      if (terminals.isEmpty) return;

      setState(() {
        _terminalList = terminals;
        _terminalMarkers = markers;
        _showTerminalPicker = true;
      });

      // Zoom out slightly to show all terminals
      _skipNextGeocode = true;
      if (markers.length > 1) {
        final bounds = _boundsFromMarkers(markers);
        mapController1.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 80),
        );
      }
    } catch (e) {
      log("Failed to fetch terminals: $e");
    }
  }

  LatLngBounds _boundsFromMarkers(Set<Marker> markers) {
    double minLat = 90, maxLat = -90, minLng = 180, maxLng = -180;
    for (final m in markers) {
      if (m.position.latitude < minLat) minLat = m.position.latitude;
      if (m.position.latitude > maxLat) maxLat = m.position.latitude;
      if (m.position.longitude < minLng) minLng = m.position.longitude;
      if (m.position.longitude > maxLng) maxLng = m.position.longitude;
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  /// Tap a terminal in the list → move map there + highlight it (don't dismiss)
  void _selectTerminal(int index) {
    final terminal = _terminalList[index];
    final tLat = terminal['lat'] as double;
    final tLng = terminal['lng'] as double;
    final tName = terminal['name'] as String;

    lat = tLat;
    long = tLng;
    address = "$tName, ${_stationName ?? ''}";
    _skipNextGeocode = true;

    mapController1.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(tLat, tLng), 17.0),
    );

    setState(() {
      _selectedTerminalIndex = index;
    });
  }

  /// Confirm the selected terminal and dismiss the picker
  void _confirmTerminal() {
    setState(() {
      _showTerminalPicker = false;
      _terminalMarkers = {};
      _terminalList = [];
      _selectedTerminalIndex = -1;
    });
  }

  /// Find the closest terminal to the current pin position and highlight it
  void _highlightNearestTerminal() {
    if (_terminalList.isEmpty || !_showTerminalPicker) return;

    double minDist = double.infinity;
    int nearestIdx = -1;

    for (int i = 0; i < _terminalList.length; i++) {
      final tLat = _terminalList[i]['lat'] as double;
      final tLng = _terminalList[i]['lng'] as double;
      final dLat = lat - tLat;
      final dLng = long - tLng;
      final dist = dLat * dLat + dLng * dLng;
      if (dist < minDist) {
        minDist = dist;
        nearestIdx = i;
      }
    }

    // Only highlight if within ~100m (approx 0.001 degrees)
    if (nearestIdx != -1 && minDist < 0.001 * 0.001) {
      if (_selectedTerminalIndex != nearestIdx) {
        final t = _terminalList[nearestIdx];
        address = "${t['name']}, ${_stationName ?? ''}";
        setState(() {
          _selectedTerminalIndex = nearestIdx;
        });
      }
    } else if (_selectedTerminalIndex != -1) {
      setState(() {
        _selectedTerminalIndex = -1;
      });
    }
  }

  late GoogleMapController mapController1;
  bool _isMapMoving = false;
  bool _skipNextGeocode = false; // skip reverse-geocode after search selection
  LatLng _initialPosition = const LatLng(17.3850, 78.4867); // fallback

  Future fun() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Text('Location Services Disabled'),
            content: const Text(
                'Please enable GPS / Location Services on your device so PoolPal can find your location.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Geolocator.openLocationSettings();
                  },
                  child: const Text('Open Settings')),
            ],
          ),
        );
      }
      return;
    }
    LocationPermission permission;
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: const Text('Location Permission Required'),
            content: const Text(
                'PoolPal needs your location to set the pickup point. Please enable it from settings.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Geolocator.openAppSettings();
                  },
                  child: const Text('Open Settings')),
            ],
          ),
        );
      }
      return;
    }
    var currentLocation = await locateUser();
    debugPrint('location: ${currentLocation.latitude}');
    lat = currentLocation.latitude;
    long = currentLocation.longitude;
    _initialPosition = LatLng(lat, long);
    getCurrentLatAndLong(lat, long);
    // Animate camera if map is already created, otherwise _initialPosition handles it
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        try {
          mapController1.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(lat, long), 16.0),
          );
        } catch (_) {}
      }
    });
  }

  Future<Position> locateUser() async {
    return Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation);
  }

  Future<void> getCurrentLatAndLong(double latitude, double longitude) async {
    lat = latitude;
    long = longitude;
    try {
      String? nearbyPlaceName;
      String? sublocality;
      String? locality;
      String? formattedAddress;

      // 1. Nearby Places API — find closest named establishment (radius=50m)
      final nearbyUrl =
          'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$latitude,$longitude&rankby=distance&key=${Config.mapkey}';
      final nearbyResponse = await http.get(Uri.parse(nearbyUrl));
      if (nearbyResponse.statusCode == 200) {
        final nearbyData = jsonDecode(nearbyResponse.body);
        if (nearbyData['status'] == 'OK' &&
            (nearbyData['results'] as List?)?.isNotEmpty == true) {
          for (var place in nearbyData['results'] as List) {
            final name = place['name'] as String?;
            final types = place['types'] as List?;
            if (name != null &&
                !name.contains('+') &&
                types != null &&
                !types.contains('route') &&
                !types.contains('locality') &&
                !types.contains('political') &&
                !types.contains('sublocality')) {
              nearbyPlaceName = name;
              log("Found nearby place: $nearbyPlaceName");
              break;
            }
          }
        }
      }

      // 2. Geocoding API — get formatted_address, sublocality, locality, state
      final geocodeUrl =
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=$latitude,$longitude&key=${Config.mapkey}';
      final geocodeResponse = await http.get(Uri.parse(geocodeUrl));
      if (geocodeResponse.statusCode == 200) {
        final data = jsonDecode(geocodeResponse.body);
        if (data['status'] == 'OK' &&
            (data['results'] as List?)?.isNotEmpty == true) {
          // Use the first result's formatted_address as the base
          final firstResult = (data['results'] as List).first;
          String raw = firstResult['formatted_address']?.toString() ?? '';
          // Clean Plus Codes and country suffix
          raw = raw
              .replaceAll(RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]+,?\s*'), '')
              .replaceAll(RegExp(r',?\s*India$'), '')
              .trim();
          if (raw.isNotEmpty) formattedAddress = raw;

          for (var result in data['results'] as List) {
            final addressComponents =
                result['address_components'] as List? ?? [];
            for (var component in addressComponents) {
              final types = component['types'] as List;
              final longName = component['long_name']?.toString() ?? '';
              if (longName.isEmpty) continue;
              if (types.contains('sublocality_level_1') ||
                  types.contains('sublocality')) {
                sublocality ??= longName;
              } else if (types.contains('locality')) {
                locality ??= longName;
              }
            }
            if (sublocality != null && locality != null) break;
          }
        }
      }

      // 3. Build address title:
      //    - If we have a nearby POI name, use it as the short title
      //    - Otherwise fall back to sublocality/locality from geocoding
      // Build subtitle from sublocality + locality (area context)
      final placeName = nearbyPlaceName ?? sublocality ?? locality;
      final subtitleParts = <String>[
        if (sublocality != null && sublocality != placeName) sublocality,
        if (locality != null && locality != placeName) locality,
      ];

      if (placeName != null && placeName.isNotEmpty) {
        address = placeName;
        addressSubtitle = subtitleParts.isNotEmpty
            ? subtitleParts.join(', ')
            : formattedAddress ?? '';
      } else {
        // No POI/area — use full formatted address as title
        address = formattedAddress ?? '$latitude, $longitude';
        addressSubtitle = '';
      }

      log("Custom screen address: $address, subtitle: $addressSubtitle");
    } catch (e) {
      log("Places API failed, falling back: $e");
      try {
        final placemarks = await placemarkFromCoordinates(latitude, longitude);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          String name = p.name ?? '';
          if (name.contains('+')) name = p.street ?? p.subLocality ?? '';
          address = name.isNotEmpty ? name : (p.subLocality ?? p.locality ?? '$latitude, $longitude');
          final fallbackParts = <String>[
            if (p.subLocality != null && p.subLocality != address) p.subLocality!,
            if (p.locality != null && p.locality != address) p.locality!,
          ];
          addressSubtitle = fallbackParts.join(', ');
        }
      } catch (_) {
        address = '$latitude, $longitude';
        addressSubtitle = '';
      }
    }
    if (mounted) setState(() {});
  }

  CalculateController calculateController = Get.put(CalculateController());
  Modual_CalculateController modual_calculateController =
      Get.put(Modual_CalculateController());

  void _onDonePressed() {
    if (address.trim().length < 5) {
      showToastForDuration("Please select a valid location", 2);
      return;
    }
    // Full label shown in pickup/drop text field: "Place Name, Area, City"
    final fullLabel = addressSubtitle.isNotEmpty
        ? '$address, $addressSubtitle'
        : address;

    if (isPickup) {
      print("++++++pickup run+++++++");
      pickupcontroller.text = fullLabel;
      pickupManuallyCleared = false;

      picktitle = address;
      picksubtitle = addressSubtitle;

      latitudepick = lat;
      longitudepick = long;

      if (pickupcontroller.text.isNotEmpty && dropcontroller.text.isNotEmpty) {
        if (_isDropOutsideServiceArea()) {
          _showOutOfServiceBottomSheet();
          return;
        }
        print(
            "++++++++++++++++done - navigating to ChooseRideScreen++++++++++++++++");
        _navigateToNextScreen();
        _callCalculateApi();
      } else {
        // Go back to pickup/drop screen to complete the other field
        Get.back();
      }
    } else {
      print("++++++drop run+++++++");
      dropcontroller.text = fullLabel;

      droptitle = address;
      dropsubtitle = addressSubtitle;

      latitudedrop = lat;
      longitudedrop = long;

      if (pickupcontroller.text.isNotEmpty && dropcontroller.text.isNotEmpty) {
        if (_isDropOutsideServiceArea()) {
          _showOutOfServiceBottomSheet();
          return;
        }
        print(
            "++++++++++++++++done - navigating to ChooseRideScreen++++++++++++++++");
        _navigateToNextScreen();
        _callCalculateApi();
      } else {
        // Go back to pickup/drop screen to complete the other field
        Get.back();
      }
    }
  }

  // ── Service-area guard ──────────────────────────────────────────────
  // Refuse trips where pickup→drop straight-line distance is more than
  // 100 km. Drivers reject those, customers waste time on a dead search.
  static const double _maxServiceDistanceMetres = 100 * 1000;

  bool _isDropOutsideServiceArea() {
    if (latitudepick == 0.0 && longitudepick == 0.0) return false;
    if (latitudedrop == 0.0 && longitudedrop == 0.0) return false;
    final m = Geolocator.distanceBetween(
      latitudepick,
      longitudepick,
      latitudedrop,
      longitudedrop,
    );
    debugPrint(
        '🟠 [ServiceArea] pick=$latitudepick,$longitudepick → drop=$latitudedrop,$longitudedrop = ${(m / 1000).toStringAsFixed(1)} km');
    return m > _maxServiceDistanceMetres;
  }

  void _showOutOfServiceBottomSheet() {
    if (!mounted) return;
    // Clear the partially-entered drop so the user can pick a different one
    // — otherwise the same coords stay populated and the next tap triggers
    // the same block immediately.
    dropcontroller.clear();
    droptitle = '';
    dropsubtitle = '';
    latitudedrop = 0.0;
    longitudedrop = 0.0;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          22,
          20,
          20 + MediaQuery.of(sheetCtx).viewPadding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.location_off_rounded,
                  color: Colors.red.shade600, size: 32),
            ),
            const SizedBox(height: 16),
            const Text(
              'Oops!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "We currently don't service your drop location. Please select a different location.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(sheetCtx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE7C334),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Okay',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToNextScreen() {
    driveridloader = false;
    socket.close();

    if (widget.bidding == "1") {
      Get.offAll(BottomNavBarScreen(selectvihical: false));
    } else if (widget.pagestate == true) {
      Navigator.pop(context, RefreshData(true));
    } else {
      // Navigate directly to ChooseRideScreen (skip confirmation)
      // Navigator.push(
      //     context,
      //     MaterialPageRoute(
      //         builder: (context) => HomeScreen(
      //             latpic: widget.latpic,
      //             longpic: widget.longpic,
      //             latdrop: widget.latdrop,
      //             longdrop: widget.longdrop,
      //             destinationlat: destinationlat)));
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            latpic: latitudepick,
            longpic: longitudepick,
            latdrop: latitudedrop,
            longdrop: longitudedrop,
            destinationlat: destinationlat,
          ),
        ),
      );
    }
  }

  void _callCalculateApi() {
    if (widget.bidding == "1") {
      calculateController
          .calculateApi(
              context: context,
              uid: useridgloable.toString(),
              mid: mid,
              mrole: mroal,
              pickup_lat_lon: "${latitudepick},${longitudepick}",
              drop_lat_lon: "${latitudedrop},${longitudedrop}",
              drop_lat_lon_list: onlypass)
          .then((value) {
        dropprice = 0;
        minimumfare = 0;
        maximumfare = 0;

        if (value["Result"] == true) {
          amountresponse = "true";
          dropprice = value["drop_price"];
          minimumfare = value["vehicle"]["minimum_fare"];
          maximumfare = value["vehicle"]["maximum_fare"];
          responsemessage = value["message"];

          tot_hour = value["tot_hour"].toString();
          tot_time = value["tot_minute"].toString();
          vehicle_id = value["vehicle"]["id"].toString();
          vihicalrice = double.parse(value["drop_price"].toString());
          totalkm = double.parse(value["tot_km"].toString());
          tot_secound = "0";

          vihicalimage = value["vehicle"]["map_img"].toString();
          vihicalname = value["vehicle"]["name"].toString();
        } else {
          amountresponse = "false";
        }
      });
    } else {
      modual_calculateController
          .modualcalculateApi(
              context: context,
              uid: useridgloable.toString(),
              mid: mid,
              mrole: mroal,
              pickup_lat_lon: "${latitudepick},${longitudepick}",
              drop_lat_lon: "${latitudedrop},${longitudedrop}",
              drop_lat_lon_list: onlypass)
          .then((value) {
        final model = modual_calculateController.modualCalculateApiModel;
        if (model == null ||
            model.caldriver == null ||
            model.caldriver!.isEmpty) return;

        totalkm = double.parse(model.caldriver![0].dropKm?.toString() ?? "0");
        tot_time = model.caldriver![0].dropTime?.toString() ?? "0";
        tot_hour = model.caldriver![0].dropHour?.toString() ?? "0";
        tot_secound = "0";
        vihicalname = model.caldriver![0].name?.toString() ?? "";
        vihicalimage = model.caldriver![0].image?.toString() ?? "";
        vehicle_id = model.caldriver![0].id?.toString() ?? "";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            gestureRecognizers: {
              Factory<OneSequenceGestureRecognizer>(
                  () => EagerGestureRecognizer())
            },
            initialCameraPosition: CameraPosition(
              target: _initialPosition,
              zoom: 16,
            ),
            markers: _terminalMarkers,
            padding: const EdgeInsets.symmetric(
              vertical: 220,
            ),
            mapType: MapType.normal,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            zoomGesturesEnabled: true,
            tiltGesturesEnabled: true,
            zoomControlsEnabled: true,
            onCameraMove: (position) {
              // Track exact camera center — avoids screen-coordinate mismatch
              lat = position.target.latitude;
              long = position.target.longitude;
              if (!_isMapMoving) {
                setState(() {
                  _isMapMoving = true;
                });
              }
            },
            onCameraIdle: () async {
              setState(() {
                _isMapMoving = false;
              });
              // If terminal picker is open, highlight nearest terminal
              if (_showTerminalPicker) {
                _highlightNearestTerminal();
                _skipNextGeocode = false;
                return;
              }
              // If a search result was just selected, keep its name — don't reverse-geocode
              if (_skipNextGeocode) {
                _skipNextGeocode = false;
                return;
              }
              // lat/long already set in onCameraMove — just reverse geocode
              getCurrentLatAndLong(lat, long);
              print("**lato****:--- ${lat}");
              print("+++longo+++:--- ${long}");
              print("--------------------------------------");
              print("hfgjhvhjwfvhjuyfvf:-=---  ${address}");
            },
            onMapCreated: (controller) {
              setState(() {
                controller.setMapStyle(themeForMap);
                mapController1 = controller;
              });
            },
          ),
          // Fixed center pin — show pickup or drop pin based on mode
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                child: Image.asset(
                  isPickup ? "assets/pickup.png" : "assets/drop.png",
                  height: _isMapMoving ? 50 : 45,
                  width: _isMapMoving ? 50 : 45,
                ),
              ),
            ),
          ),
          // Search Bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      // Close button
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                              spreadRadius: 1,
                            )
                          ],
                        ),
                        child: IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          icon:
                              const Icon(Icons.arrow_back, color: Colors.black),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Search field
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                                spreadRadius: 1,
                              )
                            ],
                          ),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: "Search location...",
                              hintStyle: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                              prefixIcon: Icon(Icons.search,
                                  color: Colors.grey.shade600),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(Icons.clear,
                                          color: Colors.grey.shade600),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _showSearchResults = false;
                                        });
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                            ),
                            onChanged: (value) {
                              setState(() {});
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Search Results
                  if (_showSearchResults && _searchController.text.isNotEmpty)
                    Container(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.5,
                      ),
                      margin: const EdgeInsets.only(top: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            spreadRadius: 1,
                          )
                        ],
                      ),
                      child: GetBuilder<MapSuggestGetApiController>(
                        builder: (controller) {
                          if (controller.isLoading) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }

                          if (controller.mapApiModel == null ||
                              controller.mapApiModel!.results == null ||
                              controller.mapApiModel!.results!.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  "No results found",
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: controller.mapApiModel!.results!.length,
                            itemBuilder: (context, index) {
                              final result =
                                  controller.mapApiModel!.results![index];
                              return _buildLocationTile(result);
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Terminal picker — shown when a metro/bus station is selected
          if (_showTerminalPicker && _terminalList.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 20,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Drag handle
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        // Header
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.purple.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.train_rounded,
                                  color: Colors.purple[700], size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _stationName ?? "Station",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.grey.shade900,
                                    ),
                                  ),
                                  Text(
                                    "Select a terminal or gate",
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 12,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Skip / use main station button
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showTerminalPicker = false;
                                  _terminalMarkers = {};
                                  _terminalList = [];
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "Skip",
                                  style: TextStyle(
                                    fontFamily: AppFonts.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Terminal list
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.of(context).size.height * 0.25,
                          ),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _terminalList.length,
                            itemBuilder: (context, index) {
                              final terminal = _terminalList[index];
                              return _buildTerminalTile(terminal, index);
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Confirm button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _selectedTerminalIndex >= 0
                                ? _confirmTerminal
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple[700],
                              disabledBackgroundColor: Colors.grey.shade300,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              _selectedTerminalIndex >= 0
                                  ? "Confirm ${_terminalList[_selectedTerminalIndex]['name']}"
                                  : "Select a terminal",
                              style: TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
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
          // Address confirmation card with Done button at bottom
          if (!_showTerminalPicker)
            Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag handle indicator
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Location info card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theamcolor.withOpacity(0.05),
                              theamcolor.withOpacity(0.02),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: theamcolor.withOpacity(0.1),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Location icon
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    theamcolor,
                                    theamcolor.withOpacity(0.8),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: theamcolor.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                isPickup
                                    ? Icons.trip_origin
                                    : Icons.location_on,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Location details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theamcolor.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          isPickup ? "PICKUP" : "DROP-OFF",
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: theamcolor,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      if (_isMapMoving) ...[
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    theamcolor),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    address ?? "Fetching address...",
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: AppFonts.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade800,
                                      height: 1.3,
                                    ),
                                  ),
                                  if (addressSubtitle.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      addressSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                      ),
                      const SizedBox(height: 14),
                      // Confirm button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _onDonePressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theamcolor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Confirm Location",
                                style: TextStyle(
                                  fontFamily: AppFonts.fontFamily,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 20,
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
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalTile(Map<String, dynamic> terminal, int index) {
    final name = terminal['name'] as String;
    final vicinity = terminal['vicinity'] as String;
    final isSelected = _selectedTerminalIndex == index;

    return InkWell(
      onTap: () => _selectTerminal(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.purple.withOpacity(0.08)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade200, width: 0.5),
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.purple[700]
                    : Colors.purple.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 18)
                    : Text(
                        "${index + 1}",
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.purple[700],
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected
                          ? Colors.purple[700]
                          : Colors.grey.shade900,
                    ),
                  ),
                  if (vicinity.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      vicinity,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
            Icon(
              isSelected
                  ? Icons.my_location_rounded
                  : Icons.arrow_forward_ios_rounded,
              size: 14,
              color: isSelected ? Colors.purple[700] : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationTile(Result result) {
    return InkWell(
      onTap: () {
        _onLocationSelected(result);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Colors.grey.shade200,
              width: 0.5,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.location_on, color: Colors.orange, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.name ?? "",
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.formattedAddress ?? "",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
