import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:math' show cos, pi, sqrt;

import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';

import 'package:poolpal/api_code/vihical_driver_detail_api_controller.dart';
import 'package:poolpal/api_model/vihical_driver_detail_api_model.dart';
import 'package:poolpal/common_code/config.dart';

/// Public ride-tracking screen opened from a share link
/// (https://poolpal.techlanditsolutions.com/track/<share_code>).
///
/// Joins the backend's public `track_<share_code>` socket room and listens
/// for `driver_location_update` so the viewer sees the driver moving in
/// real time, even when they're not the booking customer.
class ShareTrackScreen extends StatefulWidget {
  final String shareCode;
  final AcceptedDDetail detail;

  const ShareTrackScreen({
    super.key,
    required this.shareCode,
    required this.detail,
  });

  @override
  State<ShareTrackScreen> createState() => _ShareTrackScreenState();
}

class _ShareTrackScreenState extends State<ShareTrackScreen> {
  GoogleMapController? _map;
  IO.Socket? _socket;
  Timer? _refreshTimer;

  final Set<Marker> _markers = {};
  final Map<PolylineId, Polyline> _polylinesMap = {};

  LatLng? _driverPos;
  LatLng? _pickup;
  LatLng? _drop;

  // Live values overlaid on the bottom sheet — refresh as socket events arrive.
  String _etaText = '';
  String _distanceText = '';
  String _statusLabel = '';
  String _statusSub = '';

  // Ride phase that determines the polyline target:
  //   "pickup" → driver → pickup   (status 1/2 — driver on the way / arrived)
  //   "drop"   → driver → drop     (status 3/5/6 — ride in progress)
  String _routePhase = 'pickup';

  // Cached full route for the current phase. The visible polyline is trimmed
  // off the front of this list on every driver position update so the line
  // retracts behind the driver as they move forward (the same approach the
  // in-app DriverDetailScreen uses).
  List<LatLng> _fullRoutePoints = [];
  int _routeNearestIndex = 0;
  int _offRouteStrikes = 0;
  bool _rerouteInFlight = false;
  int _lastRerouteEpochMs = 0;

  // Off-route detection — driver must be more than this many meters from the
  // cached polyline for [_offRouteStrikesRequired] consecutive socket pings
  // before we burn a Directions-API call. Identical thresholds to the in-app
  // tracking screen so the reroute cadence is consistent across both.
  static const double _offRouteThresholdMeters = 60.0;
  static const int _offRouteStrikesRequired = 2;
  static const int _minRerouteIntervalMs = 10000;

  static const Color _navBlue = Color(0xFF4285F4);
  static const Color _navBlueOutline = Color(0xFF1A56C4);
  static const int _navPolylineWidth = 10;
  static const int _navPolylineOutlineWidth = 12;
  static const PolylineId _navPolyId = PolylineId('share_track_route');
  static const PolylineId _navPolyOutlineId =
      PolylineId('share_track_route_outline');

  static const _driverMarkerId = MarkerId('driver');
  static const _pickupMarkerId = MarkerId('pickup');
  static const _dropMarkerId = MarkerId('drop');

