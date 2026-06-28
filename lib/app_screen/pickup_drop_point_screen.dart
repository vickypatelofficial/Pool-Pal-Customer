// ignore_for_file: avoid_print
// ignore_for_file: unused_field, unused_element, depend_on_referenced_packages, camel_case_types, non_constant_identifier_names, prefer_typing_uninitialized_variables, avoid_init_to_null, use_build_context_synchronously, unnecessary_brace_in_string_interps, prefer_final_fields
// ignore_for_file: unused_import, must_be_immutable, use_super_parameters,
// ignore_for_file: use_key_in_widget_constructors, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, await_only_futures, prefer_const_constructors, avoid_unnecessary_containers, file_names, void_checks, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' show cos, sqrt, asin;
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:poolpal/api_code/favorite_place_controller.dart';
import '../common_code/config.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:poolpal/app_screen/bottom_navigation_bar_screen.dart';
import 'package:poolpal/app_screen/choose_ride_screen.dart';
import 'package:poolpal/main.dart';
import 'package:poolpal/utills/app_fonts.dart';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart' hide Config;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:poolpal/api_code/map_api_get.dart';
import 'package:poolpal/api_code/previous_history_controller.dart';
import 'package:poolpal/api_code/recent_search_controller.dart';
import 'package:poolpal/app_screen/car_pooling/widget/location_tile.dart';
import 'package:poolpal/app_screen/custom_location_select_screen.dart';
import 'package:poolpal/app_screen/home_screen.dart';
import '../api_code/calculate_api_controller.dart';
import '../api_code/modual_calculate_api_controller.dart';
import '../common_code/colore_screen.dart';
import '../common_code/common_button.dart';
import '../common_code/widgets/location_shimmer_loader.dart';
import 'map_screen.dart';
import 'my_ride_screen.dart';

TextEditingController pickupcontroller = TextEditingController();
TextEditingController dropcontroller = TextEditingController();

double latitudepick = 0.00;
double longitudepick = 0.00;
double latitudedrop = 0.00;
double longitudedrop = 0.00;

String picktitle = "";
String picksubtitle = "";

String droptitle = "";
String dropsubtitle = "";

bool pickupManuallyCleared =
    false; // Track if user manually cleared pickup field (global)

List droptitlelist = [];

List<DynamicWidget> textfieldlist = [];

List<PointLatLng> destinationlat = [];
List onlypass = [];
List<LatLng> destinationlong = [];

bool picanddrop = true;
// bool multilistselection = false;
var addresspickup;

// var tipPrice;

var dropprice;
var minimumfare;
var maximumfare;
String amountresponse = "";
String responsemessage = "";

class PickupDropPoint extends StatefulWidget {
  final bool pagestate;
  final String bidding;
  final bool bookAgain;
  const PickupDropPoint(
      {super.key, required this.pagestate, required this.bidding, this.bookAgain = false});

  @override
  State<PickupDropPoint> createState() => _PickupDropPointState();
}

