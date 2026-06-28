// ignore_for_file: use_build_context_synchronously
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../common_code/config.dart';
import '../../common_code/dosti_active_banner.dart' show DostiActiveRideState;
import '../../common_code/socket_service.dart'
    show socket, ensureCustomerSocketConnected;
import '../../utills/app_fonts.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DostiLiveTrackScreen — customer-side live tracking for a dosti ride.
// UI mirrors DriverDetailScreen: draggable sheet, status/dist/ETA strip,
// driver card, OTP, nav-blue polyline with waypoints, 3D/2D toggle,
// smooth marker animation, MapPin.png driver icon.
// ─────────────────────────────────────────────────────────────────────────────

class DostiLiveTrackScreen extends StatefulWidget {
  final int rideId;
  final int bookingId;
  final int customerId;
  final String driverName;
  final String driverPhone;
  final String driverPhoto;      // profile photo — shown in the card
  final String vehicleImageUrl;  // vehicle image — used as the map marker icon
  // Vehicle type label from tbl_dosti_vehicle_types.name (e.g. "Bike",
  // "Car", "Auto"). Used to pick a bundled marker asset when the admin
  // hasn't uploaded a map_img for the type.
  final String vehicleTypeName;
  final String vehicle;
  final String otp;
  // Customer's boarding (pickup) point
  final double? pickupLat;
  final double? pickupLng;
  // Customer's alighting (drop) point
  final double? dropLat;
  final double? dropLng;
  // Intermediate waypoints along the shared route
  final List<LatLng> waypoints;
  final String pickupAddress;
  final String dropAddress;

  const DostiLiveTrackScreen({
    super.key,
    required this.rideId,
    required this.bookingId,
    required this.customerId,
    required this.driverName,
    required this.driverPhone,
    required this.driverPhoto,
    this.vehicleImageUrl = '',
    this.vehicleTypeName = '',
    required this.vehicle,
    required this.otp,
    this.pickupLat,
    this.pickupLng,
    this.dropLat,
    this.dropLng,
    this.waypoints = const [],
    this.pickupAddress = '',
    this.dropAddress = '',
  });

  @override
  State<DostiLiveTrackScreen> createState() => _DostiLiveTrackScreenState();
}