  @override
  void initState() {
    super.initState();
    _seedFromDetail();
    _computeStatus(widget.detail.status);
    _connectSocket();
    _drawRoute();
    // Periodic safety refresh — covers the case where the driver's socket
    // ping pauses (idle GPS, app backgrounded). 30 s is gentle on the API
    // while still surfacing ride-status transitions to the share-link viewer.
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refreshDetail());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    try {
      _socket?.off('driver_location_update');
      _socket?.dispose();
    } catch (_) {}
    _map?.dispose();
    super.dispose();
  }

  void _seedFromDetail() {
    final dLat = double.tryParse(widget.detail.latitude ?? '') ?? 0;
    final dLng = double.tryParse(widget.detail.longitude ?? '') ?? 0;
    if (dLat != 0 && dLng != 0) _driverPos = LatLng(dLat, dLng);

    _pickup = _parseFirstLatLng(widget.detail.picLatLong);
    _drop = _parseLastLatLng(widget.detail.dropLatLong);

    if (_pickup != null) {
      _markers.add(Marker(
        markerId: _pickupMarkerId,
        position: _pickup!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Pickup'),
      ));
    }
    if (_drop != null) {
      _markers.add(Marker(
        markerId: _dropMarkerId,
        position: _drop!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Drop'),
      ));
    }
    if (_driverPos != null) {
      _markers.add(Marker(
        markerId: _driverMarkerId,
        position: _driverPos!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        anchor: const Offset(0.5, 0.5),
        flat: true,
        infoWindow: const InfoWindow(title: 'Driver'),
      ));
    }
  }

  /// Format: "lat&!lng" or "lat&!lng&!!lat2&!lng2".
  LatLng? _parseFirstLatLng(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final first = raw.split('&!!').first;
    final parts = first.split('&!');
    if (parts.length < 2) return null;
    final la = double.tryParse(parts[0].trim());
    final ln = double.tryParse(parts[1].trim());
    if (la == null || ln == null) return null;
    return LatLng(la, ln);
  }

  LatLng? _parseLastLatLng(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final stops = raw.split('&!!');
    final last = stops.last;
    final parts = last.split('&!');
    if (parts.length < 2) return null;
    final la = double.tryParse(parts[0].trim());
    final ln = double.tryParse(parts[1].trim());
    if (la == null || ln == null) return null;
    return LatLng(la, ln);
  }

  void _connectSocket() {
    final socket = IO.io(Config.imageurl, <String, dynamic>{
      'autoConnect': false,
      'transports': ['websocket'],
      'reconnection': true,
      'reconnectionAttempts': double.infinity,
      'reconnectionDelay': 2000,
      'reconnectionDelayMax': 10000,
    });
    _socket = socket;

    socket.onConnect((_) {
      debugPrint('[share-track] socket connected');
      socket.emit('join_tracking_room', {'share_code': widget.shareCode});
    });
    socket.on('tracking_joined', (data) {
      debugPrint('[share-track] joined: $data');
    });
    socket.on('driver_location_update', _onDriverUpdate);
    socket.onConnectError((e) => debugPrint('[share-track] connect_error: $e'));
    socket.onDisconnect((_) => debugPrint('[share-track] disconnected'));

    socket.connect();
  }

  void _onDriverUpdate(dynamic data) {
    if (!mounted || data is! Map) return;
    final lat = double.tryParse('${data['latitude'] ?? data['lat']}');
    final lng =
        double.tryParse('${data['longitude'] ?? data['lng'] ?? data['lon']}');
    final heading = double.tryParse('${data['heading']}') ?? 0;
    final rideStatus = data['ride_status']?.toString();
    if (lat == null || lng == null) return;

    // ride_status comes from cve.status (1/2/3/5/6/7/8) — flip the polyline
    // phase the instant the ride transitions instead of waiting for the
    // next 30 s API refresh. _applyRideStatus is idempotent and clears the
    // route on terminal statuses, so calling it on every ping is cheap.
    if (rideStatus != null && rideStatus.isNotEmpty) {
      _applyRideStatus(rideStatus);
      _computeStatus(rideStatus);
    }

    final newPos = LatLng(lat, lng);
    setState(() {
      _driverPos = newPos;
      _markers.removeWhere((m) => m.markerId == _driverMarkerId);
      _markers.add(Marker(
        markerId: _driverMarkerId,
        position: newPos,
        rotation: heading,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Driver'),
      ));
    });

    final eta = data['eta'];
    if (eta is Map) {
      final etaText = (eta['eta_text'] ?? '').toString();
      final distText = (eta['distance_text'] ?? '').toString();
      if (etaText.isNotEmpty || distText.isNotEmpty) {
        setState(() {
          if (etaText.isNotEmpty) _etaText = etaText;
          if (distText.isNotEmpty) _distanceText = distText;
        });
      }
    }

    // Retract the line behind the driver (or fetch / refetch a route if
    // there's nothing cached yet or the driver wandered off it).
    _trimOrRefetchRoute();

    // Follow the driver — keeps the marker on screen as the route shifts.
    _map?.animateCamera(CameraUpdate.newLatLng(newPos));
  }

  Future<void> _refreshDetail() async {
    if (!mounted) return;
    final controller = Get.put(VihicalDriverDetailApiController());
    final result = await controller.fetchByShareCode(shareCode: widget.shareCode);
    if (!mounted) return;
    if (result is Map && result['Result'] == true) {
      final d = controller.vihicalDriverDetailModel?.acceptedDDetail;
      if (d != null) {
        _computeStatus(d.status);
        _applyRideStatus(d.status);
      }
    }
  }

  /// Sync the polyline phase from the authoritative API ride status.
  ///   1, 2     → pickup phase (driver → pickup)
  ///   3, 5, 6  → drop phase   (driver → drop)
  ///   7, 8     → terminal     (clear the polyline)
  ///
  /// The socket-only `live_status` is the *driver's online flag* (0/1) and
  /// can't be used here — the ride-state transition must come from the API.
  void _applyRideStatus(String? status) {
    final s = status ?? '';
    if (s == '7' || s == '8') {
      // Ride completed/cancelled — drop the polyline so the viewer doesn't
      // keep seeing a stale route on the map.
      if (_polylinesMap.isNotEmpty || _fullRoutePoints.isNotEmpty) {
        _polylinesMap.clear();
        _fullRoutePoints = [];
        _routeNearestIndex = 0;
        _offRouteStrikes = 0;
        if (mounted) setState(() {});
      }
      return;
    }
    final newPhase = (s == '3' || s == '5' || s == '6') ? 'drop' : 'pickup';
    if (newPhase != _routePhase) {
      _routePhase = newPhase;
      _fullRoutePoints = [];
      _routeNearestIndex = 0;
      _offRouteStrikes = 0;
      // Kick off an immediate refetch — don't wait for the next socket ping,
      // otherwise the viewer keeps seeing the old phase's polyline for up to
      // several seconds after the ride started.
      _trimOrRefetchRoute();
    }
  }

  void _computeStatus(String? raw) {
    String label;
    String sub;
    switch (raw) {
      case '1':
        label = 'Driver assigned';
        sub = 'Driver is on the way to pickup';
        break;
      case '2':
        label = 'Driver arrived';
        sub = 'Driver is waiting at pickup';
        break;
      case '3':
      case '5':
        label = 'Ride in progress';
        sub = 'On the way to destination';
        break;
      case '6':
        label = 'At destination';
        sub = 'Driver reached the drop point';
        break;
      case '7':
      case '8':
        label = 'Ride completed';
        sub = 'This ride has ended';
        break;
      default:
        label = 'Tracking ride';
        sub = '';
    }
    if (mounted) {
      setState(() {
        _statusLabel = label;
        _statusSub = sub;
      });
    }
  }

  /// Pickup-phase target = pickup, drop-phase target = drop.
  LatLng? get _phaseTarget => _routePhase == 'drop' ? _drop : _pickup;

  /// Initial draw — driver position is unknown until the first socket ping,
  /// so we seed with the on-load detail. If we don't have a driver position
  /// yet, draw pickup → drop as a placeholder.
  Future<void> _drawRoute() async {
    // Pick the phase based on the status we already loaded with the detail.
    final s = widget.detail.status ?? '';
    _routePhase = (s == '3' || s == '5' || s == '6') ? 'drop' : 'pickup';

    final origin = _driverPos ?? _pickup;
    final target = _phaseTarget;
    if (origin == null || target == null) return;

    await _fetchAndApplyRoute(origin, target);
  }

  /// Either trim the cached polyline so it starts at the driver's projection
  /// (cheap, every socket ping), or fire a Directions refetch when the driver
  /// has demonstrably left the cached route. Mirrors DriverDetailScreen's
  /// _drawRoute / _trimRouteToDriver flow but stripped of the nav HUD logic
  /// that's irrelevant for the share-link viewer.
  Future<void> _trimOrRefetchRoute() async {
    final driver = _driverPos;
    final target = _phaseTarget;
    if (driver == null || target == null) return;

    // No route yet (first ping, phase just flipped, or initial fetch failed)
    // — fetch from driver → target.
    if (_fullRoutePoints.length < 2) {
      if (_rerouteInFlight) return;
      await _fetchAndApplyRoute(driver, target);
      return;
    }

    final offMeters =
        _perpDistanceToRouteMeters(driver.latitude, driver.longitude);

    // Still on (or near) the route — just retract the line behind the driver.
    if (offMeters < _offRouteThresholdMeters) {
      _offRouteStrikes = 0;
      _trimRouteToDriver(driver.latitude, driver.longitude);
      return;
    }

    // Off-route on this fix. Count the strike before spending a Directions
    // call — single-strike triggers are almost always GPS jitter.
    _offRouteStrikes++;
    if (_offRouteStrikes < _offRouteStrikesRequired) return;

    // Hard throttle and in-flight coalesce — both copied verbatim from the
    // DriverDetailScreen reroute guard.
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastRerouteEpochMs < _minRerouteIntervalMs) return;
    if (_rerouteInFlight) return;

    _lastRerouteEpochMs = nowMs;
    _offRouteStrikes = 0;
    await _fetchAndApplyRoute(driver, target);
  }

  Future<void> _fetchAndApplyRoute(LatLng origin, LatLng target) async {
    _rerouteInFlight = true;
    try {
      final coords = await _getDirections(origin, target);
      if (!mounted) return;
      if (coords.isEmpty) {
        _rerouteInFlight = false;
        return;
      }
      _fullRoutePoints = coords;
      _routeNearestIndex = 0;
      _offRouteStrikes = 0;
      _writeRoutePolyline(coords);
      if (mounted) setState(() {});
    } finally {
      _rerouteInFlight = false;
    }
  }

  /// Calls the Routes API first (better polyline + traffic), falls back to
  /// the legacy Directions API via the package if the v2 endpoint fails.
  /// Same dual-path approach as driver_detail_screen.dart::getDirections.
  Future<List<LatLng>> _getDirections(LatLng a, LatLng b) async {
    // 1) Routes API
    try {
      final body = jsonEncode({
        'origin': {
          'location': {
            'latLng': {'latitude': a.latitude, 'longitude': a.longitude}
          }
        },
        'destination': {
          'location': {
            'latLng': {'latitude': b.latitude, 'longitude': b.longitude}
          }
        },
        'travelMode': 'DRIVE',
        'polylineQuality': 'HIGH_QUALITY',
        'polylineEncoding': 'ENCODED_POLYLINE',
        'languageCode': 'en-US',
      });
      final resp = await http
          .post(
            Uri.parse(
                'https://routes.googleapis.com/directions/v2:computeRoutes'),
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': Config.mapkey,
              'X-Goog-FieldMask': 'routes.polyline.encodedPolyline',
            },
            body: body,
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final enc = (routes[0] as Map<String, dynamic>)['polyline']
                  ?['encodedPolyline'] as String? ??
              '';
          if (enc.isNotEmpty) {
            final decoded = PolylinePoints().decodePolyline(enc);
            if (decoded.isNotEmpty) {
              return decoded
                  .map((p) => LatLng(p.latitude, p.longitude))
                  .toList();
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[share-track] Routes API failed: $e');
    }

    // 2) Directions API fallback
    try {
      final res = await PolylinePoints().getRouteBetweenCoordinates(
        request: PolylineRequest(
          origin: PointLatLng(a.latitude, a.longitude),
          destination: PointLatLng(b.latitude, b.longitude),
          mode: TravelMode.driving,
        ),
        googleApiKey: Config.mapkey,
      );
      if (res.points.isNotEmpty) {
        return res.points
            .map((p) => LatLng(p.latitude, p.longitude))
            .toList();
      }
    } catch (e) {
      debugPrint('[share-track] Directions fallback failed: $e');
    }
    return const [];
  }

  void _writeRoutePolyline(List<LatLng> points) {
    if (points.length < 2) return;
    _polylinesMap[_navPolyOutlineId] = Polyline(
      polylineId: _navPolyOutlineId,
      color: _navBlueOutline,
      points: points,
      width: _navPolylineOutlineWidth,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
      jointType: JointType.round,
      zIndex: 0,
    );
    _polylinesMap[_navPolyId] = Polyline(
      polylineId: _navPolyId,
      color: _navBlue,
      points: points,
      width: _navPolylineWidth,
      startCap: Cap.roundCap,
      endCap: Cap.roundCap,
      jointType: JointType.round,
      zIndex: 1,
    );
  }

  /// Project [p] onto segment a–b. Returns the projected point + squared
  /// planar distance (in degrees²) from p to the projection.
  (LatLng, double) _projectOnSegment(LatLng p, LatLng a, LatLng b) {
    final ax = a.longitude, ay = a.latitude;
    final bx = b.longitude, by = b.latitude;
    final px = p.longitude, py = p.latitude;
    final dx = bx - ax, dy = by - ay;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) {
      final ddx = px - ax, ddy = py - ay;
      return (a, ddx * ddx + ddy * ddy);
    }
    double t = ((px - ax) * dx + (py - ay) * dy) / lenSq;
    if (t < 0) t = 0;
    if (t > 1) t = 1;
    final projX = ax + t * dx;
    final projY = ay + t * dy;
    final ddx = px - projX, ddy = py - projY;
    return (LatLng(projY, projX), ddx * ddx + ddy * ddy);
  }

  /// Perpendicular distance in meters from (lat,lng) to the cached polyline.
  double _perpDistanceToRouteMeters(double lat, double lng) {
    if (_fullRoutePoints.length < 2) return double.infinity;
    final driver = LatLng(lat, lng);
    double bestDistSq = double.infinity;
    final start = _routeNearestIndex;
    final end = (start + 80).clamp(0, _fullRoutePoints.length - 2);
    for (int i = start; i <= end; i++) {
      final (_, distSq) = _projectOnSegment(
          driver, _fullRoutePoints[i], _fullRoutePoints[i + 1]);
      if (distSq < bestDistSq) bestDistSq = distSq;
    }
    final degDist = sqrt(bestDistSq);
    const mPerDegLat = 111320.0;
    final mPerDegLng = 111320.0 * cos(lat * pi / 180).abs();
    final mPerDeg = (mPerDegLat + mPerDegLng) / 2;
    return degDist * mPerDeg;
  }

  /// Find the closest point on the cached route to (lat,lng) and rewrite the
  /// visible polyline to start at that projection (so the part already driven
  /// disappears).
  void _trimRouteToDriver(double lat, double lng) {
    if (_fullRoutePoints.length < 2) return;
    final driver = LatLng(lat, lng);

    final start =
        (_routeNearestIndex - 5).clamp(0, _fullRoutePoints.length - 2);
    final end = (_routeNearestIndex + 80).clamp(0, _fullRoutePoints.length - 2);

    int bestIdx = start;
    double bestDistSq = double.infinity;
    LatLng bestProj = _fullRoutePoints[start];
    for (int i = start; i <= end; i++) {
      final (proj, distSq) = _projectOnSegment(
          driver, _fullRoutePoints[i], _fullRoutePoints[i + 1]);
      if (distSq < bestDistSq) {
        bestDistSq = distSq;
        bestIdx = i;
        bestProj = proj;
      }
    }
    _routeNearestIndex = bestIdx;

    final trimmed = <LatLng>[
      bestProj,
      ..._fullRoutePoints.sublist(bestIdx + 1),
    ];
    _writeRoutePolyline(trimmed);
    if (mounted) setState(() {});
  }

  Future<void> _fitBounds() async {
    if (_map == null) return;
    final pts = <LatLng>[
      if (_pickup != null) _pickup!,
      if (_drop != null) _drop!,
      if (_driverPos != null) _driverPos!,
    ];
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      await _map!.animateCamera(CameraUpdate.newLatLngZoom(pts.first, 15));
      return;
    }
    double minLat = pts.first.latitude, maxLat = pts.first.latitude;
    double minLng = pts.first.longitude, maxLng = pts.first.longitude;
    for (final p in pts) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    await _map!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
  }

  Future<void> _call() async {
    final ccode = widget.detail.primaryCcode ?? '';
    final phone = widget.detail.primaryPhoneNo ?? '';
    if (phone.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: '$ccode$phone');
    try {
      await launchUrl(uri);
    } catch (_) {}
  }

  LatLng get _initialCamera =>
      _driverPos ?? _pickup ?? _drop ?? const LatLng(20.5937, 78.9629);

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final driverName =
        '${detail.firstName ?? ''} ${detail.lastName ?? ''}'.trim();
    final phone = detail.primaryPhoneNo ?? '';
    final ccode = detail.primaryCcode ?? '';
    final vehicleNo = detail.vehicleNumber ?? '';
    final carName = detail.carName ?? '';
    final profileImg = Config.fullImageUrl(detail.profileImage);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition:
                CameraPosition(target: _initialCamera, zoom: 14),
            markers: _markers,
            polylines: _polylinesMap.values.toSet(),
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            onMapCreated: (c) {
              _map = c;
              // Give the map one frame to layout, then frame everything.
              Future.delayed(const Duration(milliseconds: 350), _fitBounds);
            },
          ),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    _PillButton(
                      icon: Icons.arrow_back,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 10,
                                offset: Offset(0, 2)),
                          ],
                        ),
                        child: Row(
                          children: [
                            const _LiveDot(),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _statusLabel.isEmpty
                                    ? 'Tracking ride'
                                    : _statusLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            if (_etaText.isNotEmpty)
                              Text(
                                _etaText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE8593A),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PillButton(
                      icon: Icons.center_focus_strong,
                      onTap: _fitBounds,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 16,
                        offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_statusSub.isNotEmpty) ...[
                      Text(
                        _statusSub,
                        style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        ClipOval(
                          child: profileImg.isEmpty
                              ? _Avatar(letter: _initial(driverName))
                              : Image.network(
                                  profileImg,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      _Avatar(letter: _initial(driverName)),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                driverName.isEmpty ? 'Driver' : driverName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              if (phone.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  '${ccode.isEmpty ? '' : '$ccode '}$phone',
                                  style: const TextStyle(
                                    color: Color(0xFF334155),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (carName.isNotEmpty)
                                    _Chip(
                                        icon: Icons.directions_car,
                                        text: carName),
                                  if (carName.isNotEmpty &&
                                      vehicleNo.isNotEmpty)
                                    const SizedBox(width: 6),
                                  if (vehicleNo.isNotEmpty)
                                    _Chip(
                                        icon: Icons.confirmation_number_outlined,
                                        text: vehicleNo),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (phone.isNotEmpty)
                          GestureDetector(
                            onTap: _call,
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.call,
                                  color: Colors.white, size: 22),
                            ),
                          ),
                      ],
                    ),
                    if (_etaText.isNotEmpty || _distanceText.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF5F2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time,
                                color: Color(0xFFE8593A), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _etaText.isEmpty
                                    ? 'En route'
                                    : 'Arriving in $_etaText',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            if (_distanceText.isNotEmpty)
                              Text(
                                _distanceText,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF334155),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initial(String name) {
    final t = name.trim();
    if (t.isEmpty) return 'D';
    return t.characters.first.toUpperCase();
  }
}

class _PillButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _PillButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: Color(0x14000000),
                blurRadius: 10,
                offset: Offset(0, 2)),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF0F172A), size: 20),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String letter;
  const _Avatar({required this.letter});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      color: const Color(0xFFE8593A),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot();
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1.0).animate(_c),
      child: Container(
        width: 9,
        height: 9,
        decoration: const BoxDecoration(
          color: Color(0xFFE8593A),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Chip({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFFE8593A)),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFFE8593A),
            ),
          ),
        ],
      ),
    );
  }
}