class _PickupDropPointState extends State<PickupDropPoint>
    with WidgetsBindingObserver {
  // Prevents double-navigation if the user taps two results in quick succession.
  // Also drives the loading overlay shown during module_calculate.
  bool _isNavigating = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && _isNavigating && mounted) {
      // Safety net: if the user backgrounded the app while module_calculate
      // was in flight (or while waiting for a driver after a successful
      // navigate-and-push), the loading overlay can stay stuck when they
      // come back. Clear it on resume so they don't see a permanent loader.
      debugPrint('🟠 [CancelRetry] PickupDropPoint resumed with stuck overlay — clearing');
      setState(() => _isNavigating = false);
    }
  }

  void _showNavigatingOverlay() {
    if (!_isNavigating && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _isNavigating = true);
      });
    }
  }

  void _hideNavigatingOverlay() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _isNavigating = false);
    });
  }

  void _showErrorSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Returns true if pickup & drop coordinates are valid (non-zero) AND the
  /// pickup→drop straight-line distance is within our 100 km service ceiling.
  /// Shows a snackbar for missing coordinates; shows the out-of-service
  /// bottom sheet for too-far drops. Pass `silent: true` to suppress both
  /// (used when the check is informational, not gating user navigation).
  bool _areCoordinatesReady({bool silent = false}) {
    final dMeters = (latitudepick != 0.0 || longitudepick != 0.0) &&
            (latitudedrop != 0.0 || longitudedrop != 0.0)
        ? _pickupDropDistanceMetres()
        : -1.0;
    debugPrint('🟠 [ServiceArea] check pick=$latitudepick,$longitudepick '
        'drop=$latitudedrop,$longitudedrop distM=$dMeters silent=$silent');
    if (latitudepick == 0.0 && longitudepick == 0.0) {
      if (!silent) _showErrorSnackbar("Loading pickup address, please wait...".tr);
      return false;
    }
    if (latitudedrop == 0.0 && longitudedrop == 0.0) {
      if (!silent) _showErrorSnackbar("Loading drop address, please wait...".tr);
      return false;
    }
    if (_isDropOutsideServiceArea()) {
      debugPrint('🟠 [ServiceArea] BLOCKED — ${(dMeters / 1000).toStringAsFixed(1)} km exceeds 100 km cap');
      if (!silent) _showOutOfServiceBottomSheet(context);
      return false;
    }
    return true;
  }

  /// Straight-line distance from pickup → drop in metres. Caller is
  /// responsible for ensuring both lat/lng pairs are set first.
  double _pickupDropDistanceMetres() => Geolocator.distanceBetween(
        latitudepick,
        longitudepick,
        latitudedrop,
        longitudedrop,
      );

  /// 100 km service-area ceiling. Anything beyond this is treated as
  /// out-of-service (no drivers cover it). Uses haversine, not route
  /// distance, so we don't burn a Directions call before declining.
  static const double _maxServiceDistanceMetres = 100 * 1000;

  bool _isDropOutsideServiceArea() =>
      _pickupDropDistanceMetres() > _maxServiceDistanceMetres;

  void _showOutOfServiceBottomSheet(BuildContext ctx) {
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: false,
      backgroundColor: notifier.containercolore,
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
            Text(
              'Oops!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: notifier.textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "We currently don't service your drop location. Please select a different location.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: notifier.textColor.withOpacity(0.75),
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

  // bool picanddrop = false;
  // TextEditingController pickupcontroller = TextEditingController();
  // TextEditingController dropcontroller = TextEditingController();

  // String googleApiKey = "AIzaSyCRF9Q1ttrleh04hqRlP_CqsFCPU815jJk";
  // List<PointLatLng>  destinationlat = [];
  // List<LatLng> destinationlong = [];

  MapSuggestGetApiController mapSuggestGetApiController =
      Get.put(MapSuggestGetApiController());
  PreviousHistoryController previousHistoryController =
      Get.put(PreviousHistoryController());
  CalculateController calculateController = Get.put(CalculateController());
  Modual_CalculateController modual_calculateController =
      Get.put(Modual_CalculateController());

  // Selected filter type for quick items (Home, Office, or null for all)
  String? selectedFilterType;

  Future<void> calculateDistance() async {
    Geolocator.distanceBetween(
      latitudepick,
      longitudepick,
      latitudedrop,
      longitudedrop,
    );
  }

  bool currentLocationLoading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    datagetfunction();
    if (widget.bookAgain) {
      // Book Again: pickup & drop globals are already pre-filled — skip GPS
      // lookup and don't clear drop data.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _triggerRideSearch(context);
        }
      });
    } else {
      dropcontroller.text = '';
      latitudedrop = 0.00;
      longitudedrop = 0.00;

      pickupcontroller.clear();
      latitudepick = 0.0;
      longitudepick = 0.0;
      picktitle = '';
      picksubtitle = '';
      pickupManuallyCleared = false;
      fun(bypassCache: true).then((_) {
        if (mounted) setState(() {});
      });
    }

    // Add focus listeners to hide tabs when search fields are focused
    focusNode1.addListener(() {
      if (mounted) {
        setState(() {
          isSearchFieldFocused = focusNode1.hasFocus || focusNode2.hasFocus;
        });
      }
    });

    focusNode2.addListener(() {
      if (mounted) {
        setState(() {
          isSearchFieldFocused = focusNode1.hasFocus || focusNode2.hasFocus;
        });
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    focusNode1.dispose();
    focusNode2.dispose();
    super.dispose();
  }

  Future fun({bool bypassCache = false}) async {
    LocationPermission permission;
    // Check if device location services are enabled (independent of app permission)
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Location Services Off'),
            content: const Text(
              'Please turn on Location Services in your device settings so PoolPal can detect your pickup point.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Geolocator.openLocationSettings();
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
        );
      }
      return;
    }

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
              'PoolPal needs your location to set the pickup point. Please enable it from settings.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Geolocator.openAppSettings();
                },
                child: const Text('Open Settings'),
              ),
            ],
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      currentLocationLoading = true;
      if (!pickupManuallyCleared) {
        pickupcontroller.text = "Searching your current location...";
      }
    });
    try {
      var currentLocation = await locateUser();
      if (!mounted) return;
      debugPrint('location: ${currentLocation.latitude}');
      // Update global coordinates so they reflect the fresh GPS position
      lathomecurrent = currentLocation.latitude;
      longhomecurrent = currentLocation.longitude;
      await getCurrentLatAndLong(
        currentLocation.latitude,
        currentLocation.longitude,
        bypassCache: bypassCache,
      );
    } catch (e) {
      debugPrint('locateUser failed: $e');
      if (mounted) {
        pickupcontroller.text = '';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not detect location. Tap the GPS icon to retry.'.tr),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ));
      }
    } finally {
      if (mounted) setState(() => currentLocationLoading = false);
    }
  }

  Future<Position> locateUser() async {
    // Try last known position first — instant and free
    final last = await Geolocator.getLastKnownPosition();
    if (last != null) return last; // any accuracy is better than waiting

    // Try high accuracy with a short timeout
    try {
      return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 6));
    } catch (_) {}

    // Fall back to medium accuracy
    try {
      return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 6));
    } catch (_) {}

    // Last resort: lowest accuracy (cell tower / wifi) — nearly instant
    return Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.lowest,
        timeLimit: const Duration(seconds: 8));
  }

  double _distanceInMeters(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // pi / 180
    final a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742000 * asin(sqrt(a)); // 2 * R * asin(...), R = 6371000m
  }

  /// Returns a cache key for a lat/lng rounded to 4 decimal places (~11m grid).
  String _coordCacheKey(double lat, double lng) {
    final la = (lat * 10000).round() / 10000;
    final lo = (lng * 10000).round() / 10000;
    return 'pickup_addr_v3_${la}_$lo';
  }

  getCurrentLatAndLong(double latitude, double longitude,
      {bool shouldSetText = true, bool bypassCache = false}) async {
    latitudepick = latitude;
    longitudepick = longitude;

    // --- Fast-path: return cached address for this coordinate immediately ---
    final cacheKey = _coordCacheKey(latitude, longitude);
    final prefs = await SharedPreferences.getInstance();
    if (bypassCache) await prefs.remove(cacheKey);
    final cached = prefs.getString(cacheKey);
    if (cached != null) {
      try {
        final map = jsonDecode(cached) as Map<String, dynamic>;
        picksubtitle = map['subtitle'] as String? ?? '';
        addresspickup = map['address'] as String? ?? '';
        picktitle = addresspickup; // always use full address as the display title
        if (shouldSetText && !pickupManuallyCleared && addresspickup != null) {
          pickupcontroller.text = addresspickup;
        }
        if (mounted) setState(() {});
        log("Pickup: using cached address=$addresspickup");
        return; // skip API calls entirely
      } catch (_) {
        // corrupted cache — fall through to API
      }
    }

    try {
      String? formattedAddress;
      String? nearbyPlaceName; // from Places Nearby Search (same as map_screen)
      String? sublocality;
      String? locality; // city
      String? state; // administrative_area_level_1

      // Step 1: Nearby Search — use rank=distance so the closest place is always first
      final nearbyUrl =
          'https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=$latitude,$longitude&rankby=distance&key=${Config.mapkey}';
      final nearbyResponse = await http.get(Uri.parse(nearbyUrl));
      if (nearbyResponse.statusCode == 200) {
        final nearbyData = jsonDecode(nearbyResponse.body);
        if (nearbyData['status'] == 'OK' &&
            nearbyData['results'] != null &&
            (nearbyData['results'] as List).isNotEmpty) {
          final places = nearbyData['results'] as List;
          for (var place in places) {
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
              break;
            }
          }
        }
      }

      // Step 2: Geocoding API for sublocality/locality and formatted address
      final geocodeUrl =
          'https://maps.googleapis.com/maps/api/geocode/json?latlng=$latitude,$longitude&key=${Config.mapkey}';
      final geocodeResponse = await http.get(Uri.parse(geocodeUrl));

      String? establishmentName; // from geocoding address_components

      if (geocodeResponse.statusCode == 200) {
        final data = jsonDecode(geocodeResponse.body);
        if (data['status'] == 'OK' &&
            data['results'] != null &&
            (data['results'] as List).isNotEmpty) {
          final results = data['results'] as List;

          // Use the most specific result's formatted address
          formattedAddress = results[0]['formatted_address']?.toString();

          // Scan all results' components for establishment/sublocality/locality/state
          for (var result in results) {
            final components = result['address_components'] as List? ?? [];
            for (var component in components) {
              final types = component['types'] as List;
              final longName = component['long_name']?.toString() ?? '';
              if (longName.isEmpty) continue;

              if ((types.contains('establishment') ||
                      types.contains('point_of_interest') ||
                      types.contains('premise')) &&
                  !longName.contains('+')) {
                establishmentName ??= longName;
              } else if (types.contains('sublocality_level_1') ||
                  types.contains('sublocality')) {
                sublocality ??= longName;
              } else if (types.contains('locality')) {
                locality ??= longName;
              } else if (types.contains('administrative_area_level_1')) {
                state ??= longName;
              }
            }
            if (establishmentName != null && sublocality != null && locality != null) break;
          }
        }
      }

      // Build title: prefer geocoded establishment name, then nearby search, then sublocality, then city
      picktitle = establishmentName ?? nearbyPlaceName ?? sublocality ?? locality ?? '$latitude, $longitude';

      // Remove Plus Codes from title
      if (picktitle.contains('+')) {
        picktitle = sublocality ?? locality ?? '$latitude, $longitude';
      }

      // Build subtitle: always show area + city for context
      final subtitleParts = <String>[];
      if (sublocality != null && sublocality != picktitle) {
        subtitleParts.add(sublocality);
      }
      if (locality != null && locality != picktitle) {
        subtitleParts.add(locality);
      }
      // If subtitle is still empty, extract from formatted_address
      if (subtitleParts.isEmpty && formattedAddress != null) {
        // formatted_address is like "Building, Area, City, State, ZIP, Country"
        // Skip the first part (that's the title) and use the rest
        final parts = formattedAddress
            .replaceAll(RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]+,?\s*'), '')
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty && s != picktitle)
            .toList();
        // Take up to 2 parts for subtitle (area, city)
        if (parts.length > 1) {
          subtitleParts.addAll(parts.skip(1).take(2));
        } else if (parts.isNotEmpty) {
          subtitleParts.add(parts.first);
        }
      }
      // Last resort: just show city
      if (subtitleParts.isEmpty && locality != null) {
        subtitleParts.add(locality);
      }
      picksubtitle = subtitleParts.join(', ');

      // Build full address for the text field
      if (formattedAddress != null && formattedAddress.isNotEmpty) {
        // Use formatted_address but strip Plus Codes and country suffix
        final stripped = formattedAddress
            .replaceAll(RegExp(r'[A-Z0-9]{4}\+[A-Z0-9]+,?\s*'), '')
            .replaceAll(RegExp(r',?\s*India$'), '')
            .trim();
        // Only use stripped result if it has actual content
        if (stripped.isNotEmpty) {
          addresspickup = stripped;
        }
      }

      // Fallback: build from parts if formattedAddress was empty or all Plus Codes
      if (addresspickup == null || addresspickup.isEmpty) {
        final parts = <String>[
          if (nearbyPlaceName != null) nearbyPlaceName,
          if (sublocality != null) sublocality,
          if (locality != null) locality,
        ];
        if (parts.isNotEmpty) {
          addresspickup = parts.join(', ');
        }
      }

      // Last resort fallback: use device geocoder
      if (addresspickup == null || addresspickup.isEmpty) {
        try {
          final placemarks = await placemarkFromCoordinates(latitude, longitude);
          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            String name = p.name ?? '';
            if (name.contains('+')) name = p.street ?? p.subLocality ?? '';
            final parts = <String>[
              if (name.isNotEmpty) name,
              if (p.subLocality != null && p.subLocality!.isNotEmpty) p.subLocality!,
              if (p.locality != null && p.locality!.isNotEmpty) p.locality!,
            ];
            addresspickup = parts.isNotEmpty ? parts.join(', ') : null;
            sublocality ??= p.subLocality;
            locality ??= p.locality;
          }
        } catch (_) {}
      }

      // Absolute last resort — raw coords (not cached so it retries next time)
      if (addresspickup == null || addresspickup!.isEmpty) {
        log("Pickup: geocoding failed for $latitude,$longitude — skipping cache");
        picktitle = addresspickup ?? picktitle;
        if (mounted) setState(() {});
        return;
      }

      // picktitle = the full address string shown in the pickup field
      picktitle = addresspickup ?? picktitle;

      log("Pickup: address=$addresspickup, title=$picktitle, subtitle=$picksubtitle, city=$locality, state=$state");

      // Persist result so next open uses cached name (no more flickering names)
      await prefs.setString(cacheKey, jsonEncode({
        'title': picktitle,
        'subtitle': picksubtitle,
        'address': addresspickup,
      }));

      if (shouldSetText && !pickupManuallyCleared) {
        pickupcontroller.text = addresspickup;
      }
    } catch (e) {
      log("Google Geocoding API failed, falling back: $e");
      // Fallback to device geocoding
      await placemarkFromCoordinates(latitude, longitude)
          .then((List<Placemark> placemarks) {
        String name = placemarks.first.name ?? '';
        if (name.contains('+')) {
          name = placemarks.first.street ?? placemarks.first.subLocality ?? '';
        }
        final shortName = name.isNotEmpty ? name : (placemarks.first.subLocality ?? placemarks.first.locality ?? '$latitude, $longitude');
        final fallbackParts = <String>[
          if (placemarks.first.subLocality != null && placemarks.first.subLocality != shortName) placemarks.first.subLocality!,
          if (placemarks.first.locality != null && placemarks.first.locality != shortName) placemarks.first.locality!,
        ];
        picksubtitle = fallbackParts.join(', ');
        addresspickup =
            '$name, ${placemarks.first.subLocality ?? placemarks.first.locality}, ${placemarks.first.locality}';
        picktitle = addresspickup;
        if (shouldSetText && !pickupManuallyCleared) {
          pickupcontroller.text = addresspickup;
        }
      });
    }

    if (mounted) setState(() {});
  }

  bool destination = false;

  List destinationname = [];

  submitDataName() {
    destinationname = [];

    for (int a = 0; a < textfieldlist.length; a++) {
      if (textfieldlist[a].destinationcontroller.text.isNotEmpty) {
        destinationname.add(textfieldlist[a].destinationcontroller.text);
        textFieldindex = a;
      }
    }

    setState(() {});
  }

  int textFieldindex = 0;

  FocusNode focusNode1 = FocusNode();
  FocusNode focusNode2 = FocusNode();
  bool isSearchFieldFocused = false;
  Timer? _debounce;

  int selectedIndex = 0;

  var decodeUid;
  var userid;

  bool _prefetching = false;

  datagetfunction() async {
    if (_prefetching) return;
    _prefetching = true;
    if (mounted) setState(() {});

    try {
      final preferences = await SharedPreferences.getInstance();
      final uid = preferences.getString("userLogin");
      if (uid != null) {
        decodeUid = jsonDecode(uid);
        userid = decodeUid['id'];
        await previousHistoryController
            .getPreviousHistory(uid: userid.toString())
            .timeout(const Duration(seconds: 4), onTimeout: () => null);
      }
    } catch (_) {
      // Swallow errors — screen should still load
    } finally {
      _prefetching = false;
      if (mounted) setState(() {});
    }
  }

  ColorNotifier notifier = ColorNotifier();

  Widget _buildJourneyVisualizer() {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 16, left: 4, right: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: theamcolor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: theamcolor.withOpacity(0.35),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          ...List.generate(
            4,
            (_) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Container(
                width: 2,
                height: 7,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xff1F2937), width: 2.5),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return WillPopScope(
      onWillPop: () async {
        // Navigator.pop(context, RefreshData(true));
        pickupcontroller.clear();
        dropcontroller.clear();
        Get.offAll(BottomNavBarScreen(
          selectvihical: false,
        ));
        return false;
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: !notifier.isDark ? Colors.white : Colors.black,
            body: SafeArea(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        HapticFeedback.lightImpact();
                                        pickupcontroller.clear();
                                        dropcontroller.clear();
                                        Get.offAll(BottomNavBarScreen(
                                          selectvihical: false,
                                        ));
                                      },
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.08),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.arrow_back_ios_new_rounded,
                                          size: 18,
                                          color: Color(0xff111827),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Plan Your Ride".tr,
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: notifier.textColor,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        Text(
                                          "Enter your pickup & drop points".tr,
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            fontSize: 13,
                                            color: textGraycolore,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14, horizontal: 14),
                                decoration: BoxDecoration(
                                  color: notifier.containercolore,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.07),
                                      blurRadius: 16,
                                      spreadRadius: 0,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildJourneyVisualizer(),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 12,
                                      child: Padding(
                                        padding:
                                            const EdgeInsets.only(right: 4),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            TextFormField(
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                color: notifier.textColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              controller: pickupcontroller,
                                              focusNode: focusNode1,
                                              onTap: () {
                                                setState(() {
                                                  picanddrop = false;
                                                  uthertextfilde = false;
                                                });
                                                if (pickupcontroller
                                                        .text.isEmpty &&
                                                    !pickupManuallyCleared) {
                                                  fun().then((_) {
                                                    if (!pickupManuallyCleared) {
                                                      pickupcontroller.text =
                                                          addresspickup;
                                                      picktitle = addresspickup;
                                                    }
                                                  });
                                                }
                                              },
                                              onChanged: (value) {
                                                _debounce?.cancel();
                                                _debounce = Timer(
                                                  const Duration(milliseconds: 400),
                                                  () async {
                                                    await mapSuggestGetApiController
                                                        .mapApi(
                                                            suggestkey: value);
                                                    if (mounted) setState(() {});
                                                  },
                                                );
                                              },
                                              decoration: InputDecoration(
                                                filled: true,
                                                fillColor: notifier
                                                    .containergreaycolore,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 14,
                                                        vertical: 13),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide.none,
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide(
                                                      color: theamcolor,
                                                      width: 1.5),
                                                ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide.none,
                                                ),
                                                hintText:
                                                    "Where should we pick you up?".tr,
                                                hintStyle: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  color: textGraycolore,
                                                  fontSize: 13,
                                                ),
                                                suffixIcon:
                                                    currentLocationLoading
                                                        ? const Padding(
                                                            padding:
                                                                EdgeInsets.all(
                                                                    14),
                                                            child: SizedBox(
                                                              height: 15,
                                                              width: 15,
                                                              child:
                                                                  CircularProgressIndicator(
                                                                strokeWidth: 2,
                                                              ),
                                                            ),
                                                          )
                                                        : pickupcontroller
                                                                .text.isEmpty
                                                            ? IconButton(
                                                                onPressed:
                                                                    () async {
                                                                  setState(() {
                                                                    currentLocationLoading =
                                                                        true;
                                                                    pickupManuallyCleared =
                                                                        false;
                                                                  });
                                                                  await fun(bypassCache: true);
                                                                  setState(() {
                                                                    currentLocationLoading =
                                                                        false;
                                                                  });
                                                                },
                                                                icon: Icon(
                                                                  Icons
                                                                      .my_location_rounded,
                                                                  color:
                                                                      theamcolor,
                                                                  size: 20,
                                                                ),
                                                              )
                                                            : IconButton(
                                                                onPressed:
                                                                    () async {
                                                                  pickupcontroller
                                                                      .clear();
                                                                  setState(() {
                                                                    pickupManuallyCleared =
                                                                        false;
                                                                    currentLocationLoading =
                                                                        true;
                                                                  });
                                                                  await fun(bypassCache: true);
                                                                  setState(() {
                                                                    currentLocationLoading =
                                                                        false;
                                                                  });
                                                                },
                                                                icon: Icon(
                                                                  Icons.my_location_rounded,
                                                                  color: theamcolor,
                                                                  size: 20,
                                                                ),
                                                              ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            TextField(
                                              controller: dropcontroller,
                                              focusNode: focusNode2,
                                              onTap: () {
                                                setState(() {
                                                  picanddrop = true;
                                                  uthertextfilde = false;
                                                });
                                              },
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                color: notifier.textColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              onChanged: (value) {
                                                _debounce?.cancel();
                                                _debounce = Timer(
                                                  const Duration(milliseconds: 400),
                                                  () {
                                                    mapSuggestGetApiController
                                                        .mapApi(
                                                            suggestkey: value);
                                                  },
                                                );
                                              },
                                              decoration: InputDecoration(
                                                filled: true,
                                                fillColor: notifier
                                                    .containergreaycolore,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 14,
                                                        vertical: 13),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide.none,
                                                ),
                                                focusedBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide(
                                                      color: theamcolor,
                                                      width: 1.5),
                                                ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  borderSide: BorderSide.none,
                                                ),
                                                hintText: "Where do you want to go?".tr,
                                                hintStyle: TextStyle(
                                                  fontFamily:
                                                      AppFonts.fontFamily,
                                                  color: textGraycolore,
                                                  fontSize: 13,
                                                ),
                                                suffixIcon: dropcontroller
                                                        .text.isEmpty
                                                    ? null
                                                    : IconButton(
                                                        onPressed: () async {
                                                          await previousHistoryController
                                                              .getPreviousHistory(
                                                                  uid: userid
                                                                      .toString());
                                                          setState(() {
                                                            dropcontroller
                                                                .clear();
                                                          });
                                                        },
                                                        icon: Container(
                                                          width: 18,
                                                          height: 18,
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors.grey
                                                                .withOpacity(
                                                                    0.25),
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          child: const Icon(
                                                            Icons.close,
                                                            size: 12,
                                                            color: Color(
                                                                0xff6B7280),
                                                          ),
                                                        ),
                                                      ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              textfieldlist.isEmpty
                                  ? SizedBox()
                                  : ListView.builder(
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      padding: EdgeInsets.zero,
                                      shrinkWrap: true,
                                      itemCount: textfieldlist.length,
                                      itemBuilder: (context, index) {
                                        return Row(
                                          children: [
                                            Expanded(
                                              flex: 1,
                                              child: ListView.builder(
                                                padding: EdgeInsets.zero,
                                                clipBehavior: Clip.none,
                                                shrinkWrap: true,
                                                itemCount: 1,
                                                itemBuilder: (context, index) {
                                                  return Transform.translate(
                                                    offset:
                                                        const Offset(-5, -15),
                                                    child: Column(
                                                      children: [
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          height: 10,
                                                          width: 3,
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors.grey
                                                                .withOpacity(
                                                                    0.4),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        10),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          height: 10,
                                                          width: 3,
                                                          decoration:
                                                              BoxDecoration(
                                                            color: Colors.grey
                                                                .withOpacity(
                                                                    0.4),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        10),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          height: 15,
                                                          width: 15,
                                                          decoration: BoxDecoration(
                                                              color:
                                                                  Colors.white,
                                                              shape: BoxShape
                                                                  .circle,
                                                              border: Border.all(
                                                                  color: Colors
                                                                      .red,
                                                                  width: 4)),
                                                        ),
                                                        const SizedBox(
                                                          height: 4,
                                                        ),
                                                        Container(
                                                          height: 10,
                                                          width: 3,
                                                          decoration: BoxDecoration(
                                                              color: Colors.grey
                                                                  .withOpacity(
                                                                      0.4),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          10)),
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                            Expanded(
                                              flex: 8,
                                              child: Transform.translate(
                                                offset: const Offset(0, -7),
                                                child: textfieldlist[index],
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            InkWell(
                                              onTap: () {
                                                setState(() {
                                                  selectedIndex = index;
                                                });

                                                setState(() {
                                                  textfieldlist.removeAt(index);
                                                  destinationlat
                                                      .removeAt(index);
                                                  onlypass.removeAt(index);
                                                  droptitlelist.removeAt(index);
                                                });
                                              },
                                              child: Transform.translate(
                                                offset: const Offset(0, -9),
                                                child: Container(
                                                    height: 25,
                                                    width: 25,
                                                    decoration: BoxDecoration(
                                                        color: Colors.grey
                                                            .withOpacity(0.2),
                                                        shape: BoxShape.circle),
                                                    child: Padding(
                                                      padding:
                                                          EdgeInsets.all(4.0),
                                                      child: Image(
                                                        image: AssetImage(
                                                            "assets/close.png"),
                                                        height: 15,
                                                        color:
                                                            notifier.textColor,
                                                      ),
                                                    )),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                              // const SizedBox(
                              //   height: 20
                              // ),
                              // Pickup and Drop search suggestions moved to Recent Search section below

                              uthertextfilde == false
                                  ? const SizedBox()
                                  : GetBuilder<MapSuggestGetApiController>(
                                      builder: (mapSuggestGetApiController) {
                                      final dropModel =
                                          mapSuggestGetApiController
                                              .mapApiModel;
                                      final dropResults = dropModel?.results;
                                      if (mapSuggestGetApiController
                                          .isLoading) {
                                        return const SizedBox();
                                      }
                                      if (dropModel == null ||
                                          dropResults == null ||
                                          dropResults.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      return ListView.builder(
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        padding: EdgeInsets.zero,
                                        shrinkWrap: true,
                                        itemCount: dropResults.length,
                                        itemBuilder: (context, index) {
                                          final dropResult = dropResults[index];
                                          final dropLoc =
                                              dropResult.geometry?.location;
                                          return InkWell(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            onTap: () {
                                              if (dropLoc == null) return;
                                              setState(() {
                                                submitDataName();
                                                textfieldlist[textFieldindex]
                                                        .destinationcontroller
                                                        .text =
                                                    dropResult.name ?? '';
                                                destinationlat.add(PointLatLng(
                                                    dropLoc.lat ?? 0.0,
                                                    dropLoc.lng ?? 0.0));
                                                onlypass.add({
                                                  "lat": dropLoc.lat ?? 0.0,
                                                  "long": dropLoc.lng ?? 0.0
                                                });

                                                droptitlelist.add({
                                                  "title": dropResult.name,
                                                  "subt": dropResult
                                                      .formattedAddress
                                                });

                                                mapSuggestGetApiController
                                                    .mapApiModel?.results
                                                    ?.clear();
                                                if (pickupcontroller
                                                        .text.isNotEmpty &&
                                                    dropcontroller
                                                        .text.isNotEmpty &&
                                                    !_isNavigating) {
                                                  if (!_areCoordinatesReady()) return;
                                                  _showNavigatingOverlay();
                                                  driveridloader = false;
                                                  socket.close();
                                                  if (widget.bidding == "1") {
                                                    // Bidding flow: fetch calculate then navigate
                                                    calculateController
                                                        .calculateApi(
                                                            context: context,
                                                            uid: userid
                                                                .toString(),
                                                            mid: mid,
                                                            mrole: mroal,
                                                            pickup_lat_lon:
                                                                "${latitudepick},${longitudepick}",
                                                            drop_lat_lon:
                                                                "${latitudedrop},${longitudedrop}",
                                                            drop_lat_lon_list:
                                                                onlypass)
                                                        .then((value) {
                                                      dropprice = 0;
                                                      minimumfare = 0;
                                                      maximumfare = 0;
                                                      if (value == null ||
                                                          value["Result"] !=
                                                              true) {
                                                        _hideNavigatingOverlay();
                                                        _showErrorSnackbar(
                                                            (value?["message"] ?? "Could not calculate route").toString());
                                                        return;
                                                      }
                                                      amountresponse = "true";
                                                      dropprice =
                                                          value["drop_price"];
                                                      minimumfare =
                                                          value["vehicle"]
                                                              ["minimum_fare"];
                                                      maximumfare =
                                                          value["vehicle"]
                                                              ["maximum_fare"];
                                                      responsemessage =
                                                          value["message"];
                                                      tot_hour =
                                                          value["tot_hour"]
                                                              .toString();
                                                      tot_time =
                                                          value["tot_minute"]
                                                              .toString();
                                                      vehicle_id =
                                                          value["vehicle"]["id"]
                                                              .toString();
                                                      vihicalrice = double.parse(
                                                          value["drop_price"]
                                                              .toString());
                                                      totalkm = double.parse(
                                                          value["tot_km"]
                                                              .toString());
                                                      tot_secound = "0";
                                                      vihicalimage =
                                                          value["vehicle"]
                                                                  ["map_img"]
                                                              .toString();
                                                      vihicalname =
                                                          value["vehicle"]
                                                                  ["name"]
                                                              .toString();
                                                      Get.offAll(
                                                          BottomNavBarScreen(
                                                        selectvihical: false,
                                                      ));
                                                    });
                                                  } else {
                                                    // Non-bidding flow: fetch module_calculate first so
                                                    // HomeScreen renders the vehicle list immediately
                                                    // without showing PleaseWaitWidget.
                                                    modual_calculateController
                                                        .modualcalculateApi(
                                                            context: context,
                                                            uid: userid
                                                                .toString(),
                                                            mid: mid,
                                                            mrole: mroal,
                                                            pickup_lat_lon:
                                                                "${latitudepick},${longitudepick}",
                                                            drop_lat_lon:
                                                                "${latitudedrop},${longitudedrop}",
                                                            drop_lat_lon_list:
                                                                onlypass)
                                                        .then((value) {
                                                      if (value == null ||
                                                          value["Result"] !=
                                                              true) {
                                                        _hideNavigatingOverlay();
                                                        _showErrorSnackbar(
                                                            (value?["message"] ?? "Could not calculate route").toString());
                                                        return;
                                                      }
                                                      final caldriver =
                                                          modual_calculateController
                                                              .modualCalculateApiModel
                                                              ?.caldriver;
                                                      if (caldriver != null &&
                                                          caldriver
                                                              .isNotEmpty) {
                                                        totalkm = double.tryParse(
                                                                caldriver[0]
                                                                        .dropKm
                                                                        ?.toString() ??
                                                                    '') ??
                                                            totalkm;
                                                        tot_time = caldriver[0]
                                                                .dropTime
                                                                ?.toString() ??
                                                            tot_time;
                                                        tot_hour = caldriver[0]
                                                                .dropHour
                                                                ?.toString() ??
                                                            tot_hour;
                                                        tot_secound = "0";
                                                        vihicalname = caldriver[
                                                                    0]
                                                                .name
                                                                ?.toString() ??
                                                            vihicalname;
                                                        vihicalimage = caldriver[
                                                                    0]
                                                                .image
                                                                ?.toString() ??
                                                            vihicalimage;
                                                        vehicle_id = caldriver[
                                                                    0]
                                                                .id
                                                                ?.toString() ??
                                                            vehicle_id;
                                                      }
                                                      // Navigate only after data is ready —
                                                      // HomeScreen.isLoading will be false on first build.
                                                      if (context.mounted) {
                                                        Navigator.push(
                                                          context,
                                                          MaterialPageRoute(
                                                              builder: (context) => HomeScreen(
                                                                  latpic:
                                                                      latitudepick,
                                                                  longpic:
                                                                      longitudepick,
                                                                  latdrop:
                                                                      latitudedrop,
                                                                  longdrop:
                                                                      longitudedrop,
                                                                  destinationlat:
                                                                      destinationlat)),
                                                        );
                                                      }
                                                    });
                                                  }
                                                }
                                              });
                                            },
                                            child: Container(
                                              margin: const EdgeInsets.only(
                                                  bottom: 8),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 10),
                                              decoration: BoxDecoration(
                                                color: notifier
                                                    .containergreaycolore,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  Container(
                                                    width: 36,
                                                    height: 36,
                                                    decoration: BoxDecoration(
                                                      color: Colors.grey
                                                          .withOpacity(0.12),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                      Icons.location_on_rounded,
                                                      color: Colors.grey,
                                                      size: 18,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          dropResult.name ?? '',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: notifier
                                                                .textColor,
                                                            fontSize: 14,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          dropResult
                                                                  .formattedAddress ??
                                                              '',
                                                          maxLines: 2,
                                                          style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 12,
                                                            color:
                                                                textGraycolore,
                                                            height: 1.4,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    }),
                              if (!isSearchFieldFocused) ...[
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    _buildQuickFilterItem(
                                      icon:
                                          "assets/images/home_location_icon.png",
                                      title: "Home",
                                      isSelected: selectedFilterType == "home",
                                      onTap: () {
                                        setState(() {
                                          if (selectedFilterType == "home") {
                                            selectedFilterType = null;
                                          } else {
                                            selectedFilterType = "home";
                                          }
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    _buildQuickFilterItem(
                                      icon: "assets/images/office_icon.png",
                                      title: "Office",
                                      isSelected:
                                          selectedFilterType == "office",
                                      onTap: () {
                                        setState(() {
                                          if (selectedFilterType == "office") {
                                            selectedFilterType = null;
                                          } else {
                                            selectedFilterType = "office";
                                          }
                                        });
                                      },
                                    ),
                                    const SizedBox(width: 10),
                                    _buildQuickFilterItem(
                                      icon: "assets/images/select_map_icon.png",
                                      title: "Others",
                                      isSelected: selectedFilterType == "other",
                                      onTap: () {
                                        setState(() {
                                          if (selectedFilterType == "other") {
                                            selectedFilterType = null;
                                          } else {
                                            selectedFilterType = "other";
                                          }
                                        });
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                              ],
                              GestureDetector(
                                onTap: () {
                                  // Use pickup text field to decide — if
                                  // pickup is already filled, open map for drop.
                                  final String locationType =
                                      pickupcontroller.text.isNotEmpty
                                          ? "drop"
                                          : "pickup";
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          CustomLocationSelectScreen(
                                        bidding: widget.bidding,
                                        pagestate: widget.pagestate,
                                        locationType: locationType,
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        theamcolor.withOpacity(0.12),
                                        theamcolor.withOpacity(0.05),
                                      ],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    ),
                                    border: Border.all(
                                        color: theamcolor.withOpacity(0.35),
                                        width: 1.2),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: theamcolor.withOpacity(0.15),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.map_outlined,
                                          color: theamcolor,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Choose from map".tr,
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: notifier.textColor,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                            Text(
                                              pickupcontroller.text.isEmpty
                                                  ? "Tap to set your pickup point".tr
                                                  : "Tap to set your drop point".tr,
                                              style: TextStyle(
                                                fontFamily: AppFonts.fontFamily,
                                                fontSize: 12,
                                                color: textGraycolore,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: textGraycolore,
                                        size: 22,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              // Show "Search Results" when searching, "Recent Search" otherwise
                              GetBuilder<MapSuggestGetApiController>(
                                builder: (mapController) {
                                  final hasSearchResults = mapController
                                          .mapApiModel?.results?.isNotEmpty ??
                                      false;
                                  final isSearching = (picanddrop == false &&
                                          pickupcontroller.text.isNotEmpty) ||
                                      (picanddrop == true &&
                                          dropcontroller.text.isNotEmpty);
                                  String title = 'Places you\'ve been to';
                                  if (isSearching && hasSearchResults) {
                                    title = 'Matching places';
                                  } else if (selectedFilterType == 'home') {
                                    title = 'Your home';
                                  } else if (selectedFilterType == 'office') {
                                    title = 'Your office';
                                  } else if (selectedFilterType == 'other') {
                                    title = 'Other saved places';
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 3,
                                          height: 16,
                                          decoration: BoxDecoration(
                                            color: theamcolor,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          title,
                                          style: TextStyle(
                                            fontFamily: AppFonts.fontFamily,
                                            color: notifier.textColor,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              // Show search suggestions OR recent history
                              GetBuilder<MapSuggestGetApiController>(
                                builder: (mapController) {
                                  final searchResults =
                                      mapController.mapApiModel?.results;
                                  final hasSearchResults =
                                      searchResults?.isNotEmpty ?? false;
                                  final isSearching = (picanddrop == false &&
                                          pickupcontroller.text.isNotEmpty) ||
                                      (picanddrop == true &&
                                          dropcontroller.text.isNotEmpty);

                                  // Show search results when searching
                                  if (isSearching && hasSearchResults) {
                                    if (mapController.isLoading) {
                                      return const LocationShimmerLoader(
                                          itemCount: 3);
                                    }
                                    final screenContext = context;
                                    return ListView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      padding: EdgeInsets.zero,
                                      itemCount: searchResults!.length,
                                      itemBuilder: (_, index) {
                                        final result = searchResults[index];
                                        final loc = result.geometry?.location;
                                        return InkWell(
                                          onTap: () {
                                            if (loc == null) return;

                                            final isPickup =
                                                picanddrop == false;
                                            final shouldNavigate = isPickup
                                                ? dropcontroller.text.isNotEmpty
                                                : pickupcontroller
                                                    .text.isNotEmpty;

                                            mapController.suppressNextSearch =
                                                true;
                                            setState(() {
                                              if (isPickup) {
                                                pickupcontroller.text =
                                                    result.name ?? '';
                                                pickupManuallyCleared = false;
                                                latitudepick = loc.lat ?? 0.0;
                                                longitudepick = loc.lng ?? 0.0;
                                                picktitle = result.name ?? '';
                                                picksubtitle =
                                                    result.formattedAddress ??
                                                        '';
                                                addresspickup =
                                                    result.formattedAddress ??
                                                        result.name ??
                                                        '';
                                                focusNode1.unfocus();
                                              } else {
                                                dropcontroller.text =
                                                    result.name ?? '';
                                                latitudedrop = loc.lat ?? 0.0;
                                                longitudedrop = loc.lng ?? 0.0;
                                                droptitle = result.name ?? '';
                                                dropsubtitle =
                                                    result.formattedAddress ??
                                                        '';
                                                focusNode2.unfocus();
                                              }
                                            });
                                            mapController.mapApiModel = null;
                                            mapController.update();

                                            if (shouldNavigate &&
                                                !_isNavigating) {
                                              if (currentLocationLoading) {
                                                Future.doWhile(() async {
                                                  await Future.delayed(const Duration(milliseconds: 300));
                                                  if (!mounted) return false;
                                                  if (!currentLocationLoading) {
                                                    if (_areCoordinatesReady()) {
                                                      _triggerRideSearch(screenContext);
                                                    }
                                                    return false;
                                                  }
                                                  return true;
                                                });
                                              } else {
                                                _triggerRideSearch(screenContext);
                                              }
                                            }
                                          },
                                          child: Container(
                                            margin: const EdgeInsets.only(
                                                bottom: 8),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 10),
                                            decoration: BoxDecoration(
                                              color:
                                                  notifier.containergreaycolore,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Container(
                                                  width: 36,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color: theamcolor
                                                        .withOpacity(0.1),
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons.location_on_rounded,
                                                    color: theamcolor,
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        result.name ?? '',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: notifier
                                                              .textColor,
                                                          fontSize: 14,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        result.formattedAddress ??
                                                            '',
                                                        maxLines: 2,
                                                        style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 12,
                                                          color: textGraycolore,
                                                          height: 1.4,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const Icon(
                                                  Icons.north_west_rounded,
                                                  size: 16,
                                                  color: Color(0xffD1D5DB),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  }

                                  // Show recent history when not searching
                                  return Obx(() {
                                    if (previousHistoryController
                                        .isLoading.value) {
                                      return const LocationShimmerLoader(
                                          itemCount: 3);
                                    }
                                    // Filter history list based on selected filter type
                                    final filteredList = selectedFilterType ==
                                            null
                                        ? previousHistoryController.historyList
                                        : previousHistoryController.historyList
                                            .where((item) =>
                                                item.type.toLowerCase() ==
                                                selectedFilterType)
                                            .toList();
                                    if (filteredList.isEmpty) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 48, horizontal: 24),
                                        child: Center(
                                          child: Column(
                                            children: [
                                              Icon(
                                                Icons.history_rounded,
                                                size: 72,
                                                color: Colors.grey
                                                    .withOpacity(0.3),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                selectedFilterType == null
                                                    ? 'No trips yet'
                                                    : selectedFilterType == 'other'
                                                        ? 'No other places saved'
                                                        : 'No ${selectedFilterType} saved',
                                                style: TextStyle(
                                                  fontFamily: AppFonts.fontFamily,
                                                  color: notifier.textColor,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                selectedFilterType == null
                                                    ? 'Complete a ride and it will show up here'
                                                    : 'Save a ${selectedFilterType == 'other' ? 'place' : selectedFilterType} to see it here',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontFamily: AppFonts.fontFamily,
                                                  color: textGraycolore,
                                                  fontSize: 14,
                                                  height: 1.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }
                                    return ListView.separated(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: filteredList.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final data = filteredList[index];
                                        return InkWell(
                                          onTap: () {
                                            final shouldNavigate =
                                                pickupcontroller
                                                    .text.isNotEmpty;
                                            final dropLat =
                                                double.tryParse(data.dropLat) ??
                                                    0.0;
                                            final dropLng =
                                                double.tryParse(data.dropLon) ??
                                                    0.0;

                                            mapController.suppressNextSearch =
                                                true;
                                            setState(() {
                                              dropcontroller.text =
                                                  "${data.subtitle}&!${data.dropAddress}";
                                              latitudedrop = dropLat;
                                              longitudedrop = dropLng;
                                              droptitle = data.subtitle;
                                              dropsubtitle = data.dropAddress;
                                              focusNode2.unfocus();
                                            });
                                            // Clear search results so UI doesn't show "Matching places"
                                            mapController.mapApiModel = null;
                                            mapController.update();

                                            if (shouldNavigate &&
                                                !_isNavigating) {
                                              if (currentLocationLoading) {
                                                // Pickup still resolving — wait for it then navigate
                                                Future.doWhile(() async {
                                                  await Future.delayed(const Duration(milliseconds: 300));
                                                  if (!mounted) return false;
                                                  if (!currentLocationLoading) {
                                                    if (_areCoordinatesReady()) {
                                                      _triggerRideSearch(context);
                                                    }
                                                    return false;
                                                  }
                                                  return true;
                                                });
                                                return;
                                              }
                                              if (!_areCoordinatesReady()) return;
                                              _showNavigatingOverlay();
                                              driveridloader = false;
                                              socket.close();

                                              if (widget.bidding == "1") {
                                                calculateController
                                                    .calculateApi(
                                                  context: context,
                                                  uid: userid.toString(),
                                                  mid: mid,
                                                  mrole: mroal,
                                                  pickup_lat_lon:
                                                      "${latitudepick},${longitudepick}",
                                                  drop_lat_lon:
                                                      "${latitudedrop},${longitudedrop}",
                                                  drop_lat_lon_list: onlypass,
                                                )
                                                    .then((value) {
                                                  dropprice = 0;
                                                  minimumfare = 0;
                                                  maximumfare = 0;
                                                  if (value["Result"] == true) {
                                                    amountresponse = "true";
                                                    dropprice =
                                                        value["drop_price"];
                                                    minimumfare =
                                                        value["vehicle"]
                                                            ["minimum_fare"];
                                                    maximumfare =
                                                        value["vehicle"]
                                                            ["maximum_fare"];
                                                    responsemessage =
                                                        value["message"];
                                                    tot_hour = value["tot_hour"]
                                                        .toString();
                                                    tot_time =
                                                        value["tot_minute"]
                                                            .toString();
                                                    vehicle_id =
                                                        value["vehicle"]["id"]
                                                            .toString();
                                                    vihicalrice = double.parse(
                                                        value["drop_price"]
                                                            .toString());
                                                    totalkm = double.parse(
                                                        value["tot_km"]
                                                            .toString());
                                                    tot_secound = "0";
                                                    vihicalimage =
                                                        value["vehicle"]
                                                                ["map_img"]
                                                            .toString();
                                                    vihicalname =
                                                        value["vehicle"]["name"]
                                                            .toString();
                                                  } else {
                                                    amountresponse = "false";
                                                  }
                                                  Get.offAll(BottomNavBarScreen(
                                                      selectvihical: false));
                                                });
                                              } else if (widget.pagestate ==
                                                  true) {
                                                Navigator.pop(
                                                    context, RefreshData(true));
                                              } else {
                                                modual_calculateController
                                                    .modualcalculateApi(
                                                  context: context,
                                                  uid: userid.toString(),
                                                  mid: mid,
                                                  mrole: mroal,
                                                  pickup_lat_lon:
                                                      "${latitudepick},${longitudepick}",
                                                  drop_lat_lon:
                                                      "${latitudedrop},${longitudedrop}",
                                                  drop_lat_lon_list: onlypass,
                                                )
                                                    .then((value) {
                                                  if (value == null ||
                                                      value["Result"] != true) {
                                                    _hideNavigatingOverlay();
                                                    _showErrorSnackbar(
                                                        (value?["message"] ?? "Could not calculate route").toString());
                                                    return;
                                                  }
                                                  final model =
                                                      modual_calculateController
                                                          .modualCalculateApiModel;
                                                  if (model == null ||
                                                      model.caldriver == null ||
                                                      model
                                                          .caldriver!.isEmpty) {
                                                    _hideNavigatingOverlay();
                                                    return;
                                                  }
                                                  totalkm = double.parse(model
                                                          .caldriver![0].dropKm
                                                          ?.toString() ??
                                                      "0");
                                                  tot_time = model.caldriver![0]
                                                          .dropTime
                                                          ?.toString() ??
                                                      "0";
                                                  tot_hour = model.caldriver![0]
                                                          .dropHour
                                                          ?.toString() ??
                                                      "0";
                                                  tot_secound = "0";
                                                  vihicalname = model
                                                          .caldriver![0].name
                                                          ?.toString() ??
                                                      "";
                                                  vihicalimage = model
                                                          .caldriver![0].image
                                                          ?.toString() ??
                                                      "";
                                                  vehicle_id = model
                                                          .caldriver![0].id
                                                          ?.toString() ??
                                                      "";
                                                  if (context.mounted) {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) =>
                                                            HomeScreen(
                                                          latpic: latitudepick,
                                                          longpic:
                                                              longitudepick,
                                                          latdrop: latitudedrop,
                                                          longdrop:
                                                              longitudedrop,
                                                          destinationlat:
                                                              destinationlat,
                                                        ),
                                                      ),
                                                    );
                                                  }
                                                });
                                              }
                                            }
                                          },
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 10),
                                            decoration: BoxDecoration(
                                              color:
                                                  notifier.containergreaycolore,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: LocationTile(data: data),
                                          ),
                                        );
                                      },
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Loading overlay — shown while module_calculate is in-flight
          if (_isNavigating)
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 36,
                            height: 36,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(theamcolor),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Looking for rides near you…',
                            style: TextStyle(
                              fontFamily: AppFonts.fontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xff1F2937),
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickFilterItem({
    required String icon,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? theamcolor
                : notifier.containercolore,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? theamcolor
                  : Colors.grey.withOpacity(0.2),
              width: 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: theamcolor.withOpacity(0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                icon,
                height: 20,
                color: isSelected ? Colors.white : textGraycolore,
              ),
              const SizedBox(width: 7),
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : notifier.textColor,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddQuickItem({required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: DottedBorder(
          color: const Color(0xffD1D5DB),
          strokeWidth: 1.5,
          dashPattern: const [6, 4],
          borderType: BorderType.RRect,
          radius: const Radius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xffF9FAFB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Image.asset(
                //   "assets/images/add_icon.png",
                //   height: 20,
                // ),
                Icon(Icons.map, size: 20),
                const SizedBox(width: 8),
                Text(
                  "Others",
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xff111827),
                    height: 1.02,
                    letterSpacing: -0.55,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickFilterChip({
    required IconData icon,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? theamcolor.withOpacity(0.1)
              : const Color(0xffF3F4F6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theamcolor : const Color(0xffE5E7EB),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? theamcolor : const Color(0xff6B7280),
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? theamcolor : const Color(0xff111827),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddQuickChip({required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: DottedBorder(
        color: const Color(0xffD1D5DB),
        strokeWidth: 1.5,
        dashPattern: const [4, 3],
        borderType: BorderType.RRect,
        radius: const Radius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xffF9FAFB),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 18,
                color: const Color(0xff6B7280),
              ),
              const SizedBox(width: 6),
              Text(
                "Add",
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xff111827),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddLocationBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: notifier.containercolore,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return _AddLocationBottomSheetContent(
          userId: userid?.toString() ?? '',
          onLocationAdded: () {
            previousHistoryController.getPreviousHistory(
                uid: userid.toString());
            setState(() {});
          },
        );
      },
    );
  }
  void _triggerRideSearch(BuildContext screenContext) {
    // _areCoordinatesReady now also enforces the 100 km service-area cap
    // and pops the out-of-service bottom sheet on its own, so a single
    // guard call covers both the missing-coords and too-far-drop cases.
    if (!_areCoordinatesReady()) return;
    debugPrint('🟠 [CancelRetry] _triggerRideSearch ENTER '
        'pick=$latitudepick,$longitudepick drop=$latitudedrop,$longitudedrop '
        'bidding=${widget.bidding} pagestate=${widget.pagestate}');
    _showNavigatingOverlay();
    driveridloader = false;
    socket.close();

    if (widget.bidding == "1") {
      calculateController
          .calculateApi(
        context: screenContext,
        uid: userid.toString(),
        mid: mid,
        mrole: mroal,
        pickup_lat_lon: "${latitudepick},${longitudepick}",
        drop_lat_lon: "${latitudedrop},${longitudedrop}",
        drop_lat_lon_list: onlypass,
      )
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
        Get.offAll(BottomNavBarScreen(selectvihical: false));
      });
    } else if (widget.pagestate == true) {
      Navigator.pop(screenContext, RefreshData(true));
    } else {
      modual_calculateController
          .modualcalculateApi(
        context: screenContext,
        uid: userid.toString(),
        mid: mid,
        mrole: mroal,
        pickup_lat_lon: "${latitudepick},${longitudepick}",
        drop_lat_lon: "${latitudedrop},${longitudedrop}",
        drop_lat_lon_list: onlypass,
      )
          .then((value) {
        if (value == null || value["Result"] != true) {
          _hideNavigatingOverlay();
          _showErrorSnackbar(
              (value?["message"] ?? "Could not calculate route").toString());
          return;
        }
        final model = modual_calculateController.modualCalculateApiModel;
        if (model == null ||
            model.caldriver == null ||
            model.caldriver!.isEmpty) {
          _hideNavigatingOverlay();
          return;
        }
        totalkm = double.parse(model.caldriver![0].dropKm?.toString() ?? "0");
        tot_time = model.caldriver![0].dropTime?.toString() ?? "0";
        tot_hour = model.caldriver![0].dropHour?.toString() ?? "0";
        tot_secound = "0";
        vihicalname = model.caldriver![0].name?.toString() ?? "";
        vihicalimage = model.caldriver![0].image?.toString() ?? "";
        vehicle_id = model.caldriver![0].id?.toString() ?? "";
        // Hide the overlay BEFORE navigating so PickupDropPoint doesn't sit
        // underneath the pushed screens with _isNavigating=true. Otherwise,
        // if the user returns to this screen (back button, or a rootNavigator
        // pushAndRemoveUntil that lands here), they see a permanently stuck
        // "Looking for rides near you…" loader.
        _hideNavigatingOverlay();
        debugPrint('🟠 [CancelRetry] _triggerRideSearch: pushing HomeScreen '
            '(caldrivers=${model.caldriver!.length} mounted=${screenContext.mounted})');
        if (screenContext.mounted) {
          Navigator.push(
            screenContext,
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
      });
    }
  }
}


bool uthertextfilde = false;

class _AddLocationBottomSheetContent extends StatefulWidget {
  final String userId;
  final VoidCallback onLocationAdded;

  const _AddLocationBottomSheetContent({
    required this.userId,
    required this.onLocationAdded,
  });

  @override
  State<_AddLocationBottomSheetContent> createState() =>
      _AddLocationBottomSheetContentState();
}

class _AddLocationBottomSheetContentState
    extends State<_AddLocationBottomSheetContent> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _placeNameController = TextEditingController();
  final MapSuggestGetApiController _mapController =
      Get.put(MapSuggestGetApiController());
  final FavoritePlaceController _favController =
      Get.put(FavoritePlaceController());
  String _selectedType = 'other';
  bool _isSearching = false;
  Map<String, dynamic>? _selectedLocation;

  @override
  void dispose() {
    _searchController.dispose();
    _placeNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add New Place',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: notifier.textColor,
              height: 1.02,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 16),
          // Search field
          TextField(
            controller: _searchController,
            onChanged: (value) async {
              if (value.isNotEmpty) {
                setState(() => _isSearching = true);
                await _mapController.mapApi(suggestkey: value);
                setState(() => _isSearching = false);
              }
            },
            decoration: InputDecoration(
              hintText: 'Search for a location',
              hintStyle: TextStyle(
                fontFamily: AppFonts.fontFamily,
                color: Colors.grey,
                height: 1.02,
                letterSpacing: -0.55,
              ),
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              filled: true,
              fillColor: notifier.containergreaycolore,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Location type selector
          Text(
            'Save as',
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: notifier.textColor,
              height: 1.02,
              letterSpacing: -0.55,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildTypeButton('Home', Icons.home, 'home'),
              const SizedBox(width: 8),
              _buildTypeButton('Office', Icons.business, 'office'),
              const SizedBox(width: 8),
              _buildTypeButton('Other', Icons.location_on, 'other'),
            ],
          ),
          // Custom place name field for "Other" type
          if (_selectedType == 'other') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _placeNameController,
              decoration: InputDecoration(
                hintText: 'Enter place name (e.g., Gym, School)',
                hintStyle: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  color: Colors.grey,
                  fontSize: 14,
                ),
                prefixIcon:
                    const Icon(Icons.edit_location_alt, color: Colors.grey),
                filled: true,
                fillColor: notifier.containergreaycolore,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Selected location display
          if (_selectedLocation != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theamcolor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theamcolor),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: theamcolor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedLocation!['name'] ?? '',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: notifier.textColor,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _selectedLocation!['address'] ?? '',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 12,
                            color: Colors.grey,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Search results
          if (_isSearching)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else
            GetBuilder<MapSuggestGetApiController>(
              builder: (controller) {
                final results = controller.mapApiModel?.results ?? [];
                if (results.isEmpty && _searchController.text.isNotEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No locations found',
                      style: TextStyle(
                        fontFamily: AppFonts.fontFamily,
                        color: Colors.grey,
                        height: 1.02,
                        letterSpacing: -0.55,
                      ),
                    ),
                  );
                }
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.3,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final result = results[index];
                      final loc = result.geometry?.location;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.location_on_outlined,
                          color: notifier.textColor,
                        ),
                        title: Text(
                          result.name ?? '',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontWeight: FontWeight.w500,
                            color: notifier.textColor,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          result.formattedAddress ?? '',
                          style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 12,
                            color: Colors.grey,
                            height: 1.02,
                            letterSpacing: -0.55,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () {
                          setState(() {
                            _selectedLocation = {
                              'name': result.name,
                              'address': result.formattedAddress,
                              'lat': loc?.lat?.toString() ?? '',
                              'lng': loc?.lng?.toString() ?? '',
                            };
                            _searchController.text = result.name ?? '';
                            controller.mapApiModel?.results?.clear();
                          });
                        },
                      );
                    },
                  ),
                );
              },
            ),
          // Save button
          SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedLocation == null
                    ? null
                    : () async {
                        final success =
                            await _favController.addCustomerLocationStore(
                          cId: widget.userId,
                          subtitle: _selectedLocation!['name'] ?? '',
                          dropLon: _selectedLocation!['lng'] ?? '',
                          dropLat: _selectedLocation!['lat'] ?? '',
                          dropAddress: _selectedLocation!['address'] ?? '',
                          type: _selectedType,
                          placeName: _selectedType == 'other'
                              ? _placeNameController.text.trim()
                              : null,
                        );
                        if (success) {
                          widget.onLocationAdded();
                          Navigator.pop(context);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theamcolor,
                  disabledBackgroundColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Save Location',
                  style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.02,
                    letterSpacing: -0.55,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton(String label, IconData icon, String type) {
    final isSelected = _selectedType == type;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedType = type),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color:
                isSelected ? theamcolor.withOpacity(0.1) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? theamcolor : Colors.grey.shade300,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? theamcolor : Colors.grey,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? theamcolor : Colors.grey.shade700,
                  height: 1.02,
                  letterSpacing: -0.55,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

}



class DynamicWidget extends StatelessWidget {
  MapSuggestGetApiController mapSuggestGetApiController =
      Get.put(MapSuggestGetApiController());
  final TextEditingController destinationcontroller = TextEditingController();
  ColorNotifier notifier = ColorNotifier();
  DynamicWidget({super.key});
  @override
  Widget build(BuildContext context) {
    notifier = Provider.of<ColorNotifier>(context, listen: true);
    return Padding(
      padding: EdgeInsets.only(bottom: 8.0),
      child: TextFormField(
        style: TextStyle(
            fontFamily: AppFonts.fontFamily, color: notifier.textColor),
        controller: destinationcontroller,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return '';
          }
          return null;
        },
        onTap: () {
          uthertextfilde = true;
        },
        onChanged: (value) {
          mapSuggestGetApiController.mapApi(
              suggestkey: destinationcontroller.text);
        },
        decoration: InputDecoration(
          errorStyle: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 0.1),
          counterText: "",
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.pink),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: theamcolor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.4)),
          ),
          hintText: 'Add a stop'.tr,
          hintStyle: TextStyle(
              fontFamily: AppFonts.fontFamily, color: notifier.textColor),
        ),
      ),
    );
  }
}

Widget _quickItem({
  required String icon,
  required String title,
  required bool isFilled,
}) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isFilled ? const Color(0xffE5E7EB) : const Color(0xffF3F4F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFilled ? const Color(0xffD1D5DB) : const Color(0xffE5E7EB),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            icon,
            height: 20,
            color: notifier.textColor,
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: const Color(0xff111827),
              height: 1.02,
              letterSpacing: -0.55,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _addQuickItem() {
  return Expanded(
    child: DottedBorder(
      color: const Color(0xffD1D5DB),
      strokeWidth: 1.5,
      dashPattern: const [6, 4],
      borderType: BorderType.RRect,
      radius: const Radius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xffF9FAFB),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              "assets/images/add_icon.png",
              height: 20,
            ),
            const SizedBox(width: 8),
            Text(
              "Add",
              style: TextStyle(
                fontFamily: AppFonts.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: const Color(0xff111827),
                height: 1.02,
                letterSpacing: -0.55,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _recentSearchTile({
  required String title,
  required String subtitle,
  bool showTrailingIcon = false,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xffF9FAFB),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xffE5E7EB), width: 1),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(
          Icons.history_rounded,
          size: 22,
          color: Color(0xff6B7280),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xff111827),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: textGraycolore,
                ),
              ),
            ],
          ),
        ),
        if (showTrailingIcon) ...[
          const SizedBox(width: 8),
          Image.asset(
            'assets/images/office_icon.png',
            height: 20,
            width: 20,
          ),
        ],
      ],
    ),
  );
}