class _DostiLiveTrackScreenState extends State<DostiLiveTrackScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Map
  GoogleMapController? _mapCtrl;
  final Map<MarkerId, Marker> _markers = {};
  final Map<PolylineId, Polyline> _polylines = {};
  bool _userPanned = false;
  bool _is3DMode = false;

  // Driver position
  double? _driverLat;
  double? _driverLng;
  double _driverHeading = 0;

  // Smooth animation
  late AnimationController _animCtrl;
  Animation<double>? _latAnim;
  Animation<double>? _lngAnim;
  VoidCallback? _animListener;

  // Driver map icon — two sizes matching driver_detail_screen
  static const int _driverIconSize2D = 120;
  static const int _driverIconSize3D = 220;
  BitmapDescriptor? _driverIcon2D;
  BitmapDescriptor? _driverIcon3D;
  BitmapDescriptor? get _driverIcon => _is3DMode ? _driverIcon3D : _driverIcon2D;

  // ETA / distance
  String _etaText = '';
  String _distText = '';

  // Phase: 'pickup' | 'picked_up' | 'dropped'
  String _phase = 'pickup';

  // Co-passenger pending pickups — updated dynamically from API / socket
  List<LatLng> _dynamicWaypoints = [];

  // Periodic backend refresh — catches missed socket events
  Timer? _phaseRefreshTimer;

  // Waiting timer — starts when driver arrives at pickup
  bool _driverArrived = false;
  DateTime? _arrivedAt;
  Timer? _waitTimer;
  int _waitSeconds = 0;

  bool _polylineDrawing = false;

  // Route caching + trimming (matching driver_detail_screen)
  List<LatLng> _fullRoutePoints = [];
  int _routeNearestIndex = 0;
  String _routePhase = '';
  // Off-route detection
  int _offRouteStrikes = 0;
  static const int _offRouteStrikesRequired = 2;
  static const double _offRouteThresholdMeters = 60;
  bool _rerouteInFlight = false;
  DateTime? _lastRerouteTime; // 10s cooldown between reroutes
  Map<String, dynamic>? _fareFromSocket; // fare data from dosti_ride_completed event

  // Nav HUD state
  String _navManeuver    = '';
  String _navInstruction = '';
  double _navDistanceM   = 0.0;
  List<Map<String, dynamic>> _navSteps = [];

  // Kalman filter — smooths GPS noise (replicates native road-snap provider)
  static const double _kfQ = 200.0; // process noise — responsive
  static const double _kfR = 25.0;  // measurement noise (5m std-dev)²
  double? _kfLat;
  double? _kfLon;
  double _kfP = _kfR;
  DateTime? _kfLastAt;

  LatLng _kalmanFilter(double rawLat, double rawLon) {
    final now = DateTime.now();
    final dtSeconds = _kfLastAt != null
        ? now.difference(_kfLastAt!).inMilliseconds / 1000.0
        : 0.0;
    _kfLastAt = now;
    if (_kfLat == null) {
      _kfLat = rawLat;
      _kfLon = rawLon;
      _kfP = _kfR;
      return LatLng(rawLat, rawLon);
    }
    _kfP = _kfP + _kfQ * dtSeconds.clamp(0.0, 10.0);
    final K = _kfP / (_kfP + _kfR);
    _kfLat = _kfLat! + K * (rawLat - _kfLat!);
    _kfLon = _kfLon! + K * (rawLon - _kfLon!);
    _kfP = (1.0 - K) * _kfP;
    return LatLng(_kfLat!, _kfLon!);
  }

  /// Snap a position to the nearest point on the cached route (within 25m).
  LatLng _snapToRoute(double lat, double lng) {
    if (_fullRoutePoints.length < 2) return LatLng(lat, lng);
    double bestDist = double.infinity;
    double bestProjLat = lat, bestProjLng = lng;
    final start = (_routeNearestIndex - 3).clamp(0, _fullRoutePoints.length - 2);
    final end = (_routeNearestIndex + 20).clamp(0, _fullRoutePoints.length - 1);
    for (int i = start; i < end; i++) {
      final a = _fullRoutePoints[i];
      final b = _fullRoutePoints[i + 1];
      final dAB = _distanceMeter(a.latitude, a.longitude, b.latitude, b.longitude);
      if (dAB < 0.1) continue;
      final t = (((lat - a.latitude) * (b.latitude - a.latitude) +
                  (lng - a.longitude) * (b.longitude - a.longitude)) /
              (dAB * dAB / (111319.9 * 111319.9)))
          .clamp(0.0, 1.0);
      final pLat = a.latitude + t * (b.latitude - a.latitude);
      final pLng = a.longitude + t * (b.longitude - a.longitude);
      final d = _distanceMeter(lat, lng, pLat, pLng);
      if (d < bestDist) {
        bestDist = d;
        bestProjLat = pLat;
        bestProjLng = pLng;
        _routeNearestIndex = i;
      }
    }
    return bestDist < 25 ? LatLng(bestProjLat, bestProjLng) : LatLng(lat, lng);
  }

  // Camera follow — fit bounds ONCE per phase, then follow at constant zoom
  bool _hasFramedRoute = false;
  static const double _followZoom2D = 16.5;
  static const double _followZoom3D = 18.0;

  // Sheet
  final _sheetController = DraggableScrollableController();
  final _sheetVersion = ValueNotifier<int>(0);
  static const double _minSheetSize = 0.30;

  double get _currentSheetSize {
    try {
      return _sheetController.isAttached
          ? _sheetController.size
          : _minSheetSize;
    } catch (_) {
      return _minSheetSize;
    }
  }

  static const _orange = Color(0xFFF47024);
  static const _navBlue = Color(0xFF4285F4);
  static const _navBlueOutline = Color(0xFF1A56C4);

  @override
  void initState() {
    super.initState();
    DostiActiveRideState().liveScreenOpen = true;
    _dynamicWaypoints = List<LatLng>.from(widget.waypoints);
    WidgetsBinding.instance.addObserver(this);
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3800));
    _loadDriverIcon();
    _addStaticMarkers();
    // Draw pickup→drop route immediately so the map is never blank while
    // waiting for the driver's live position from the socket.
    _drawFallbackRoute();
    ensureCustomerSocketConnected().then((_) {
      if (mounted) _registerSocketListeners();
    });
    // Fetch current ride state from backend to catch any missed socket events
    _refreshFromBackend();
    // Periodic refresh every 30s as safety net for missed socket events
    _phaseRefreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _phase != 'dropped') _refreshFromBackend();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshFromBackend();
    }
  }

  @override
  void dispose() {
    DostiActiveRideState().liveScreenOpen = false;
    WidgetsBinding.instance.removeObserver(this);
    _phaseRefreshTimer?.cancel();
    _animCtrl.dispose();
    _sheetController.dispose();
    _waitTimer?.cancel();
    socket.off('dosti_driver_location');
    socket.off('dosti_driver_arriving');
    socket.off('dosti_passenger_boarded');
    socket.off('dosti_passenger_dropped');
    socket.off('dosti_ride_completed');
    super.dispose();
  }

  // ── Backend refresh (catches missed socket events + foreground resume) ───────

  Future<void> _refreshFromBackend() async {
    if (widget.customerId == 0) return;
    try {
      final uri = Uri.parse(
          '${Config.imageurl}dosti/active_ride?customer_id=${widget.customerId}');
      final response =
          await http.get(uri).timeout(const Duration(seconds: 10));
      if (!mounted || response.statusCode != 200) return;

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['Result'] != true) return;

      final ride = body['active_ride'] as Map<String, dynamic>?;
      if (ride == null) return;

      // Update ride phase from backend ride_status
      final rawStatus = ride['ride_status'];
      final backendStatus = (rawStatus != null && rawStatus.toString() != 'null')
          ? rawStatus.toString()
          : null;
      debugPrint('[DostiLive] backend ride_status=$backendStatus, current _phase=$_phase');
      if (backendStatus != null &&
          (backendStatus == 'picked_up' || backendStatus == 'in_progress') &&
          _phase == 'pickup') {
        setState(() {
          _phase = 'picked_up';
          _hasFramedRoute = false;
          _driverArrived = false;
        });
        _waitTimer?.cancel();
        _drawRoute(force: true);
      } else if (backendStatus == 'dropped' && _phase != 'dropped') {
        setState(() => _phase = 'dropped');
        _waitTimer?.cancel();
        _showDroppedDialog();
      }

      // Update co-passenger pending pickups from API
      final coPickupList = ride['co_passenger_pickups'] as List?;
      if (coPickupList != null) {
        final newWps = coPickupList
            .whereType<Map>()
            .map((w) {
              final lat = double.tryParse('${w['lat'] ?? ''}');
              final lng = double.tryParse('${w['lng'] ?? ''}');
              if (lat == null || lng == null) return null;
              return LatLng(lat, lng);
            })
            .whereType<LatLng>()
            .toList();
        if (newWps.length != _dynamicWaypoints.length) {
          _dynamicWaypoints = newWps;
          if (_driverLat != null) _drawRoute(force: true);
        }
      }

      // Seed waiting timer ONLY if driver has arrived at THIS customer's
      // pickup — not another passenger's stop. Check booking_id matches.
      if (_phase == 'pickup' && !_driverArrived) {
        final rideBookingId = ride['booking_id']?.toString();
        final arrivedAtStr = ride['arrived_at']?.toString();
        if (rideBookingId == widget.bookingId.toString() &&
            arrivedAtStr != null &&
            arrivedAtStr.isNotEmpty) {
          final arrivedAt = DateTime.tryParse(arrivedAtStr);
          if (arrivedAt != null) {
            final elapsed = DateTime.now().toUtc().difference(arrivedAt).inSeconds;
            setState(() {
              _driverArrived = true;
              _arrivedAt = arrivedAt.toLocal();
              _waitSeconds = elapsed.clamp(0, elapsed);
            });
            _waitTimer?.cancel();
            _waitTimer =
                Timer.periodic(const Duration(seconds: 1), (_) {
              if (!mounted) return;
              setState(() {
                _waitSeconds = DateTime.now()
                    .difference(_arrivedAt!)
                    .inSeconds;
              });
            });
          }
        }
      }
    } catch (_) {/* network error — silently ignore */}
  }

  // ── Network driver icon (vehicle photo from API) ────────────────────────────

  Future<void> _loadDriverIcon() async {
    // Always use the bundled bike/taxi marker for dosti rides. The admin's
    // upload to tbl_dosti_vehicle_types.map_img is often a vehicle photo
    // (not a clean icon), which downsizes to a smudgy blob at marker size.
    // Showing the local PNG for the vehicle type gives a consistent, clean
    // marker regardless of what's in the DB.
    await _loadAssetVehicleIcon();
  }

  Future<void> _loadAssetVehicleIcon() async {
    // Bundled clean map markers. assets/images/taxi.png is a wide photo of
    // multiple vehicles (not a marker) and bike.png is a chunky cartoon
    // illustration — vehicle_marker_car.png is the clean isometric car
    // icon shared with the driver app, which scales properly to 120px.
    final type = widget.vehicleTypeName.toLowerCase();
    String asset = 'assets/images/vehicle_marker_car.png';
    if (type.contains('bike') ||
        type.contains('motor') ||
        type.contains('scoot')) {
      asset = 'assets/images/bike.png';
    }

    try {
      final icon2D = BitmapDescriptor.fromBytes(
          await _loadAssetBytes(asset, _driverIconSize2D));
      final icon3D = BitmapDescriptor.fromBytes(
          await _loadAssetBytes(asset, _driverIconSize3D));
      if (!mounted) return;
      setState(() {
        _driverIcon2D = icon2D;
        _driverIcon3D = icon3D;
      });
      if (_driverLat != null) {
        _updateDriverMarker(_driverLat!, _driverLng!, _driverHeading);
      }
    } catch (_) {/* keep default blue marker */}
  }

  Future<Uint8List> _loadAssetBytes(String path, int size) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
        targetWidth: size, targetHeight: size);
    final frame = await codec.getNextFrame();
    return (await frame.image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
  }

  // ── Static markers ──────────────────────────────────────────────────────────

  Future<void> _addStaticMarkers() async {
    BitmapDescriptor pickupIcon;
    BitmapDescriptor dropIcon;

    try {
      final pickupBytes = await _loadAssetBytes('assets/pickup.png', 80);
      final dropBytes = await _loadAssetBytes('assets/drop.png', 80);
      pickupIcon = BitmapDescriptor.fromBytes(pickupBytes);
      dropIcon = BitmapDescriptor.fromBytes(dropBytes);
    } catch (_) {
      pickupIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
      dropIcon =
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    }

    if (!mounted) return;
    setState(() {
      if (widget.pickupLat != null && widget.pickupLng != null) {
        _markers[const MarkerId('pickup')] = Marker(
          markerId: const MarkerId('pickup'),
          position: LatLng(widget.pickupLat!, widget.pickupLng!),
          icon: pickupIcon,
          onTap: () => _showMarkerDialog(
              'Your Pickup', widget.pickupAddress, const Color(0xFF34C759)),
        );
      }
      if (widget.dropLat != null && widget.dropLng != null) {
        _markers[const MarkerId('drop')] = Marker(
          markerId: const MarkerId('drop'),
          position: LatLng(widget.dropLat!, widget.dropLng!),
          icon: dropIcon,
          onTap: () => _showMarkerDialog(
              'Your Drop', widget.dropAddress, Colors.red),
        );
      }
    });
  }

  /// Address dialog on marker tap — matches driver_detail_screen style.
  void _showMarkerDialog(String title, String address, Color color) {
    showDialog(
      barrierColor: Colors.transparent,
      context: context,
      builder: (ctx) => Dialog(
        alignment: const Alignment(0, -0.25),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: Theme.of(ctx).brightness == Brightness.dark
                ? const Color(0xFF1E1E1E)
                : Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(children: [
                Icon(Icons.circle, size: 10, color: color),
                const SizedBox(width: 8),
                Text(title,
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: color,
                    )),
              ]),
              const SizedBox(height: 6),
              Text(
                address.isNotEmpty ? address : '—',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppFonts.fontFamily,
                  fontSize: 13,
                  color: Theme.of(ctx).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Socket ──────────────────────────────────────────────────────────────────

  void _registerSocketListeners() {
    socket.off('dosti_driver_location');
    socket.on('dosti_driver_location', (data) {
      if (!mounted || data == null) return;
      if (data['ride_id']?.toString() != widget.rideId.toString()) return;

      final rawLat = double.tryParse('${data['latitude'] ?? ''}');
      final rawLng = double.tryParse('${data['longitude'] ?? ''}');
      final heading = double.tryParse('${data['heading'] ?? ''}') ?? 0;
      final eta = data['eta'];
      if (rawLat == null || rawLng == null) return;

      // ── Phase sync: catch missed boarding events ──────────────────
      // The backend sends destination_type='drop' once this customer is
      // picked up. If our local phase is still 'pickup', the boarding
      // socket event was missed — transition now.
      final destType = data['destination_type']?.toString();
      if (destType == 'drop' && _phase == 'pickup') {
        debugPrint('[DostiLive] Phase sync: boarding event was missed — transitioning to picked_up');
        HapticFeedback.mediumImpact();
        _waitTimer?.cancel();
        setState(() {
          _phase = 'picked_up';
          _hasFramedRoute = false;
          _driverArrived = false;
        });
        _sheetVersion.value++;
        _drawRoute(force: true);
      }

      // Kalman filter → road-snap (replicates native RoadSnappedLocationProvider)
      final filtered = _kalmanFilter(rawLat, rawLng);
      final snapped = _snapToRoute(filtered.latitude, filtered.longitude);

      // Use backend's per-customer ETA. Mirrors the driver app's
      // map_ride_screen.dart V_Driver_Location handler so both apps consume the
      // same backend value with the same zero-ish filter — when backend reports
      // "0 m" / "0 min" we keep the last non-zero value instead of overwriting.
      if (eta is Map) {
        final etaText = eta['eta_text']?.toString();
        final distText = eta['distance_text']?.toString();
        final distKm = eta['distance_km']?.toString();
        final resolvedDist =
            (distText != null && distText.isNotEmpty && !_isZeroish(distText))
                ? distText
                : (distKm != null && distKm.isNotEmpty && !_isZeroish(distKm)
                    ? '$distKm km'
                    : null);
        setState(() {
          if (etaText != null && etaText.isNotEmpty && !_isZeroish(etaText)) {
            _etaText = etaText;
          }
          if (resolvedDist != null && !_isZeroish(resolvedDist)) {
            _distText = resolvedDist;
          }
        });
      } else {
        // Fallback: local Haversine to phase-appropriate destination.
        // Same zero-ish filter applied so a transient 0 m / < 1 min cannot
        // overwrite a real value already received from the backend.
        final destLat = _phase == 'picked_up' ? widget.dropLat : widget.pickupLat;
        final destLng = _phase == 'picked_up' ? widget.dropLng : widget.pickupLng;
        if (destLat != null && destLng != null) {
          final distM = _distanceMeter(
              snapped.latitude, snapped.longitude, destLat, destLng);
          final distStr = distM >= 1000
              ? '${(distM / 1000).toStringAsFixed(1)} km'
              : '${distM.round()} m';
          final etaSecs = (distM / (25000 / 3600)).round();
          final etaMin = etaSecs ~/ 60;
          final etaStr = etaMin < 1 ? '< 1 min' : '$etaMin mins';
          setState(() {
            if (!_isZeroish(distStr)) _distText = distStr;
            if (!_isZeroish(etaStr)) _etaText = etaStr;
          });
        }
      }

      // If the backend kept reporting "0 min" since this screen opened, the
      // zero filter above leaves `_etaText` empty and the UI renders "—".
      // Derive an ETA from the destination distance with floor "< 1 min" so
      // the tile shows a sensible value and matches the driver app, which
      // always renders ≥ 1 min via its own _isZeroish filter.
      if (_etaText.isEmpty) {
        final destLat = _phase == 'picked_up' ? widget.dropLat : widget.pickupLat;
        final destLng = _phase == 'picked_up' ? widget.dropLng : widget.pickupLng;
        if (destLat != null && destLng != null) {
          final distM = _distanceMeter(
              snapped.latitude, snapped.longitude, destLat, destLng);
          final etaSecs = (distM / (25000 / 3600)).round();
          final etaMin = etaSecs ~/ 60;
          final derivedEta = etaMin < 1 ? '< 1 min' : '$etaMin mins';
          if (!_isZeroish(derivedEta)) {
            setState(() => _etaText = derivedEta);
          }
        }
      }
      _animateDriverTo(snapped.latitude, snapped.longitude, heading);
    });

    socket.off('dosti_passenger_boarded');
    socket.on('dosti_passenger_boarded', (data) {
      if (!mounted || data == null) return;
      if (data['booking_id']?.toString() == widget.bookingId.toString()) {
        HapticFeedback.mediumImpact();
        _waitTimer?.cancel();
        setState(() {
          _phase = 'picked_up';
          _hasFramedRoute = false;
          _driverArrived = false;
        });
        _sheetVersion.value++;
        _drawRoute(force: true);
      }
    });

    socket.off('dosti_passenger_dropped');
    socket.on('dosti_passenger_dropped', (data) {
      if (!mounted || data == null) return;
      if (data['booking_id']?.toString() == widget.bookingId.toString()) {
        HapticFeedback.heavyImpact();
        // Capture fare data from the socket event
        final fare = data['fare'];
        if (fare is Map) {
          _fareFromSocket = Map<String, dynamic>.from(fare);
        }
        setState(() => _phase = 'dropped');
        _waitTimer?.cancel();
        _sheetVersion.value++;
        _showDroppedDialog();
      }
    });

    // Ride completed — carries fare data from backend
    socket.off('dosti_ride_completed');
    socket.on('dosti_ride_completed', (data) {
      if (!mounted || data == null) return;
      if (_phase == 'dropped') return; // already handled by passenger_dropped
      HapticFeedback.heavyImpact();
      setState(() => _phase = 'dropped');
      _waitTimer?.cancel();
      _sheetVersion.value++;
      // Pass fare data from socket to invoice
      _fareFromSocket = Map<String, dynamic>.from(data as Map);
      _showDroppedDialog();
    });

    socket.off('dosti_driver_arriving');
    socket.on('dosti_driver_arriving', (data) {
      if (!mounted || data == null) return;
      if (data['booking_id']?.toString() != widget.bookingId.toString()) return;
      HapticFeedback.mediumImpact();
      // Use arrived_at from socket payload if present (keeps timer in sync with backend)
      final arrivedAtStr = data['arrived_at']?.toString();
      final arrivedAt = arrivedAtStr != null
          ? DateTime.tryParse(arrivedAtStr)?.toLocal()
          : null;
      _startWaitTimer(arrivedAt: arrivedAt);
      _sheetVersion.value++;
    });
  }

  void _startWaitTimer({DateTime? arrivedAt}) {
    if (_driverArrived) return;
    final at = arrivedAt ?? DateTime.now();
    setState(() {
      _driverArrived = true;
      _arrivedAt = at;
      _waitSeconds = DateTime.now().difference(at).inSeconds.clamp(0, 86400);
    });
    _waitTimer?.cancel();
    _waitTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _waitSeconds = DateTime.now().difference(_arrivedAt!).inSeconds;
      });
    });
  }

  String _formatWaitTime(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  // ── Driver marker animation ─────────────────────────────────────────────────

  void _animateDriverTo(double lat, double lng, double heading) {
    final fromLat = _driverLat ?? lat;
    final fromLng = _driverLng ?? lng;
    final isFirst = _driverLat == null;

    _latAnim = Tween<double>(begin: fromLat, end: lat)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.linear));
    _lngAnim = Tween<double>(begin: fromLng, end: lng)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.linear));

    // Remove old listener before adding new one to prevent accumulation
    if (_animListener != null) _animCtrl.removeListener(_animListener!);
    _animListener = () {
      if (!mounted) return;
      final curLat = _latAnim?.value ?? lat;
      final curLng = _lngAnim?.value ?? lng;
      _updateDriverMarker(curLat, curLng, heading);
      // Per-frame polyline trimming — retract the route behind the driver
      _trimRouteBehindDriver(curLat, curLng);
    };
    _animCtrl.addListener(_animListener!);
    _animCtrl.forward(from: 0);

    setState(() {
      _driverLat = lat;
      _driverLng = lng;
      _driverHeading = heading;
    });

    // Draw route: first time, or off-route detection triggers reroute
    if (isFirst) {
      _drawRoute(force: true);
    } else {
      _drawRoute();
    }

    if (!_userPanned) {
      if (!_hasFramedRoute) {
        _fitInitialBounds(lat, lng);
      } else if (_is3DMode) {
        _followDriverCamera3D(lat, lng, heading);
      } else {
        _mapCtrl?.animateCamera(
            CameraUpdate.newLatLngZoom(LatLng(lat, lng), _followZoom2D));
      }
    }

    if (isFirst) _sheetVersion.value++;
  }

  void _updateDriverMarker(double lat, double lng, double heading) {
    if (!mounted) return;
    const id = MarkerId('driver');
    setState(() {
      _markers[id] = Marker(
        markerId: id,
        position: LatLng(lat, lng),
        rotation: heading,
        icon: _driverIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        anchor: const Offset(0.5, 0.5),
        flat: true,
        infoWindow:
            InfoWindow(title: widget.driverName, snippet: widget.vehicle),
      );
    });
  }

  // ── Route drawing (matching driver_detail_screen) ───────────────────────────

  /// Draws a static pickup→drop route immediately on screen open so the map
  /// is never blank while waiting for the first driver socket event.
  /// Replaced by a live driver→pickup→drop route once position is known.
  Future<void> _drawFallbackRoute() async {
    final pLat = widget.pickupLat;
    final pLng = widget.pickupLng;
    final dLat = widget.dropLat;
    final dLng = widget.dropLng;
    if (pLat == null || pLng == null || dLat == null || dLng == null) return;
    if (!mounted) return;

    List<LatLng> pts = [];
    try {
      final waypointStr = _dynamicWaypoints.isNotEmpty
          ? '&waypoints=${_dynamicWaypoints.map((w) => '${w.latitude},${w.longitude}').join('|')}'
          : '';
      final url = 'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=$pLat,$pLng'
          '&destination=$dLat,$dLng'
          '$waypointStr'
          '&mode=driving'
          '&key=${Config.mapkey}';
      final resp = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (!mounted) return;
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final decoder = PolylinePoints();
          for (final leg in (routes[0]['legs'] as List? ?? [])) {
            for (final step in ((leg as Map)['steps'] as List? ?? [])) {
              final enc = (step as Map)['polyline']?['points'] as String? ?? '';
              if (enc.isNotEmpty) {
                pts.addAll(decoder.decodePolyline(enc).map((p) => LatLng(p.latitude, p.longitude)));
              }
            }
          }
        }
      }
    } catch (_) {}

    if (!mounted || pts.isEmpty) return;
    // Only write if driver position hasn't arrived yet (would have already drawn a better route)
    if (_fullRoutePoints.isEmpty) {
      _fullRoutePoints = List<LatLng>.from(pts);
      _routeNearestIndex = 0;
      _writeNavPolyline(pts);
      _fitInitialBounds(pLat, pLng);
    }
  }

  /// Manages when to fetch a new route vs reuse the cached one.
  /// Only re-fetches from Directions API when:
  ///   - no route is cached yet, or
  ///   - caller explicitly forced (phase change), or
  ///   - driver is confirmed off-route (2+ consecutive strikes > 60m).
  void _drawRoute({bool force = false}) {
    if (_driverLat == null) return;

    final String desiredPhase = _phase == 'picked_up' ? 'drop' : 'pickup';

    // Phase transition — clear cached route
    if (_fullRoutePoints.isNotEmpty && _routePhase != desiredPhase) {
      _fullRoutePoints = [];
      _routeNearestIndex = 0;
      _offRouteStrikes = 0;
      _hasFramedRoute = false;
      _polylines.remove(const PolylineId('route'));
      _polylines.remove(const PolylineId('route_outline'));
    }

    // Skip refetches while driver is on the cached polyline
    if (!force && _fullRoutePoints.isNotEmpty) {
      final offMeters = _perpDistanceToRoute(_driverLat!, _driverLng!);
      if (offMeters < _offRouteThresholdMeters) {
        _offRouteStrikes = 0;
        return;
      }
      _offRouteStrikes++;
      if (_offRouteStrikes < _offRouteStrikesRequired) return;
      if (_rerouteInFlight) return;
      // 10s cooldown — prevent GPS flicker from spamming API
      if (_lastRerouteTime != null &&
          DateTime.now().difference(_lastRerouteTime!) <
              const Duration(seconds: 10)) {
        return;
      }
      debugPrint('[route] off-route ${offMeters.toStringAsFixed(0)}m — rerouting');
      _offRouteStrikes = 0;
    }

    _rerouteInFlight = true;
    _routePhase = desiredPhase;
    _lastRerouteTime = DateTime.now();
    _fetchRoute();
  }

  Future<void> _fetchRoute() async {
    if (_driverLat == null || _polylineDrawing) {
      _rerouteInFlight = false;
      return;
    }

    final originLat = _driverLat!;
    final originLng = _driverLng!;

    // Always route to the final drop — show the full journey
    final destLat = widget.dropLat;
    final destLng = widget.dropLng;
    if (destLat == null || destLng == null) {
      _rerouteInFlight = false;
      return;
    }

    // Build waypoints: pickup (if not yet picked up) + co-passenger pending pickups
    final allWaypoints = <String>[];
    if (_phase != 'picked_up' && widget.pickupLat != null && widget.pickupLng != null) {
      allWaypoints.add('${widget.pickupLat},${widget.pickupLng}');
    }
    for (final w in _dynamicWaypoints) {
      allWaypoints.add('${w.latitude},${w.longitude}');
    }
    final waypointStr = allWaypoints.isNotEmpty
        ? '&waypoints=${allWaypoints.join('|')}'
        : '';

    _polylineDrawing = true;
    List<LatLng> pts = [];
    List<Map<String, dynamic>> parsedNavSteps = [];

    // ── Routes API (primary) — polyline + maneuver steps ─────────────────
    try {
      final intermediates = <Map<String, dynamic>>[];
      if (_phase != 'picked_up' && widget.pickupLat != null && widget.pickupLng != null) {
        intermediates.add({'location': {'latLng': {'latitude': widget.pickupLat, 'longitude': widget.pickupLng}}});
      }
      for (final w in _dynamicWaypoints) {
        intermediates.add({'location': {'latLng': {'latitude': w.latitude, 'longitude': w.longitude}}});
      }

      final routesBody = jsonEncode({
        'origin': {'location': {'latLng': {'latitude': originLat, 'longitude': originLng}}},
        'destination': {'location': {'latLng': {'latitude': destLat, 'longitude': destLng}}},
        if (intermediates.isNotEmpty) 'intermediates': intermediates,
        'travelMode': 'DRIVE',
        'polylineQuality': 'HIGH_QUALITY',
        'polylineEncoding': 'ENCODED_POLYLINE',
        'languageCode': 'en-US',
      });
      final routesResp = await http.post(
        Uri.parse('https://routes.googleapis.com/directions/v2:computeRoutes'),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': Config.mapkey,
          'X-Goog-FieldMask': 'routes.polyline.encodedPolyline,routes.legs.steps.navigationInstruction,routes.legs.steps.startLocation,routes.legs.steps.distanceMeters',
        },
        body: routesBody,
      ).timeout(const Duration(seconds: 15));

      if (mounted && routesResp.statusCode == 200) {
        final rData = jsonDecode(routesResp.body) as Map<String, dynamic>;
        final rRoutes = rData['routes'] as List?;
        if (rRoutes != null && rRoutes.isNotEmpty) {
          final rRoute = rRoutes[0] as Map<String, dynamic>;
          final enc = rRoute['polyline']?['encodedPolyline'] as String? ?? '';
          if (enc.isNotEmpty) {
            final decoded = PolylinePoints().decodePolyline(enc);
            pts = decoded.map((p) => LatLng(p.latitude, p.longitude)).toList();

            // Parse maneuver steps
            final legs = rRoute['legs'] as List? ?? [];
            for (final leg in legs) {
              final steps = (leg as Map<String, dynamic>)['steps'] as List? ?? [];
              for (final step in steps) {
                final s = step as Map<String, dynamic>;
                final nav = s['navigationInstruction'] as Map<String, dynamic>?;
                if (nav == null) continue;
                final maneuver = nav['maneuver'] as String? ?? '';
                if (maneuver.isEmpty) continue;
                final startLoc = s['startLocation'] as Map<String, dynamic>?;
                final ll = startLoc?['latLng'] as Map<String, dynamic>?;
                if (ll == null) continue;
                final sLat = (ll['latitude'] as num?)?.toDouble() ?? 0.0;
                final sLng = (ll['longitude'] as num?)?.toDouble() ?? 0.0;
                if (sLat == 0.0 && sLng == 0.0) continue;
                int nearestIdx = 0;
                double nearestDist = double.infinity;
                for (int ci = 0; ci < pts.length; ci++) {
                  final d = _distanceMeter(sLat, sLng, pts[ci].latitude, pts[ci].longitude);
                  if (d < nearestDist) { nearestDist = d; nearestIdx = ci; }
                }
                parsedNavSteps.add({
                  'lat': sLat, 'lng': sLng,
                  'maneuver': maneuver,
                  'instructions': nav['instructions'] as String? ?? maneuver,
                  'distanceMeters': (s['distanceMeters'] as num?)?.toDouble() ?? 0.0,
                  'polylineIndex': nearestIdx,
                });
              }
            }
            debugPrint('✅ Routes API: ${pts.length} pts, ${parsedNavSteps.length} steps');
          }
        }
      }
    } catch (e) {
      debugPrint('DostiLiveTrack Routes API error: $e');
    }

    // ── Directions API fallback ───────────────────────────────────────────
    if (!mounted) { _polylineDrawing = false; _rerouteInFlight = false; return; }
    if (pts.isEmpty) {
      try {
        final url = 'https://maps.googleapis.com/maps/api/directions/json'
            '?origin=$originLat,$originLng'
            '&destination=$destLat,$destLng'
            '$waypointStr'
            '&mode=driving'
            '&key=${Config.mapkey}';
        final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
        if (mounted && response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final routes = data['routes'] as List?;
          if (routes != null && routes.isNotEmpty) {
            final legs = (routes[0]['legs'] as List?) ?? [];
            final decoder = PolylinePoints();
            for (final leg in legs) {
              final steps = ((leg as Map<String, dynamic>)['steps'] as List?) ?? [];
              for (final step in steps) {
                final enc = (step as Map<String, dynamic>)['polyline']?['points'] as String? ?? '';
                if (enc.isNotEmpty) {
                  final decoded = decoder.decodePolyline(enc);
                  pts.addAll(decoded.map((p) => LatLng(p.latitude, p.longitude)));
                }
              }
            }
            debugPrint('✅ Directions API fallback: ${pts.length} pts');
          }
        }
      } catch (e) {
        debugPrint('DostiLiveTrack Directions API error: $e');
      }
    }

    if (!mounted) { _polylineDrawing = false; _rerouteInFlight = false; return; }
    if (pts.isNotEmpty) {
      _fullRoutePoints = List<LatLng>.from(pts);
      _offRouteStrikes = 0;
      if (parsedNavSteps.isNotEmpty) {
        setState(() => _navSteps = parsedNavSteps);
      }
      // Full scan to find where the driver actually is on the new route —
      // the route fetch is async so the driver may have moved since the
      // request was made. Without this, _routeNearestIndex stays 0 and
      // _trimRouteBehindDriver's search window (±40 pts from 0) misses
      // the driver, leaving a gap between the icon and the polyline start.
      if (_driverLat != null) {
        double bestD = double.infinity;
        int bestI = 0;
        for (int i = 0; i < pts.length - 1; i++) {
          final d = _distanceMeter(_driverLat!, _driverLng!, pts[i].latitude, pts[i].longitude);
          if (d < bestD) { bestD = d; bestI = i; }
        }
        _routeNearestIndex = bestI;
        _trimRouteBehindDriver(_driverLat!, _driverLng!);
        _updateNavHud(_driverLat!, _driverLng!);
      } else {
        _routeNearestIndex = 0;
        _writeNavPolyline(pts);
      }
      if (!_hasFramedRoute && _driverLat != null) {
        _fitInitialBounds(_driverLat!, _driverLng!);
      }
    }
    _polylineDrawing = false;
    _rerouteInFlight = false;
  }

  void _writeNavPolyline(List<LatLng> pts) {
    if (pts.length < 2) return;
    setState(() {
      _polylines[const PolylineId('route_outline')] = Polyline(
        polylineId: const PolylineId('route_outline'),
        points: pts,
        color: _navBlueOutline,
        width: 12,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        zIndex: 0,
      );
      _polylines[const PolylineId('route')] = Polyline(
        polylineId: const PolylineId('route'),
        points: pts,
        color: _navBlue,
        width: 10,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        zIndex: 1,
      );
    });
  }

  // ── Per-frame route trimming (matching driver_detail_screen) ───────────────

  /// Trims the cached polyline so the segment behind the driver disappears.
  /// Uses projection onto the nearest segment (not raw GPS) so the polyline
  /// always starts on the road — replicates native NavigationView trimming.
  void _trimRouteBehindDriver(double lat, double lng) {
    if (_fullRoutePoints.length < 2) return;

    double bestDist = double.infinity;
    int bestIdx = _routeNearestIndex;
    double bestProjLat = lat, bestProjLng = lng;

    final searchStart = (_routeNearestIndex - 2).clamp(0, _fullRoutePoints.length - 2);
    final searchEnd = (_routeNearestIndex + 40).clamp(0, _fullRoutePoints.length - 1);
    for (int i = searchStart; i < searchEnd; i++) {
      final a = _fullRoutePoints[i];
      final b = _fullRoutePoints[i + 1];
      final dAB = _distanceMeter(a.latitude, a.longitude, b.latitude, b.longitude);
      if (dAB < 0.1) continue;
      final t = (((lat - a.latitude) * (b.latitude - a.latitude) +
                  (lng - a.longitude) * (b.longitude - a.longitude)) /
              (dAB * dAB / (111319.9 * 111319.9)))
          .clamp(0.0, 1.0);
      final pLat = a.latitude + t * (b.latitude - a.latitude);
      final pLng = a.longitude + t * (b.longitude - a.longitude);
      final d = _distanceMeter(lat, lng, pLat, pLng);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
        bestProjLat = pLat;
        bestProjLng = pLng;
      }
    }
    _routeNearestIndex = bestIdx;

    if (bestIdx >= 0 && bestIdx < _fullRoutePoints.length - 1) {
      final trimmed = <LatLng>[LatLng(bestProjLat, bestProjLng)]
        ..addAll(_fullRoutePoints.sublist(bestIdx + 1));
      _writeNavPolyline(trimmed);
    }
    _updateNavHud(lat, lng);
  }

  void _updateNavHud(double lat, double lng) {
    if (_navSteps.isEmpty || !mounted) return;
    String maneuver = '';
    String instruction = '';
    double distM = 0.0;
    for (final step in _navSteps) {
      final polyIdx = step['polylineIndex'] as int;
      if (polyIdx < _routeNearestIndex) continue;
      final m = (step['maneuver'] as String).toLowerCase();
      if (m == 'depart' || m == 'arrive') continue;
      maneuver    = step['maneuver'] as String;
      instruction = step['instructions'] as String? ?? maneuver;
      distM = _distanceMeter(lat, lng, step['lat'] as double, step['lng'] as double);
      break;
    }
    setState(() {
      _navManeuver    = maneuver;
      _navInstruction = instruction;
      _navDistanceM   = distM;
    });
  }

  void _showNavStepsSheet() {
    final steps = _navSteps.where((s) {
      final m = (s['maneuver'] as String).toLowerCase();
      if (m == 'depart' || m == 'arrive' || m == 'straight' || m == 'name_change') return false;
      return (s['polylineIndex'] as int) >= _routeNearestIndex;
    }).toList();
    if (steps.isEmpty) return;

    const bg = Color(0xFF1A1A2E);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (_, scrollCtrl) => Container(
          decoration: const BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white70, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text('Turn-by-Turn',
                        style: TextStyle(
                          fontFamily: AppFonts.fontFamily,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        )),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: steps.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: Colors.white12),
                  itemBuilder: (_, i) {
                    final step = steps[i];
                    final maneuver = step['maneuver'] as String;
                    final instruction = step['instructions'] as String? ?? maneuver;
                    final distM = _distanceMeter(
                      _driverLat ?? 0, _driverLng ?? 0,
                      step['lat'] as double, step['lng'] as double,
                    );
                    final iconBg = _ltNavBannerBgColor(maneuver);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
                      leading: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
                        child: Icon(_ltNavBannerIcon(maneuver), color: Colors.white, size: 22),
                      ),
                      title: Text(instruction,
                          style: const TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      trailing: distM > 0
                          ? Text(_ltNavFmtDist(distM),
                              style: const TextStyle(
                                fontFamily: AppFonts.fontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white54,
                              ))
                          : null,
                      onTap: () {
                        Navigator.pop(context);
                        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(
                          LatLng(step['lat'] as double, step['lng'] as double), 17));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Perpendicular distance from a point to the cached route polyline.
  double _perpDistanceToRoute(double lat, double lng) {
    if (_fullRoutePoints.length < 2) return double.infinity;
    double best = double.infinity;
    final start = (_routeNearestIndex - 2).clamp(0, _fullRoutePoints.length - 2);
    final end = (_routeNearestIndex + 10).clamp(0, _fullRoutePoints.length - 1);
    for (int i = start; i < end; i++) {
      final a = _fullRoutePoints[i];
      final b = _fullRoutePoints[i + 1];
      final d = _pointToSegmentDist(lat, lng,
          a.latitude, a.longitude, b.latitude, b.longitude);
      if (d < best) best = d;
    }
    return best;
  }

  /// Distance from point P to line segment AB in meters.
  double _pointToSegmentDist(double pLat, double pLng,
      double aLat, double aLng, double bLat, double bLng) {
    final dAB = _distanceMeter(aLat, aLng, bLat, bLng);
    if (dAB < 0.1) return _distanceMeter(pLat, pLng, aLat, aLng);
    // Project P onto AB
    final t = (((pLat - aLat) * (bLat - aLat) + (pLng - aLng) * (bLng - aLng)) /
            (dAB * dAB / (111319.9 * 111319.9)))
        .clamp(0.0, 1.0);
    final projLat = aLat + t * (bLat - aLat);
    final projLng = aLng + t * (bLng - aLng);
    return _distanceMeter(pLat, pLng, projLat, projLng);
  }

  // ── Camera helpers ──────────────────────────────────────────────────────────

  void _fitInitialBounds(double driverLat, double driverLng) {
    if (_mapCtrl == null) return;
    final destLat =
        _phase == 'picked_up' ? widget.dropLat : widget.pickupLat;
    final destLng =
        _phase == 'picked_up' ? widget.dropLng : widget.pickupLng;

    final pts = [LatLng(driverLat, driverLng)];
    if (destLat != null && destLng != null) pts.add(LatLng(destLat, destLng));

    if (pts.length == 1) {
      _mapCtrl!.animateCamera(
          CameraUpdate.newLatLngZoom(pts.first, _followZoom2D));
    } else {
      double minLat =
          pts.map((p) => p.latitude).reduce((a, b) => a < b ? a : b);
      double maxLat =
          pts.map((p) => p.latitude).reduce((a, b) => a > b ? a : b);
      double minLng =
          pts.map((p) => p.longitude).reduce((a, b) => a < b ? a : b);
      double maxLng =
          pts.map((p) => p.longitude).reduce((a, b) => a > b ? a : b);
      double latM =
          ((maxLat - minLat) * 0.12).clamp(0.002, double.infinity);
      double lngM =
          ((maxLng - minLng) * 0.12).clamp(0.002, double.infinity);
      try {
        _mapCtrl!.animateCamera(CameraUpdate.newLatLngBounds(
          LatLngBounds(
              southwest: LatLng(minLat - latM, minLng - lngM),
              northeast: LatLng(maxLat + latM, maxLng + lngM)),
          40,
        ));
      } catch (_) {}
    }
    _hasFramedRoute = true;
  }

  void _fitBounds(List<LatLng> pts) {
    if (pts.isEmpty || _mapCtrl == null) return;
    double minLat = pts.map((p) => p.latitude).reduce(math.min);
    double maxLat = pts.map((p) => p.latitude).reduce(math.max);
    double minLng = pts.map((p) => p.longitude).reduce(math.min);
    double maxLng = pts.map((p) => p.longitude).reduce(math.max);
    final latM = ((maxLat - minLat) * 0.12).clamp(0.002, double.infinity);
    final lngM = ((maxLng - minLng) * 0.12).clamp(0.002, double.infinity);
    try {
      _mapCtrl!.animateCamera(CameraUpdate.newLatLngBounds(
        LatLngBounds(
            southwest: LatLng(minLat - latM, minLng - lngM),
            northeast: LatLng(maxLat + latM, maxLng + lngM)),
        40,
      ));
    } catch (_) {}
  }

  void _followDriverCamera3D(double lat, double lng, double heading) {
    _mapCtrl?.moveCamera(CameraUpdate.newCameraPosition(CameraPosition(
      target: LatLng(lat, lng),
      zoom: _followZoom3D,
      bearing: heading,
      tilt: 60,
    )));
  }

  void _enterNavView() {
    if (_mapCtrl == null || !mounted) return;
    setState(() {
      _is3DMode = true;
      _userPanned = false;
    });
    if (_driverLat != null) {
      _mapCtrl!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
        target: LatLng(_driverLat!, _driverLng!),
        zoom: _followZoom3D,
        bearing: _driverHeading,
        tilt: 60,
      )));
    }
  }

  void _exitNavView() {
    if (_mapCtrl == null || !mounted) return;
    setState(() {
      _is3DMode = false;
      _userPanned = false;
    });
    try {
      _mapCtrl!.setMapStyle(null);
    } catch (_) {}
    if (_driverLat != null) {
      _mapCtrl!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
        target: LatLng(_driverLat!, _driverLng!),
        zoom: _followZoom2D,
        bearing: 0,
        tilt: 0,
      )));
    }
  }

  void _recenterCamera() {
    if (_mapCtrl == null || !mounted) return;
    setState(() => _userPanned = false);
    if (_is3DMode && _driverLat != null) {
      _mapCtrl!.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
        target: LatLng(_driverLat!, _driverLng!),
        zoom: _followZoom3D,
        bearing: _driverHeading,
        tilt: 60,
      )));
    } else {
      _hasFramedRoute = false;
      if (_driverLat != null) _fitInitialBounds(_driverLat!, _driverLng!);
    }
  }

  double _distanceMeter(
      double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  bool _isZeroish(String? value) {
    if (value == null) return true;
    final v = value.trim();
    if (v.isEmpty) return true;
    final numericOnly = v.replaceAll(RegExp(r'[a-zA-Z ]'), '');
    final asNum = double.tryParse(numericOnly);
    if (asNum != null && asNum == 0) return true;
    return v == '0' || v == '0.0' || v == '0 km' || v == '0 min';
  }

  // ── Actions ─────────────────────────────────────────────────────────────────

  Future<void> _callDriver() async {
    if (widget.driverPhone.isEmpty) return;
    final uri = Uri.parse('tel:${widget.driverPhone}');
    if (await canLaunchUrl(uri)) launchUrl(uri);
  }

  Future<void> _callSos() async {
    final uri = Uri.parse('tel:${Config.sosSupportNumber}');
    if (await canLaunchUrl(uri)) launchUrl(uri);
  }

  void _showDroppedDialog() {
    _fetchAndShowInvoice();
  }

  Future<void> _fetchAndShowInvoice() async {
    // Use fare data from socket event if available, otherwise fetch from API
    Map<String, dynamic> fareData = _fareFromSocket ?? {};
    if (fareData.isEmpty) {
      try {
        final uri = Uri.parse(
            '${Config.imageurl}dosti/ride_invoice?booking_id=${widget.bookingId}');
        final response =
            await http.get(uri).timeout(const Duration(seconds: 10));
        if (response.statusCode == 200) {
          final body = jsonDecode(response.body) as Map<String, dynamic>;
          if (body['Result'] == true) {
            fareData = (body['invoice'] as Map<String, dynamic>?) ??
                (body['ride_data'] as Map<String, dynamic>?) ??
                body;
          }
        }
      } catch (_) {}
    }

    if (!mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final textMuted = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    final cardBg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    const accentColor = Color(0xFFF47024);
    const currency = '₹';

    final rideFare = double.tryParse('${fareData['ride_fare'] ?? fareData['total_fare'] ?? 0}') ?? 0;
    final pickupOffer = double.tryParse('${fareData['pickup_offer'] ?? 0}') ?? 0;
    final totalFare = double.tryParse('${fareData['total_fare'] ?? 0}') ?? (rideFare + pickupOffer);
    final seats = int.tryParse('${fareData['seats'] ?? 0}') ?? 0;
    final pricePerSeat = double.tryParse('${fareData['price_per_seat'] ?? 0}') ?? 0;
    final distance = fareData['distance']?.toString() ?? '';
    final duration = fareData['duration']?.toString() ?? '';
    final paymentMode = fareData['payment_mode']?.toString() ?? 'Cash';

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xFF34C759), size: 56),
                const SizedBox(height: 12),
                Text('Dropped Off!',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 22, fontWeight: FontWeight.w800,
                      color: textPrimary, letterSpacing: -0.5,
                    )),
                const SizedBox(height: 4),
                Text('Thank you for riding with Dosti!',
                    style: TextStyle(
                      fontFamily: AppFonts.fontFamily,
                      fontSize: 13, color: textMuted,
                    )),
                if (distance.isNotEmpty || duration.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [if (distance.isNotEmpty) distance, if (duration.isNotEmpty) duration].join(' · '),
                    style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 12, color: textMuted),
                  ),
                ],
                const SizedBox(height: 20),

                // Route
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                  ),
                  child: Column(children: [
                    _invoiceRow(Icons.trip_origin, const Color(0xFF34C759),
                        widget.pickupAddress, textPrimary),
                    Padding(
                      padding: const EdgeInsets.only(left: 11),
                      child: Align(alignment: Alignment.centerLeft,
                          child: Container(width: 1.5, height: 20, color: Colors.grey.shade300)),
                    ),
                    _invoiceRow(Icons.location_on_rounded, Colors.red,
                        widget.dropAddress, textPrimary),
                  ]),
                ),

                if (totalFare > 0) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
                    ),
                    child: Column(children: [
                      if (seats > 0 && pricePerSeat > 0)
                        _fareRow('$seats seat${seats > 1 ? 's' : ''} × $currency${pricePerSeat.toStringAsFixed(0)}/seat',
                            '$currency${rideFare.toStringAsFixed(2)}', textPrimary, textMuted),
                      if (pickupOffer > 0)
                        _fareRow('Door Pickup', '$currency${pickupOffer.toStringAsFixed(2)}', textPrimary, textMuted),
                      if (rideFare > 0 || pickupOffer > 0)
                        Divider(color: isDark ? Colors.white12 : Colors.grey.shade200, height: 20),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text('Amount to Pay', style: TextStyle(
                          fontFamily: AppFonts.fontFamily, fontSize: 16,
                          fontWeight: FontWeight.w800, color: textPrimary,
                        )),
                        Text('$currency${totalFare.toStringAsFixed(2)}', style: TextStyle(
                          fontFamily: AppFonts.fontFamily, fontSize: 20,
                          fontWeight: FontWeight.w900, color: accentColor,
                        )),
                      ]),
                      const SizedBox(height: 8),
                      Row(children: [
                        Icon(Icons.payment_rounded, size: 16, color: textMuted),
                        const SizedBox(width: 6),
                        Text(paymentMode, style: TextStyle(
                          fontFamily: AppFonts.fontFamily, fontSize: 12, color: textMuted,
                        )),
                      ]),
                    ]),
                  ),
                ],

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);    // close sheet
                      Navigator.pop(context); // go home
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Done', style: TextStyle(
                      fontFamily: AppFonts.fontFamily, fontSize: 16, fontWeight: FontWeight.w700,
                    )),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _invoiceRow(IconData icon, Color color, String text, Color textColor) {
    return Row(children: [
      Icon(icon, size: 22, color: color),
      const SizedBox(width: 10),
      Expanded(child: Text(text.isNotEmpty ? text : '—',
          maxLines: 2, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 13,
              fontWeight: FontWeight.w600, color: textColor))),
    ]);
  }

  Widget _fareRow(String label, String value, Color textPrimary, Color textMuted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 13, color: textMuted)),
        Text(value, style: TextStyle(fontFamily: AppFonts.fontFamily, fontSize: 13,
            fontWeight: FontWeight.w600, color: textPrimary)),
      ]),
    );
  }

  LatLng get _initialTarget {
    if (widget.pickupLat != null)
      return LatLng(widget.pickupLat!, widget.pickupLng!);
    if (widget.dropLat != null) return LatLng(widget.dropLat!, widget.dropLng!);
    return const LatLng(17.385, 78.486);
  }

  // ── Build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1A1A1C) : Colors.white;
    final cardBg = isDark ? const Color(0xFF2C2C2E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF111827);
    final textMuted = isDark ? Colors.white38 : Colors.grey[500]!;
    final divColor =
        isDark ? Colors.white.withOpacity(0.07) : Colors.grey.shade100;

    final Color statusColor;
    final String statusLabel;
    final IconData statusIcon;
    if (_phase == 'dropped') {
      statusColor = const Color(0xFF34C759);
      statusLabel = 'Dropped off';
      statusIcon = Icons.where_to_vote_rounded;
    } else if (_phase == 'picked_up') {
      statusColor = const Color(0xFF276EF1);
      statusLabel = 'Ride in progress';
      statusIcon = Icons.directions_car_rounded;
    } else if (_driverArrived) {
      statusColor = const Color(0xFF16A34A);
      statusLabel = 'Driver arrived';
      statusIcon = Icons.place_rounded;
    } else if (_driverLat == null) {
      statusColor = const Color(0xFF6366F1);
      statusLabel = 'Locating driver…';
      statusIcon = Icons.radar_rounded;
    } else {
      statusColor = const Color(0xFF6366F1);
      statusLabel = 'Driver on the way';
      statusIcon = Icons.navigation_rounded;
    }

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // ── Map ────────────────────────────────────────────────────────
          Listener(
            onPointerDown: (_) {
              if (!_userPanned) setState(() => _userPanned = true);
            },
            child: GoogleMap(
              key: const ValueKey('dosti_live_map'),
              initialCameraPosition:
                  CameraPosition(target: _initialTarget, zoom: 15),
              onMapCreated: (controller) {
                _mapCtrl = controller;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!_hasFramedRoute && _driverLat != null) {
                    _fitInitialBounds(_driverLat!, _driverLng!);
                  }
                });
              },
              markers: Set<Marker>.of(_markers.values),
              polylines: Set<Polyline>.of(_polylines.values),
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: false,
              trafficEnabled: true,
              buildingsEnabled: false,
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).size.height * 0.2,
              ),
            ),
          ),

          // ── Nav HUD banner — top of map ─────────────────────────────────
          if (_navManeuver.isNotEmpty)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 110,
              child: _LTNavBanner(
                maneuver: _navManeuver,
                instruction: _navInstruction,
                distanceM: _navDistanceM,
              ),
            ),

          // ── SOS — top right ────────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            right: 16,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _callSos,
              child: Container(
                height: 40,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B30),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color:
                            const Color(0xFFFF3B30).withOpacity(0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sos_rounded,
                        color: Colors.white, size: 18),
                    SizedBox(width: 5),
                    Text('SOS',
                        style: TextStyle(
                            fontFamily: AppFonts.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.8)),
                  ],
                ),
              ),
            ),
          ),

          // ── Back button + map controls — row pinned above the sheet ──────
          AnimatedBuilder(
            animation: _sheetController,
            builder: (_, __) {
              final screenH = MediaQuery.of(context).size.height;
              final sheetH = screenH * _currentSheetSize;
              return Positioned(
                left: 0,
                right: 0,
                bottom: sheetH + 10,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                  children: [
                    // Back button — left edge
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.92),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.18),
                                blurRadius: 14,
                                offset: const Offset(0, 3)),
                          ],
                        ),
                        child: const Center(
                          child: Icon(Icons.arrow_back_rounded,
                              color: Colors.black87, size: 22),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Recenter (always shown when driver located)
                    if (_driverLat != null) ...[
                      _MapIconButton(
                        icon: Icons.my_location,
                        label: 'Recenter',
                        color: _userPanned
                            ? const Color(0xFFF47024)
                            : const Color(0xFF276EF1),
                        onTap: _recenterCamera,
                      ),
                      const SizedBox(width: 10),
                    ],
                    // Fit route
                    if (_polylines.isNotEmpty) ...[
                      _MapIconButton(
                        icon: Icons.fit_screen_rounded,
                        label: 'Fit route',
                        color: const Color(0xFF276EF1),
                        onTap: () {
                          setState(() => _userPanned = false);
                          _fitBounds(_polylines.values.first.points);
                        },
                      ),
                      const SizedBox(width: 10),
                    ],
                    // Steps button
                    if (_navSteps.isNotEmpty) ...[
                      _MapIconButton(
                        icon: Icons.list_alt_rounded,
                        label: 'Steps',
                        color: const Color(0xFF276EF1),
                        onTap: _showNavStepsSheet,
                      ),
                      const SizedBox(width: 10),
                    ],
                    // 3D / 2D toggle
                    _MapIconButton(
                      icon: _is3DMode
                          ? Icons.map_outlined
                          : Icons.view_in_ar_rounded,
                      label: _is3DMode ? '2D' : '3D',
                      color: _is3DMode ? Colors.orange : const Color(0xFF276EF1),
                      onTap: () =>
                          _is3DMode ? _exitNavView() : _enterNavView(),
                    ),
                  ],
                ),
                ),
              );
            },
          ),

          // ── Draggable bottom sheet ─────────────────────────────────────
          DraggableScrollableSheet(
            controller: _sheetController,
            expand: true,
            initialChildSize: _minSheetSize,
            minChildSize: _minSheetSize,
            maxChildSize: 0.88,
            snap: true,
            snapSizes: const [_minSheetSize, 0.55, 0.88],
            builder: (sheetCtx, scrollCtrl) {
              return ValueListenableBuilder<int>(
                valueListenable: _sheetVersion,
                builder: (_, __, ___) {
                  return Container(
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28)),
                      boxShadow: [
                        BoxShadow(
                            color:
                                Colors.black.withOpacity(0.22),
                            blurRadius: 40,
                            offset: const Offset(0, -6)),
                        BoxShadow(
                            color: _orange.withOpacity(0.06),
                            blurRadius: 20,
                            offset: const Offset(0, -2)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Orange accent bar
                        Container(
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Colors.transparent,
                              _orange,
                              Colors.transparent,
                            ]),
                            borderRadius:
                                const BorderRadius.vertical(
                                    top: Radius.circular(28)),
                          ),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            controller: scrollCtrl,
                            physics:
                                const BouncingScrollPhysics(),
                            child: Column(
                              children: [
                                const SizedBox(height: 10),
                                // Drag handle
                                Center(
                                  child: Container(
                                    height: 4,
                                    width: 44,
                                    decoration: BoxDecoration(
                                        color: Colors.grey.shade300,
                                        borderRadius:
                                            BorderRadius.circular(
                                                10)),
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // ── Status / Distance / ETA ─────
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 16),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: cardBg,
                                      borderRadius:
                                          BorderRadius.circular(16),
                                      border:
                                          Border.all(color: divColor),
                                      boxShadow: [
                                        BoxShadow(
                                            color: Colors.black
                                                .withOpacity(isDark
                                                    ? 0.15
                                                    : 0.04),
                                            blurRadius: 10,
                                            offset:
                                                const Offset(0, 2)),
                                      ],
                                    ),
                                    child: IntrinsicHeight(
                                      child: Row(
                                        children: [
                                          // Status
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets
                                                  .symmetric(
                                                  vertical: 12,
                                                  horizontal: 8),
                                              child: AnimatedSwitcher(
                                                duration: const Duration(
                                                    milliseconds: 380),
                                                child: Column(
                                                  key: ValueKey(
                                                      statusLabel),
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      width: 32,
                                                      height: 32,
                                                      decoration:
                                                          BoxDecoration(
                                                        color: statusColor
                                                            .withOpacity(
                                                                0.12),
                                                        shape: BoxShape
                                                            .circle,
                                                      ),
                                                      child: Icon(
                                                          statusIcon,
                                                          size: 16,
                                                          color:
                                                              statusColor),
                                                    ),
                                                    const SizedBox(
                                                        height: 6),
                                                    Text(statusLabel,
                                                        textAlign:
                                                            TextAlign
                                                                .center,
                                                        style: TextStyle(
                                                            fontFamily:
                                                                AppFonts
                                                                    .fontFamily,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700,
                                                            color:
                                                                statusColor)),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          VerticalDivider(
                                              width: 1,
                                              thickness: 1,
                                              color: divColor),
                                          // Distance
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets
                                                  .symmetric(
                                                  vertical: 12,
                                                  horizontal: 8),
                                              child: Column(
                                                mainAxisSize:
                                                    MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                      Icons
                                                          .near_me_rounded,
                                                      size: 18,
                                                      color: textMuted),
                                                  const SizedBox(
                                                      height: 6),
                                                  Text(
                                                    _distText.isNotEmpty
                                                        ? _distText
                                                        : '—',
                                                    textAlign:
                                                        TextAlign.center,
                                                    style: TextStyle(
                                                        fontFamily: AppFonts
                                                            .fontFamily,
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: textPrimary,
                                                        letterSpacing:
                                                            -0.3),
                                                  ),
                                                  const SizedBox(
                                                      height: 2),
                                                  Text('Distance',
                                                      style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 11,
                                                          color: textMuted)),
                                                ],
                                              ),
                                            ),
                                          ),
                                          VerticalDivider(
                                              width: 1,
                                              thickness: 1,
                                              color: divColor),
                                          // ETA / Waiting time
                                          Expanded(
                                            child: Padding(
                                              padding: const EdgeInsets
                                                  .symmetric(
                                                  vertical: 12,
                                                  horizontal: 8),
                                              child: _driverArrived && _phase == 'pickup'
                                                  ? Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .timer_rounded,
                                                            size: 18,
                                                            color: _waitSeconds > 300
                                                                ? const Color(0xFFFF3B30)
                                                                : const Color(0xFF16A34A)),
                                                        const SizedBox(
                                                            height: 6),
                                                        Text(
                                                          _formatWaitTime(
                                                              _waitSeconds),
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 14,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: _waitSeconds > 300
                                                                  ? const Color(0xFFFF3B30)
                                                                  : textPrimary,
                                                              letterSpacing:
                                                                  -0.3),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text('Waiting',
                                                            style: TextStyle(
                                                                fontFamily: AppFonts
                                                                    .fontFamily,
                                                                fontSize: 11,
                                                                color: textMuted)),
                                                      ],
                                                    )
                                                  : Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .access_time_rounded,
                                                            size: 18,
                                                            color: textMuted),
                                                        const SizedBox(
                                                            height: 6),
                                                        Text(
                                                          _etaText.isNotEmpty
                                                              ? _etaText
                                                              : '—',
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 14,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: textPrimary,
                                                              letterSpacing:
                                                                  -0.3),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Text(
                                                          _phase == 'picked_up'
                                                              ? 'ETA to drop'
                                                              : 'ETA',
                                                          style: TextStyle(
                                                              fontFamily: AppFonts
                                                                  .fontFamily,
                                                              fontSize: 11,
                                                              color: textMuted),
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

                                // ── Driver card ──────────────────
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 16),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: cardBg,
                                      borderRadius:
                                          BorderRadius.circular(18),
                                      border:
                                          Border.all(color: divColor),
                                      boxShadow: [
                                        BoxShadow(
                                            color: Colors.black
                                                .withOpacity(isDark
                                                    ? 0.18
                                                    : 0.05),
                                            blurRadius: 14,
                                            offset:
                                                const Offset(0, 3)),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        // Driver info row
                                        Padding(
                                          padding:
                                              const EdgeInsets.fromLTRB(
                                                  14, 14, 14, 12),
                                          child: Row(
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        12),
                                                child: widget.driverPhoto
                                                        .isNotEmpty
                                                    ? Image.network(
                                                        Config.fullImageUrl(
                                                            widget
                                                                .driverPhoto),
                                                        width: 56,
                                                        height: 56,
                                                        fit: BoxFit.cover,
                                                        errorBuilder: (_,
                                                                __,
                                                                ___) =>
                                                            _driverAvatar(),
                                                      )
                                                    : _driverAvatar(),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .start,
                                                  children: [
                                                    Text(
                                                        widget.driverName,
                                                        style: TextStyle(
                                                            fontFamily: AppFonts
                                                                .fontFamily,
                                                            fontSize: 15,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w800,
                                                            color:
                                                                textPrimary)),
                                                    if (widget.vehicle
                                                        .isNotEmpty) ...[
                                                      const SizedBox(
                                                          height: 3),
                                                      Text(widget.vehicle,
                                                          style: TextStyle(
                                                              fontFamily:
                                                                  AppFonts
                                                                      .fontFamily,
                                                              fontSize: 12,
                                                              color:
                                                                  textMuted)),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              if (widget.driverPhone
                                                  .isNotEmpty)
                                                GestureDetector(
                                                  onTap: _callDriver,
                                                  child: Container(
                                                    width: 42,
                                                    height: 42,
                                                    decoration:
                                                        BoxDecoration(
                                                      color: const Color(
                                                              0xFF34C759)
                                                          .withOpacity(
                                                              0.12),
                                                      shape:
                                                          BoxShape.circle,
                                                    ),
                                                    child: const Icon(
                                                        Icons.call_rounded,
                                                        color: Color(
                                                            0xFF34C759),
                                                        size: 20),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),

                                        Divider(
                                            height: 1,
                                            color: divColor),

                                        // OTP row
                                        Padding(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 12),
                                          child: Row(children: [
                                            Container(
                                              width: 36,
                                              height: 36,
                                              decoration: BoxDecoration(
                                                color: _orange
                                                    .withOpacity(0.10),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        10),
                                              ),
                                              child: const Icon(
                                                  Icons.lock_rounded,
                                                  color: _orange,
                                                  size: 18),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment
                                                        .start,
                                                children: [
                                                  Text('Boarding OTP',
                                                      style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 11,
                                                          color: textMuted,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w500)),
                                                  Text(widget.otp,
                                                      style:
                                                          const TextStyle(
                                                              fontFamily:
                                                                  'monospace',
                                                              fontSize: 22,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                              color: _orange,
                                                              letterSpacing:
                                                                  6)),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 5),
                                              decoration: BoxDecoration(
                                                color: (_phase == 'pickup'
                                                        ? Colors.grey
                                                        : const Color(
                                                            0xFF34C759))
                                                    .withOpacity(0.12),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        10),
                                              ),
                                              child: Text(
                                                _phase == 'dropped'
                                                    ? 'Dropped ✓'
                                                    : _phase == 'picked_up'
                                                        ? 'On board ✓'
                                                        : 'Share with driver',
                                                style: TextStyle(
                                                    fontFamily:
                                                        AppFonts.fontFamily,
                                                    fontSize: 11,
                                                    fontWeight:
                                                        FontWeight.w600,
                                                    color: _phase == 'pickup'
                                                        ? textMuted
                                                        : const Color(
                                                            0xFF34C759)),
                                              ),
                                            ),
                                          ]),
                                        ),

                                        Divider(
                                            height: 1,
                                            color: divColor),

                                        // Route row
                                        Padding(
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 12),
                                          child: Row(children: [
                                            Column(children: [
                                              Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration:
                                                      const BoxDecoration(
                                                          color: Color(
                                                              0xFF34C759),
                                                          shape: BoxShape
                                                              .circle)),
                                              Container(
                                                  width: 1.5,
                                                  height: 22,
                                                  color:
                                                      Colors.grey.shade300),
                                              Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration:
                                                      const BoxDecoration(
                                                          color: Colors.red,
                                                          shape: BoxShape
                                                              .circle)),
                                            ]),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment
                                                        .start,
                                                children: [
                                                  Text(
                                                      widget.pickupAddress
                                                              .isNotEmpty
                                                          ? widget
                                                              .pickupAddress
                                                          : 'Your pickup',
                                                      style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 12,
                                                          color: textPrimary,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w600),
                                                      maxLines: 1,
                                                      overflow: TextOverflow
                                                          .ellipsis),
                                                  const SizedBox(height: 14),
                                                  Text(
                                                      widget.dropAddress
                                                              .isNotEmpty
                                                          ? widget.dropAddress
                                                          : 'Your drop',
                                                      style: TextStyle(
                                                          fontFamily: AppFonts
                                                              .fontFamily,
                                                          fontSize: 12,
                                                          color: textPrimary,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w600),
                                                      maxLines: 1,
                                                      overflow: TextOverflow
                                                          .ellipsis),
                                                ],
                                              ),
                                            ),
                                          ]),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                SizedBox(
                                    height: MediaQuery.of(context)
                                            .padding
                                            .bottom +
                                        16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _driverAvatar() {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          widget.driverName.isNotEmpty
              ? widget.driverName[0].toUpperCase()
              : 'D',
          style: const TextStyle(
              fontFamily: AppFonts.fontFamily,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _orange),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Nav HUD helpers — DostiLiveTrackScreen
// ─────────────────────────────────────────────────────────────────────────────

IconData _ltNavBannerIcon(String maneuver) {
  final m = maneuver.toLowerCase();
  if (m.contains('uturn'))        return Icons.u_turn_left;
  if (m.contains('roundabout'))   return Icons.roundabout_right;
  if (m.contains('slight_right') || (m.contains('slight') && m.contains('right'))) return Icons.turn_slight_right;
  if (m.contains('slight_left')  || (m.contains('slight') && m.contains('left')))  return Icons.turn_slight_left;
  if (m.contains('sharp_right'))  return Icons.turn_right;
  if (m.contains('sharp_left'))   return Icons.turn_left;
  if (m.contains('right'))        return Icons.turn_right;
  if (m.contains('left'))         return Icons.turn_left;
  if (m.contains('merge'))        return Icons.merge;
  if (m.contains('fork_right'))   return Icons.fork_right;
  if (m.contains('fork_left'))    return Icons.fork_left;
  if (m.contains('ferry'))        return Icons.directions_boat;
  if (m.contains('ramp'))         return Icons.ramp_right;
  return Icons.straight;
}

Color _ltNavBannerBgColor(String maneuver) {
  final m = maneuver.toLowerCase();
  if (m.contains('ramp') || m.contains('merge') || m.contains('fork') ||
      m.contains('ferry') || m.contains('onramp') || m.contains('offramp')) {
    return const Color(0xFF1A8A4C);
  }
  return const Color(0xFF276EF1);
}

String _ltNavFmtDist(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

class _LTNavBanner extends StatelessWidget {
  final String maneuver;
  final String instruction;
  final double distanceM;

  const _LTNavBanner({
    required this.maneuver,
    required this.instruction,
    required this.distanceM,
  });

  @override
  Widget build(BuildContext context) {
    final iconBg = _ltNavBannerBgColor(maneuver);
    final icon   = _ltNavBannerIcon(maneuver);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              instruction,
              style: const TextStyle(
                fontFamily: AppFonts.fontFamily,
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _ltNavFmtDist(distanceM),
            style: const TextStyle(
              fontFamily: AppFonts.fontFamily,
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Floating map icon button (recenter / fit route / 3D toggle)
// ─────────────────────────────────────────────────────────────────────────────
class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MapIconButton(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(50),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 10,
                offset: const Offset(0, 3))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontFamily: AppFonts.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color)),
          ],
        ),
      ),
    );
  }
}
